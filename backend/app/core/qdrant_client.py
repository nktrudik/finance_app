import logging

from qdrant_client import QdrantClient, models

from app.config import config

logger = logging.getLogger(__name__)


def get_qdrant_client(url: str = config.QDRANT_URL) -> QdrantClient:
    """Create and validate a Qdrant client connection."""
    try:
        logger.info("Connecting to Qdrant at %s", url)
        client = QdrantClient(url=url)
        client.get_collections()
    except Exception as exc:
        logger.error("Qdrant connection failed: %s", exc)
        raise ConnectionError(f"Could not connect to Qdrant at {url}.") from exc

    logger.info("Qdrant connection is ready")
    return client


def create_collection(
    client: QdrantClient,
    collection_name: str = config.QDRANT_COLLECTION_NAME,
) -> None:
    """Create the transaction collection and payload indexes when missing."""
    collections = client.get_collections().collections
    if any(collection.name == collection_name for collection in collections):
        logger.info("Qdrant collection '%s' already exists", collection_name)
        return

    logger.info("Creating Qdrant collection '%s'", collection_name)
    client.create_collection(
        collection_name=collection_name,
        vectors_config={"dense": models.VectorParams(size=1024, distance=models.Distance.COSINE)},
        sparse_vectors_config={"sparse": models.SparseVectorParams(modifier=models.Modifier.IDF)},
    )

    indexes = [
        ("user_id", models.PayloadSchemaType.INTEGER),
        ("year", models.PayloadSchemaType.INTEGER),
        ("month", models.PayloadSchemaType.INTEGER),
        ("quarter", models.PayloadSchemaType.INTEGER),
        ("category", models.PayloadSchemaType.KEYWORD),
        ("merchant", models.PayloadSchemaType.KEYWORD),
        ("is_expense", models.PayloadSchemaType.BOOL),
    ]
    for field_name, field_schema in indexes:
        client.create_payload_index(
            collection_name=collection_name,
            field_name=field_name,
            field_schema=field_schema,
        )

    logger.info("Qdrant collection '%s' is ready", collection_name)
