import csv
import logging
from datetime import date, datetime
from pathlib import Path

from app.services.types import CsvParseResult, TransactionRecord

logger = logging.getLogger(__name__)

REQUIRED_COLUMNS = {"date", "amount", "category", "description"}
DATE_FORMATS = ("%Y-%m-%d", "%m/%d/%Y", "%d.%m.%Y", "%Y-%m-%d %H:%M:%S")


class CsvValidationError(ValueError):
    """Raised when an uploaded CSV cannot be parsed as transaction data."""


def parse_transactions_csv(file_path: str | Path) -> CsvParseResult:
    """Parse and validate a CSV file with transaction history."""
    path = Path(file_path)
    logger.info("Parsing transaction CSV at %s", path)

    with path.open(mode="r", encoding="utf-8-sig", newline="") as file_handle:
        sample = file_handle.read(2048)
        file_handle.seek(0)
        dialect = csv.Sniffer().sniff(sample, delimiters=",;") if sample else csv.excel
        reader = csv.DictReader(file_handle, dialect=dialect)

        if reader.fieldnames is None:
            raise CsvValidationError("CSV must include a header row.")

        normalized_headers = {header.strip().lower() for header in reader.fieldnames}
        missing_columns = REQUIRED_COLUMNS - normalized_headers
        if missing_columns:
            missing = ", ".join(sorted(missing_columns))
            raise CsvValidationError(f"CSV must include columns: {missing}.")

        transactions: list[TransactionRecord] = []
        processed_rows = 0
        skipped_rows = 0

        for row in reader:
            processed_rows += 1
            normalized_row = {
                key.strip().lower(): (value or "").strip()
                for key, value in row.items()
                if key is not None
            }
            try:
                transactions.append(_parse_row(normalized_row))
            except CsvValidationError as exc:
                skipped_rows += 1
                logger.warning("Skipping invalid CSV row %s: %s", processed_rows, exc)

    logger.info(
        "CSV parsing finished: processed=%s valid=%s skipped=%s",
        processed_rows,
        len(transactions),
        skipped_rows,
    )
    return CsvParseResult(
        transactions=transactions,
        processed_rows=processed_rows,
        skipped_invalid_rows=skipped_rows,
    )


def format_transaction_text(transaction: TransactionRecord) -> str:
    """Return transaction text suitable for embedding."""
    return transaction.embedding_text()


def _parse_row(row: dict[str, str]) -> TransactionRecord:
    date_value = _parse_date(row.get("date", ""))
    amount = _parse_amount(row.get("amount", ""))
    category = row.get("category", "").strip()
    description = row.get("description", "").strip()

    if not category:
        raise CsvValidationError("category is required")
    if not description:
        raise CsvValidationError("description is required")

    currency = row.get("currency", "USD").strip().upper() or "USD"
    merchant = row.get("merchant", "").strip() or None
    mcc = row.get("mcc", "").strip() or None
    cashback = _parse_optional_amount(row.get("cashback", ""))

    return TransactionRecord(
        date=date_value,
        amount=abs(amount),
        category=category,
        description=description,
        merchant=merchant,
        currency=currency,
        mcc=mcc,
        cashback=cashback,
        is_expense=amount < 0,
    )


def _parse_date(raw_value: str) -> date:
    if not raw_value:
        raise CsvValidationError("date is required")

    for date_format in DATE_FORMATS:
        try:
            return datetime.strptime(raw_value, date_format).date()
        except ValueError:
            continue

    raise CsvValidationError("date must use YYYY-MM-DD, MM/DD/YYYY, or DD.MM.YYYY format")


def _parse_amount(raw_value: str) -> float:
    if not raw_value:
        raise CsvValidationError("amount is required")

    cleaned = raw_value.replace(" ", "").replace(",", ".")
    try:
        return float(cleaned)
    except ValueError as exc:
        raise CsvValidationError("amount must be numeric") from exc


def _parse_optional_amount(raw_value: str) -> float:
    if not raw_value:
        return 0.0
    return _parse_amount(raw_value)
