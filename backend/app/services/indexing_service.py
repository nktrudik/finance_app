import hashlib
import logging
import uuid
from collections.abc import Sequence
from pathlib import Path
from typing import Protocol, cast

from qdrant_client import models

from app.config import config
from app.services.embedding_service import EmbeddingService
from app.services.types import (
    SourceTransaction,
    SparseEmbedding,
    TransactionRecord,
    UploadLoadResult,
)
from app.utils.csv_parser import format_transaction_text, parse_transactions_csv

logger = logging.getLogger(__name__)


class CountResult(Protocol):
    """Subset of Qdrant count response used by the service."""

    count: int


class ScrollRecord(Protocol):
    """Subset of Qdrant scroll record used by analytics."""

    id: str | int
    payload: dict[str, object] | None


class QdrantIndexClient(Protocol):
    """Qdrant methods required by transaction indexing."""

    def delete(
        self,
        collection_name: str,
        points_selector: models.FilterSelector,
    ) -> object:
        """Delete points matching a selector."""

    def upsert(
        self,
        collection_name: str,
        points: Sequence[models.PointStruct],
    ) -> object:
        """Upsert points into a collection."""

    def count(
        self,
        collection_name: str,
        count_filter: models.Filter,
    ) -> CountResult:
        """Count points matching a filter."""

    def scroll(
        self,
        collection_name: str,
        scroll_filter: models.Filter,
        limit: int,
        with_payload: bool,
    ) -> tuple[Sequence[ScrollRecord], object]:
        """Fetch points matching a filter."""


class EmbeddingProvider(Protocol):
    """Embedding methods required by transaction indexing."""

    def embed_batch(
        self,
        texts: Sequence[str],
        use_cache: bool = True,
    ) -> tuple[list[list[float]], list[SparseEmbedding]]:
        """Generate dense and sparse vectors."""


