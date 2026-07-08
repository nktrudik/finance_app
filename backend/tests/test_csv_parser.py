from pathlib import Path

import pytest

from app.utils.csv_parser import CsvValidationError, parse_transactions_csv


def test_csv_parser_validates_required_schema(tmp_path: Path) -> None:
    csv_path = tmp_path / "missing_columns.csv"
    csv_path.write_text("date,amount,category\n2026-06-01,-10.00,Restaurants\n", encoding="utf-8")

    with pytest.raises(CsvValidationError, match="description"):
        parse_transactions_csv(csv_path)


def test_csv_parser_returns_valid_rows_and_skipped_rows(tmp_path: Path) -> None:
    csv_path = tmp_path / "transactions.csv"
    csv_path.write_text(
        "\n".join(
            [
                "date,amount,category,description,merchant,currency",
                "2026-06-01,-42.10,Restaurants,Lunch,Urban Bowl,USD",
                "bad-date,-10.00,Transport,Ride,CityRide,USD",
            ]
        ),
        encoding="utf-8",
    )

    result = parse_transactions_csv(csv_path)

    assert result.processed_rows == 2
    assert result.skipped_invalid_rows == 1
    assert len(result.transactions) == 1
    assert result.transactions[0].category == "Restaurants"
