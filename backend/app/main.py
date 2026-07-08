import logging
from collections.abc import AsyncIterator
from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.api.router import api_router
from app.api.routes.health import router as health_router
from app.config import config
from app.core.database import Base, engine
from app.core.logging_config import setup_logging
from app.core.qdrant_client import create_collection, get_qdrant_client
from app.services import runtime
from app.services.embedding_service import EmbeddingService
from app.services.indexing_service import IndexingService

setup_logging()
logger = logging.getLogger(__name__)


@asynccontextmanager
async def lifespan(_app: FastAPI) -> AsyncIterator[None]:
    """Initialize runtime dependencies for the Finly API."""
    logger.info("Starting Finly API")
    Base.metadata.create_all(bind=engine)

    try:
        runtime.qdrant_client = get_qdrant_client(config.QDRANT_URL)
        create_collection(runtime.qdrant_client, config.QDRANT_COLLECTION_NAME)
        runtime.embedding_service = EmbeddingService(
            cache_dir=str(config.MODELS_DIR),
            batch_size=config.BATCH_SIZE,
        )
        runtime.indexing_service = IndexingService(
            qdrant_client=runtime.qdrant_client,
            embedder=runtime.embedding_service,
        )
        logger.info("Finly services are ready")
    except Exception as exc:
        runtime.qdrant_client = None
        runtime.embedding_service = None
        runtime.indexing_service = None
        logger.error("Finly started in degraded mode: %s", exc)

    yield

    if runtime.qdrant_client is not None:
        runtime.qdrant_client.close()
    runtime.qdrant_client = None
    runtime.embedding_service = None
    runtime.indexing_service = None
    logger.info("Finly API stopped")


app = FastAPI(
    title="Finly",
    description="AI-powered personal finance RAG assistant over uploaded bank transactions.",
    version="1.0.0",
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=config.BACKEND_CORS_ORIGINS,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(health_router)
app.include_router(api_router)
