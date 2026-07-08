import logging
from collections.abc import Mapping, Sequence
from dataclasses import dataclass
from enum import StrEnum
from typing import cast

from qdrant_client import QdrantClient, models
from qdrant_client.models import FieldCondition, Filter, MatchValue

from app.config import config
from app.services.embedding_service import EmbeddingService
from app.services.indexing_service import _source_from_payload
from app.services.types import SourceTransaction, SparseEmbedding

logger = logging.getLogger(__name__)


class QueryIntent(StrEnum):
    """Supported high-level query intents."""

    AGGREGATION = "aggregation"
    LOOKUP = "lookup"
    CATEGORY = "category"
    GENERAL = "general"


@dataclass(frozen=True, slots=True)
class QueryClassification:
    """Classifier output used by retrieval and analytics."""

    intent: QueryIntent
    limit: int
    use_full_analytics: bool


@dataclass(frozen=True, slots=True)
class SearchResult:
    """Minimal search hit used by RRF fusion."""

    point_id: str
    payload: Mapping[str, object]


class QueryClassifier:
    """Classify finance questions with lightweight deterministic rules."""

    aggregation_terms = (
        "total",
        "sum",
        "spent",
        "spending",
        "average",
        "month",
        "year",
        "statistics",
        "summary",
        "top",
        "biggest",
        "largest",
        "subscriptions",
        "recurring",
        "how much",
    )
    lookup_terms = ("last", "recent", "yesterday", "today", "when", "find", "show")
    category_terms = (
        "restaurant",
        "restaurants",
        "coffee",
        "taxi",
        "transport",
        "grocery",
        "groceries",
        "subscription",
        "subscriptions",
        "entertainment",
    )

    def classify(self, query: str) -> QueryClassification:
        """Return a deterministic classification for a user query."""
        query_lower = query.lower()
        if any(term in query_lower for term in self.aggregation_terms):
            return QueryClassification(QueryIntent.AGGREGATION, 300, True)
        if any(term in query_lower for term in self.lookup_terms):
            return QueryClassification(QueryIntent.LOOKUP, 70, False)
        if any(term in query_lower for term in self.category_terms):
            return QueryClassification(QueryIntent.CATEGORY, 120, True)
        return QueryClassification(QueryIntent.GENERAL, 90, False)


class HybridSearchService:
    """Run dense and sparse Qdrant searches, then fuse results with RRF."""

    def __init__(
        self,
        qdrant: QdrantClient,
        embedder: EmbeddingService,
        collection_name: str = config.QDRANT_COLLECTION_NAME,
    ) -> None:
        self.qdrant = qdrant
        self.embedder = embedder
        self.collection_name = collection_name

    async def search(self, query: str, user_id: int, limit: int) -> list[SourceTransaction]:
        """Search transactions for one user with dense and sparse retrieval."""
        dense_vector = self.embedder.embed_dense(query)
        sparse_vector = self.embedder.embed_sparse(query)
        user_filter = Filter(must=[FieldCondition(key="user_id", match=MatchValue(value=user_id))])

        dense_results = self._search_dense(dense_vector, user_filter, limit)
        sparse_results = self._search_sparse(sparse_vector, user_filter, limit)

        if not dense_results and not sparse_results:
            logger.info("Hybrid search returned no transaction matches")
            return []

        return reciprocal_rank_fusion(dense_results, sparse_results, limit)

    def _search_dense(
        self,
        dense_vector: list[float],
        user_filter: Filter,
        limit: int,
    ) -> list[SearchResult]:
        try:
            response = self.qdrant.query_points(
                collection_name=self.collection_name,
                query=dense_vector,
                using="dense",
                query_filter=user_filter,
                limit=limit * 2,
                score_threshold=0.6,
            )
        except Exception as exc:
            logger.error("Dense Qdrant search failed: %s", exc)
            return []
        return [_result_from_hit(hit) for hit in response.points]

    def _search_sparse(
        self,
        sparse_vector: SparseEmbedding,
        user_filter: Filter,
        limit: int,
    ) -> list[SearchResult]:
        try:
            response = self.qdrant.query_points(
                collection_name=self.collection_name,
                query=models.SparseVector(
                    indices=sparse_vector["indices"],
                    values=sparse_vector["values"],
                ),
                using="sparse",
                query_filter=user_filter,
                limit=limit * 2,
                score_threshold=0.4,
            )
        except Exception as exc:
            logger.error("Sparse Qdrant search failed: %s", exc)
            return []
        return [_result_from_hit(hit) for hit in response.points]


def reciprocal_rank_fusion(
    dense_results: Sequence[SearchResult],
    sparse_results: Sequence[SearchResult],
    limit: int,
    rank_constant: int = 60,
) -> list[SourceTransaction]:
    """Fuse dense and sparse rankings with reciprocal rank fusion."""
    scores: dict[str, float] = {}
    hits: dict[str, SearchResult] = {}

    for rank, hit in enumerate(dense_results, start=1):
        scores[hit.point_id] = scores.get(hit.point_id, 0.0) + 1.0 / (rank + rank_constant)
        hits[hit.point_id] = hit

    for rank, hit in enumerate(sparse_results, start=1):
        scores[hit.point_id] = scores.get(hit.point_id, 0.0) + 1.0 / (rank + rank_constant)
        hits[hit.point_id] = hit

    ranked_ids = sorted(scores, key=lambda point_id: scores[point_id], reverse=True)
    transactions: list[SourceTransaction] = []
    for point_id in ranked_ids[:limit]:
        hit = hits[point_id]
        transactions.append(_source_from_payload(point_id, dict(hit.payload), scores[point_id]))
    return transactions


def _result_from_hit(hit: models.ScoredPoint) -> SearchResult:
    payload = cast(Mapping[str, object], hit.payload or {})
    return SearchResult(point_id=str(hit.id), payload=payload)