class IndexingService:
    """Index validated transactions into Qdrant."""

    def __init__(
        self,
        qdrant_client: object,
        embedder: EmbeddingProvider | None = None,
    ) -> None:
        self.qdrant = cast(QdrantIndexClient, qdrant_client)
        self.embedder = embedder or EmbeddingService(
            cache_dir=str(config.MODELS_DIR),
            batch_size=config.BATCH_SIZE,
        )
        self.collection_name = config.QDRANT_COLLECTION_NAME

    def delete_user_transactions(self, user_id: int) -> bool:
        """Delete all indexed transactions for one user."""
        try:
            self.qdrant.delete(
                collection_name=self.collection_name,
                points_selector=models.FilterSelector(filter=_user_filter(user_id)),
            )
        except Exception as exc:
            logger.error("Could not delete transactions for user_id=%s: %s", user_id, exc)
            return False

        logger.info("Deleted indexed transactions for user_id=%s", user_id)
        return True

    def load_from_csv(
        self,
        csv_path: str | Path,
        user_id: int,
        replace: bool = False,
    ) -> UploadLoadResult:
        """Parse a CSV file, embed valid rows, and upsert them into Qdrant."""
        if replace:
            self.delete_user_transactions(user_id)

        parse_result = parse_transactions_csv(csv_path)
        transactions = parse_result.transactions
        if not transactions:
            return UploadLoadResult(
                processed_rows=parse_result.processed_rows,
                valid_rows=0,
                skipped_invalid_rows=parse_result.skipped_invalid_rows,
                upserted_rows=0,
            )

        texts = [format_transaction_text(transaction) for transaction in transactions]
        dense_vectors, sparse_vectors = self.embedder.embed_batch(texts=texts)
        points = [
            self._build_point(transaction, user_id, dense_vectors[index], sparse_vectors[index])
            for index, transaction in enumerate(transactions)
        ]

        total_upserted = 0
        for index in range(0, len(points), config.BATCH_SIZE):
            batch = points[index : index + config.BATCH_SIZE]
            self.qdrant.upsert(collection_name=self.collection_name, points=batch)
            total_upserted += len(batch)

        logger.info("Indexed %s transactions for user_id=%s", total_upserted, user_id)
        return UploadLoadResult(
            processed_rows=parse_result.processed_rows,
            valid_rows=len(transactions),
            skipped_invalid_rows=parse_result.skipped_invalid_rows,
            upserted_rows=total_upserted,
        )

    def count_user_transactions(self, user_id: int) -> int:
        """Return the number of indexed transactions for a user."""
        try:
            result = self.qdrant.count(
                collection_name=self.collection_name,
                count_filter=_user_filter(user_id),
            )
        except Exception as exc:
            logger.error("Could not count transactions for user_id=%s: %s", user_id, exc)
            return 0
        return result.count

    def get_user_transactions(self, user_id: int, limit: int = 1000) -> list[SourceTransaction]:
        """Fetch indexed transactions for deterministic analytics."""
        try:
            records, _ = self.qdrant.scroll(
                collection_name=self.collection_name,
                scroll_filter=_user_filter(user_id),
                limit=limit,
                with_payload=True,
            )
        except Exception as exc:
            logger.error("Could not fetch transactions for user_id=%s: %s", user_id, exc)
            return []

        transactions: list[SourceTransaction] = []
        for record in records:
            payload = cast(dict[str, object], record.payload or {})
            transactions.append(_source_from_payload(str(record.id), payload, score=1.0))
        return transactions

    def _build_point(
        self,
        transaction: TransactionRecord,
        user_id: int,
        dense_vector: list[float],
        sparse_vector: SparseEmbedding,
    ) -> models.PointStruct:
        transaction_id = self._generate_transaction_id(transaction, user_id)
        return models.PointStruct(
            id=transaction_id,
            vector={
                "dense": dense_vector,
                "sparse": models.SparseVector(
                    indices=sparse_vector["indices"],
                    values=sparse_vector["values"],
                ),
            },
            payload=transaction.to_payload(user_id),
        )

    def _generate_transaction_id(self, transaction: TransactionRecord, user_id: int) -> str:
        unique_string = (
            f"{user_id}|{transaction.iso_date}|{transaction.amount}|"
            f"{transaction.category}|{transaction.description}|{transaction.merchant or ''}"
        )
        hash_bytes = hashlib.sha256(unique_string.encode("utf-8")).digest()
        return str(uuid.UUID(bytes=hash_bytes[:16]))


def _user_filter(user_id: int) -> models.Filter:
    return models.Filter(
        must=[models.FieldCondition(key="user_id", match=models.MatchValue(value=user_id))]
    )


def _source_from_payload(
    point_id: str,
    payload: dict[str, object],
    score: float,
) -> SourceTransaction:
    return SourceTransaction(
        id=point_id,
        date=_payload_string(payload, "date", "unknown-date"),
        amount=_payload_float(payload, "amount"),
        category=_payload_string(payload, "category", "Uncategorized"),
        description=_payload_string(payload, "description", ""),
        merchant=_payload_optional_string(payload, "merchant"),
        currency=_payload_string(payload, "currency", "USD"),
        score=score,
        is_expense=_payload_bool(payload, "is_expense", True),
    )


def _payload_string(payload: dict[str, object], key: str, default: str) -> str:
    value = payload.get(key)
    return value if isinstance(value, str) and value else default


def _payload_optional_string(payload: dict[str, object], key: str) -> str | None:
    value = payload.get(key)
    return value if isinstance(value, str) and value else None


def _payload_float(payload: dict[str, object], key: str) -> float:
    value = payload.get(key)
    if isinstance(value, int | float):
        return float(value)
    if isinstance(value, str):
        try:
            return float(value)
        except ValueError:
            return 0.0
    return 0.0


def _payload_bool(payload: dict[str, object], key: str, default: bool) -> bool:
    value = payload.get(key)
    return value if isinstance(value, bool) else default
