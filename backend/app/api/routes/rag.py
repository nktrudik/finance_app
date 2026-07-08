import logging

from fastapi import APIRouter, Depends, HTTPException, status

from app.api.dependencies import get_hybrid_search_service, get_indexing_service
from app.core.models import User
from app.core.security import get_current_user
from app.schemas import QueryRequest, QueryResponse, SourceDocument, SpendingSummary
from app.services.indexing_service import IndexingService
from app.services.llm_service import LLMService
from app.services.rag_service import RAGService
from app.services.retrieval import HybridSearchService
from app.services.types import AnalyticsSummary, AssistantResult

from .transactions import _summary_schema

logger = logging.getLogger(__name__)
router = APIRouter(prefix="/assistant", tags=["Assistant"])
legacy_router = APIRouter(tags=["Assistant"])


@router.post("/query", response_model=QueryResponse)
async def query_assistant(
    request: QueryRequest,
    current_user: User = Depends(get_current_user),
    retriever: HybridSearchService = Depends(get_hybrid_search_service),
    indexing_service: IndexingService = Depends(get_indexing_service),
) -> QueryResponse:
    """Ask Finly a natural-language question about indexed transactions."""
    try:
        rag_service = RAGService(
            retriever=retriever,
            llm=LLMService(),
            indexing_service=indexing_service,
        )
        result = await rag_service.ask(query=request.query, user_id=current_user.id)
    except ValueError as exc:
        logger.error("Assistant configuration error: %s", exc)
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Assistant generation is not configured.",
        ) from exc
    except Exception as exc:
        logger.error(
            "Assistant query failed for user_id=%s: %s",
            current_user.id,
            exc,
            exc_info=True,
        )
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Could not answer the assistant query.",
        ) from exc

    return _query_response(result)


@legacy_router.post("/query", include_in_schema=False)
async def legacy_query_assistant(
    request: QueryRequest,
    current_user: User = Depends(get_current_user),
    retriever: HybridSearchService = Depends(get_hybrid_search_service),
    indexing_service: IndexingService = Depends(get_indexing_service),
) -> QueryResponse:
    """Backward-compatible alias for early API clients."""
    return await query_assistant(request, current_user, retriever, indexing_service)


def _query_response(result: AssistantResult) -> QueryResponse:
    return QueryResponse(
        query=result.query,
        answer=result.answer,
        sources=[
            SourceDocument(
                id=source.id,
                date=source.date,
                amount=source.amount,
                category=source.category,
                description=source.description,
                merchant=source.merchant,
                currency=source.currency,
                score=source.score,
            )
            for source in result.sources
        ],
        found_count=len(result.sources),
        analytics=_analytics_schema(result.analytics),
    )


def _analytics_schema(summary: AnalyticsSummary | None) -> SpendingSummary | None:
    if summary is None:
        return None
    return _summary_schema(summary)
