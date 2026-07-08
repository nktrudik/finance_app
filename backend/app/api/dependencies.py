from fastapi import HTTPException, status

from app.services import runtime
from app.services.embedding_service import EmbeddingService
from app.services.indexing_service import IndexingService
from app.services.retrieval import HybridSearchService


def get_indexing_service() -> IndexingService:
    """Return the initialized indexing service or raise a safe API error."""
    service = runtime.indexing_service
    if service is None:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Transaction indexing is not ready. Try again later.",
        )
    return service


def get_embedding_service() -> EmbeddingService:
    """Return the initialized embedding service or raise a safe API error."""
    service = runtime.embedding_service
    if service is None:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Embedding search is not ready. Try again later.",
        )
    return service


def get_hybrid_search_service() -> HybridSearchService:
    """Build a hybrid search service from initialized runtime dependencies."""
    if runtime.qdrant_client is None:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Vector search is not ready. Try again later.",
        )
    return HybridSearchService(
        qdrant=runtime.qdrant_client,
        embedder=get_embedding_service(),
    )
