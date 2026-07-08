from fastapi import APIRouter

from app.schemas import HealthResponse
from app.services import runtime

router = APIRouter(tags=["Health"])


@router.get("/health", response_model=HealthResponse)
async def health_check() -> HealthResponse:
    """Return service readiness for the API and supporting components."""
    services: dict[str, str | int] = {
        "api": "ok",
        "qdrant": "ready" if runtime.qdrant_client is not None else "not_ready",
        "embedding": "ready" if runtime.embedding_service is not None else "not_ready",
        "indexing": "ready" if runtime.indexing_service is not None else "not_ready",
    }
    status = "ok" if all(value in {"ok", "ready"} for value in services.values()) else "degraded"
    return HealthResponse(status=status, services=services)


@router.get("/", include_in_schema=False)
async def root() -> dict[str, str]:
    """Return a compact root response."""
    return {"name": "Finly", "status": "ok", "docs": "/docs"}
