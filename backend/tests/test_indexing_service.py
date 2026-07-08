from collections.abc import Sequence
from pathlib import Path

from qdrant_client import models

from app.services.indexing_service import IndexingService
from app.services.types import SparseEmbedding


class FakeCountResult:
    def __init__(self, count: int) -> None:
        self.count = count


class FakeScrollRecord:
    def __init__(self, point_id: str, payload: dict[str, object] | None) -> None:
        self.id = point_id
        self.payload = payload


class FakeEmbedder:
    def embed_batch(
        self,
        texts: Sequence[str],
        use_cache: bool = True,
    ) -> tuple[list[list[float]], list[SparseEmbedding]]:
        dense_vectors = [[0.1] * 1024 for _ in texts]
        sparse_vectors: list[SparseEmbedding] = [
            {"indices": [0, 1], "values": [0.5, 0.5]} for _ in texts
        ]
        return dense_vectors, sparse_vectors


class FakeQdrant:
    def __init__(self) -> None:
        self.points: dict[str, models.PointStruct] = {}

    def delete(
        self,
        collection_name: str,
        points_selector: models.FilterSelector,
    ) -> object:
        self.points.clear()
        return None

    def upsert(
        self,
        collection_name: str,
        points: Sequence[models.PointStruct],
    ) -> object:
        for point in points:
            self.points[str(point.id)] = point
        return None

    def count(
        self,
        collection_name: str,
        count_filter: models.Filter,
    ) -> FakeCountResult:
        return FakeCountResult(len(self.points))

    def scroll(
        self,
        collection_name: str,
        scroll_filter: models.Filter,
        limit: int,
        with_payload: bool,
    ) -> tuple[list[FakeScrollRecord], object]:
        return [], None


def test_indexing_service_uploads_sample_csv() -> None:
    repo_root = Path(__file__).resolve().parents[2]
    csv_path = repo_root / "examples" / "sample_transactions.csv"
    qdrant = FakeQdrant()
    service = IndexingService(qdrant_client=qdrant, embedder=FakeEmbedder())

    result = service.load_from_csv(csv_path=csv_path, user_id=1)

    assert result.processed_rows == 14
    assert result.upserted_rows == 14
    assert service.count_user_transactions(1) == 14
