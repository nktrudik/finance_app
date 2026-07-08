from qdrant_client import QdrantClient

from app.services.embedding_service import EmbeddingService
from app.services.indexing_service import IndexingService

qdrant_client: QdrantClient | None = None
embedding_service: EmbeddingService | None = None
indexing_service: IndexingService | None = None
