from datetime import datetime

from pydantic import BaseModel, ConfigDict, EmailStr, Field


class UserRegister(BaseModel):
    """Registration request for a Finly account."""

    email: EmailStr = Field(..., description="User email address")
    username: str = Field(..., min_length=3, max_length=50, description="Unique username")
    password: str = Field(..., min_length=8, max_length=100, description="Account password")

    model_config = ConfigDict(
        json_schema_extra={
            "example": {
                "email": "alex@example.com",
                "username": "alex",
                "password": "example-password-only",  # nosec B105
            }
        }
    )


class UserResponse(BaseModel):
    """Public user representation returned by the API."""

    id: int
    email: str
    username: str
    created_at: datetime

    model_config = ConfigDict(from_attributes=True)


class Token(BaseModel):
    """JWT bearer token response."""

    access_token: str = Field(..., description="JWT access token")
    token_type: str = Field(default="bearer", description="Token type")

    model_config = ConfigDict(
        json_schema_extra={
            "example": {
                "access_token": "example.jwt.token",  # nosec B105
                "token_type": "bearer",  # nosec B105
            }
        }
    )


class UserSummary(BaseModel):
    """User data included in upload responses."""

    id: int
    email: str


class UploadedFileSummary(BaseModel):
    """Uploaded file metadata."""

    name: str
    size_kb: float


class UploadStatistics(BaseModel):
    """CSV ingestion and indexing statistics."""

    processed_rows: int
    inserted_rows: int
    updated_duplicates: int
    skipped_invalid_rows: int
    total_indexed_transactions: int
    mode: str


class UploadNextSteps(BaseModel):
    """Useful API paths after a successful upload."""

    assistant_query: str
    transaction_stats: str
    openapi_docs: str


class UploadResponse(BaseModel):
    """Response returned after indexing uploaded transactions."""

    status: str
    message: str
    user: UserSummary
    file: UploadedFileSummary
    statistics: UploadStatistics
    next_steps: UploadNextSteps


class SourceDocument(BaseModel):
    """Source transaction used by the assistant."""

    id: str
    date: str
    amount: float
    category: str
    description: str
    merchant: str | None = None
    currency: str = "USD"
    score: float | None = None


class QueryRequest(BaseModel):
    """Natural-language question for the Finly assistant."""

    query: str = Field(
        ...,
        min_length=3,
        max_length=500,
        description="Question about uploaded transaction history",
    )

    model_config = ConfigDict(
        json_schema_extra={"example": {"query": "How much did I spend on restaurants last month?"}}
    )


class CategorySpend(BaseModel):
    """Total spending for one category."""

    category: str
    total: float
    count: int


class MerchantSpend(BaseModel):
    """Total spending for one merchant or description."""

    merchant: str
    total: float
    count: int


class MonthlySpend(BaseModel):
    """Monthly spending total."""

    month: str
    total: float
    count: int


class RecurringCandidate(BaseModel):
    """Potential recurring transaction pattern."""

    merchant: str
    category: str
    occurrences: int
    average_amount: float


class SpendingSummary(BaseModel):
    """Deterministic finance analytics returned by the backend."""

    total_spending: float
    transaction_count: int
    spending_by_category: list[CategorySpend] = Field(default_factory=list)
    top_merchants: list[MerchantSpend] = Field(default_factory=list)
    monthly_summary: list[MonthlySpend] = Field(default_factory=list)
    recurring_candidates: list[RecurringCandidate] = Field(default_factory=list)
    biggest_expenses: list[SourceDocument] = Field(default_factory=list)


class QueryResponse(BaseModel):
    """Assistant answer with source transactions and optional analytics."""

    query: str
    answer: str
    sources: list[SourceDocument] = Field(default_factory=list)
    found_count: int = 0
    analytics: SpendingSummary | None = None


class HealthResponse(BaseModel):
    """Application health response."""

    status: str
    services: dict[str, str | int]
