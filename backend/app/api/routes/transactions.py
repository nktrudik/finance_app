import logging
from pathlib import Path

from fastapi import APIRouter, Depends, File, HTTPException, Query, UploadFile, status

from app.api.dependencies import get_indexing_service
from app.config import config
from app.core.models import User
from app.core.security import get_current_user
from app.schemas import (
    CategorySpend,
    MerchantSpend,
    MonthlySpend,
    RecurringCandidate,
    SourceDocument,
    SpendingSummary,
    UploadedFileSummary,
    UploadNextSteps,
    UploadResponse,
    UploadStatistics,
    UserSummary,
)
from app.services.analytics import TransactionAnalytics
from app.services.indexing_service import IndexingService
from app.services.types import AnalyticsSummary
from app.utils.csv_parser import CsvValidationError

logger = logging.getLogger(__name__)
router = APIRouter(prefix="/transactions", tags=["Transactions"])
legacy_router = APIRouter(tags=["Transactions"])


@router.post("/upload", response_model=UploadResponse)
async def upload_transactions(
    file: UploadFile = File(...),
    replace: bool = Query(False, description="Replace all existing indexed transactions."),
    current_user: User = Depends(get_current_user),
    indexing_service: IndexingService = Depends(get_indexing_service),
) -> UploadResponse:
    """Upload and index a transaction CSV for the authenticated user."""
    filename = Path(file.filename or "transactions.csv").name
    if not filename.lower().endswith(".csv"):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="File must be a CSV.",
        )

    previous_total = indexing_service.count_user_transactions(current_user.id)
    temp_path = config.TEMP_DIR / f"user_{current_user.id}_{filename}"
    content = await file.read()

    try:
        temp_path.write_bytes(content)
        load_result = indexing_service.load_from_csv(
            csv_path=temp_path,
            user_id=current_user.id,
            replace=replace,
        )
        total_indexed = indexing_service.count_user_transactions(current_user.id)
    except CsvValidationError as exc:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(exc)) from exc
    except Exception as exc:
        logger.error("CSV upload failed for user_id=%s: %s", current_user.id, exc, exc_info=True)
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Could not process the uploaded CSV.",
        ) from exc
    finally:
        temp_path.unlink(missing_ok=True)

    inserted_rows = load_result.upserted_rows if replace else max(total_indexed - previous_total, 0)
    updated_duplicates = max(load_result.upserted_rows - inserted_rows, 0)

    logger.info(
        "CSV upload indexed for user_id=%s processed=%s inserted=%s updated=%s skipped=%s",
        current_user.id,
        load_result.processed_rows,
        inserted_rows,
        updated_duplicates,
        load_result.skipped_invalid_rows,
    )

    return UploadResponse(
        status="success",
        message="CSV processed and indexed.",
        user=UserSummary(id=current_user.id, email=current_user.email),
        file=UploadedFileSummary(name=filename, size_kb=round(len(content) / 1024, 2)),
        statistics=UploadStatistics(
            processed_rows=load_result.processed_rows,
            inserted_rows=inserted_rows,
            updated_duplicates=updated_duplicates,
            skipped_invalid_rows=load_result.skipped_invalid_rows,
            total_indexed_transactions=total_indexed,
            mode="replace" if replace else "append",
        ),
        next_steps=UploadNextSteps(
            assistant_query="/api/v1/assistant/query",
            transaction_stats="/api/v1/transactions/stats",
            openapi_docs="/docs",
        ),
    )


@router.get("/stats", response_model=SpendingSummary)
async def transaction_stats(
    current_user: User = Depends(get_current_user),
    indexing_service: IndexingService = Depends(get_indexing_service),
) -> SpendingSummary:
    """Return deterministic spending analytics for the authenticated user."""
    transactions = indexing_service.get_user_transactions(current_user.id, limit=1000)
    summary = TransactionAnalytics().summarize(transactions)
    return _summary_schema(summary)


@legacy_router.post("/upload", include_in_schema=False)
async def legacy_upload_transactions(
    file: UploadFile = File(...),
    replace: bool = Query(False),
    current_user: User = Depends(get_current_user),
    indexing_service: IndexingService = Depends(get_indexing_service),
) -> UploadResponse:
    """Backward-compatible alias for early API clients."""
    return await upload_transactions(file, replace, current_user, indexing_service)


def _summary_schema(summary: AnalyticsSummary) -> SpendingSummary:
    return SpendingSummary(
        total_spending=summary.total_spending,
        transaction_count=summary.transaction_count,
        spending_by_category=[
            CategorySpend(category=item.category, total=item.total, count=item.count)
            for item in summary.spending_by_category
        ],
        top_merchants=[
            MerchantSpend(merchant=item.merchant, total=item.total, count=item.count)
            for item in summary.top_merchants
        ],
        monthly_summary=[
            MonthlySpend(month=item.month, total=item.total, count=item.count)
            for item in summary.monthly_summary
        ],
        recurring_candidates=[
            RecurringCandidate(
                merchant=item.merchant,
                category=item.category,
                occurrences=item.occurrences,
                average_amount=item.average_amount,
            )
            for item in summary.recurring_candidates
        ],
        biggest_expenses=[
            SourceDocument(
                id=item.id,
                date=item.date,
                amount=item.amount,
                category=item.category,
                description=item.description,
                merchant=item.merchant,
                currency=item.currency,
                score=item.score,
            )
            for item in summary.biggest_expenses
        ],
    )
