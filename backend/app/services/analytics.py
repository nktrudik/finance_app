from collections import defaultdict

from app.services.types import (
    AnalyticsSummary,
    CategoryTotal,
    MerchantTotal,
    MonthlyTotal,
    RecurringPattern,
    SourceTransaction,
)


class TransactionAnalytics:
    """Compute deterministic spending analytics from transactions."""

    def summarize(self, transactions: list[SourceTransaction]) -> AnalyticsSummary:
        """Return category, merchant, monthly, recurring, and biggest expense summaries."""
        expense_transactions = [
            transaction for transaction in transactions if transaction.is_expense
        ]
        category_totals = _sum_by_category(expense_transactions)
        merchant_totals = _sum_by_merchant(expense_transactions)
        monthly_totals = _sum_by_month(expense_transactions)
        recurring_candidates = _find_recurring_candidates(expense_transactions)
        biggest_expenses = sorted(
            expense_transactions,
            key=lambda transaction: transaction.amount,
            reverse=True,
        )[:5]

        return AnalyticsSummary(
            total_spending=round(
                sum(transaction.amount for transaction in expense_transactions),
                2,
            ),
            transaction_count=len(expense_transactions),
            spending_by_category=category_totals[:8],
            top_merchants=merchant_totals[:8],
            monthly_summary=monthly_totals,
            recurring_candidates=recurring_candidates[:8],
            biggest_expenses=biggest_expenses,
        )


def _sum_by_category(transactions: list[SourceTransaction]) -> list[CategoryTotal]:
    totals: dict[str, float] = defaultdict(float)
    counts: dict[str, int] = defaultdict(int)
    for transaction in transactions:
        totals[transaction.category] += transaction.amount
        counts[transaction.category] += 1
    return [
        CategoryTotal(category=category, total=round(total, 2), count=counts[category])
        for category, total in sorted(totals.items(), key=lambda item: item[1], reverse=True)
    ]


def _sum_by_merchant(transactions: list[SourceTransaction]) -> list[MerchantTotal]:
    totals: dict[str, float] = defaultdict(float)
    counts: dict[str, int] = defaultdict(int)
    for transaction in transactions:
        merchant = transaction.merchant or transaction.description
        totals[merchant] += transaction.amount
        counts[merchant] += 1
    return [
        MerchantTotal(merchant=merchant, total=round(total, 2), count=counts[merchant])
        for merchant, total in sorted(totals.items(), key=lambda item: item[1], reverse=True)
    ]


def _sum_by_month(transactions: list[SourceTransaction]) -> list[MonthlyTotal]:
    totals: dict[str, float] = defaultdict(float)
    counts: dict[str, int] = defaultdict(int)
    for transaction in transactions:
        month = transaction.date[:7]
        totals[month] += transaction.amount
        counts[month] += 1
    return [
        MonthlyTotal(month=month, total=round(total, 2), count=counts[month])
        for month, total in sorted(totals.items())
    ]


def _find_recurring_candidates(transactions: list[SourceTransaction]) -> list[RecurringPattern]:
    grouped: dict[tuple[str, str], list[SourceTransaction]] = defaultdict(list)
    for transaction in transactions:
        merchant = transaction.merchant or transaction.description
        grouped[(merchant, transaction.category)].append(transaction)

    patterns: list[RecurringPattern] = []
    for (merchant, category), items in grouped.items():
        if len(items) < 2:
            continue
        average_amount = round(sum(item.amount for item in items) / len(items), 2)
        patterns.append(
            RecurringPattern(
                merchant=merchant,
                category=category,
                occurrences=len(items),
                average_amount=average_amount,
            )
        )

    return sorted(patterns, key=lambda pattern: pattern.occurrences, reverse=True)
