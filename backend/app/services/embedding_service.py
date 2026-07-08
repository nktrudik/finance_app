import logging
from collections.abc import Sequence
from typing import cast

from fastembed import SparseTextEmbedding, TextEmbedding

from app.config import config
from app.services.types import SparseEmbedding

logger = logging.getLogger(__name__)


class EmbeddingService:
    """Generate dense and sparse embeddings for transaction text."""

    def __init__(
        self,
        cache_dir: str = str(config.MODELS_DIR),
        batch_size: int = config.BATCH_SIZE,
    ) -> None:
        self.cache_dir = cache_dir
        self.batch_size = batch_size
        logger.info("Loading embedding models into %s", self.cache_dir)
        self.dense_model = TextEmbedding(
            model_name=config.DENSE_MODEL_NAME,
            cache_dir=self.cache_dir,
        )
        self.sparse_model = SparseTextEmbedding(
            model_name=config.SPARSE_MODEL_NAME,
            cache_dir=self.cache_dir,
        )
        logger.info("Embedding models are ready")

    def embed_dense(self, text: str) -> list[float]:
        """Generate one dense embedding."""
        embeddings = list(self.dense_model.embed([text]))
        return cast(list[float], embeddings[0].tolist())

    def embed_sparse(self, text: str) -> SparseEmbedding:
        """Generate one sparse embedding."""
        embeddings = list(self.sparse_model.embed([text]))
        sparse_vector = embeddings[0]
        return {
            "indices": sparse_vector.indices.tolist(),
            "values": sparse_vector.values.tolist(),
        }

    def embed_batch(
        self,
        texts: Sequence[str],
        use_cache: bool = True,
    ) -> tuple[list[list[float]], list[SparseEmbedding]]:
        """Generate dense and sparse embeddings for a batch of texts."""
        if not texts:
            return [], []

        logger.info("Generating embeddings for %s transaction texts", len(texts))
        dense_vectors: list[list[float]] = []
        sparse_vectors: list[SparseEmbedding] = []

        for index in range(0, len(texts), self.batch_size):
            batch = list(texts[index : index + self.batch_size])
            dense_batch = list(self.dense_model.embed(batch))
            sparse_batch = list(self.sparse_model.embed(batch))

            dense_vectors.extend(cast(list[float], embedding.tolist()) for embedding in dense_batch)
            sparse_vectors.extend(
                {
                    "indices": embedding.indices.tolist(),
                    "values": embedding.values.tolist(),
                }
                for embedding in sparse_batch
            )

        return dense_vectors, sparse_vectors
