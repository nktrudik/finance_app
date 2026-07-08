from dataclasses import dataclass
from datetime import date
from typing import Literal, TypedDict


class SparseEmbedding(TypedDict):
    """Sparse vector representation accepted by Qdrant."""

    indices: list[int]
    values: list[float]


class ChatMessage(TypedDict):
    """Chat message sent to an LLM provider."""

    role: Literal["system", "user", "assistant"]
    content: str


PayloadValue = str | int | float | bool | None
TransactionPayload = dict[str, PayloadValue]


@dataclass(frozen=True, slots=True)
class TransactionRecord:
    """Validated transaction parsed from a CSV file."""

    date: date
    amount: float
    category: str
    description: str
    merchant: str | None
    currency: str
    mcc: str | None
    cashback: float
    is_expense: bool

    @property
    def iso_date(self) -> str:
        """Return the transaction date in ISO format."""
        return self.date.isoformat()

    def embedding_text(self) -> str:
        """Return a compact text representation for embedding."""
        merchant_part = f" merchant {self.merchant}" if self.merchant else ""
        return (
            f"{self.iso_date} {self.category}{merchant_part} "
            f"{self.description} {self.amount:.2f} {self.currency}"
        )

    def to_payload(self, user_id: int) -> TransactionPayload:
        """Convert the transaction into a Qdrant payload."""
        return {
            "date": self.iso_date,
            "amount": self.amount,
            "category": self.category,
            "description": self.description,
            "merchant": self.merchant,
            "currency": self.currency,
            "mcc": self.mcc,
            "cashback": self.cashback,
            "is_expense": self.is_expense,
            "user_id": user_id,
            "year": self.date.year,
            "month": self.date.month,
            "quarter": (self.date.month - 1) // 3 + 1,
            "day_of_week": self.date.weekday(),
        }


@dataclass(frozen=True, slots=True)
class CsvParseResult:
    """Parsed CSV transactions and row-level validation counts."""

    transactions: list[TransactionRecord]
    processed_rows: int
    skipped_invalid_rows: int


@dataclass(frozen=True, slots=True)
class UploadLoadResult:
    """Result returned after upserting parsed transactions."""

    processed_rows: int
    valid_rows: int
    skipped_invalid_rows: int
    upserted_rows: int


@dataclass(frozen=True, slots=True)
class SourceTransaction:
    """Transaction source returned from retrieval or analytics."""

    id: str
    date: str
    amount: float
    category: str
    description: str
    merchant: str | None
    currency: str
    score: float
    is_expense: bool = True


@dataclass(frozen=True, slots=True)
class AssistantResult:
    """Assistant response before conversion to API schemas."""

    query: str
    answer: str
    sources: list[SourceTransaction]
    analytics: "AnalyticsSummary | None"


@dataclass(frozen=True, slots=True)
class CategoryTotal:
    """Category-level spending total."""

    category: str
    total: float
    count: int


@dataclass(frozen=True, slots=True)
class MerchantTotal:
    """Merchant-level spending total."""

    merchant: str
    total: float
    count: int


@dataclass(frozen=True, slots=True)
class MonthlyTotal:
    """Monthly spending total."""

    month: str
    total: float
    count: int


@dataclass(frozen=True, slots=True)
class RecurringPattern:
    """Potential recurring transaction pattern."""

    merchant: str
    category: str
    occurrences: int
    average_amount: float


@dataclass(frozen=True, slots=True)
class AnalyticsSummary:
    """Deterministic spending analytics."""

    total_spending: float
    transaction_count: int
    spending_by_category: list[CategoryTotal]
    top_merchants: list[MerchantTotal]
    monthly_summary: list[MonthlyTotal]
    recurring_candidates: list[RecurringPattern]
    biggest_expenses: list[SourceTransaction]
