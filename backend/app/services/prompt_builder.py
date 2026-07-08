from app.config import SYSTEM_PROMPT
from app.services.types import AnalyticsSummary, ChatMessage, SourceTransaction


class PromptBuilder:
    """Build assistant prompts from retrieved transactions and analytics."""

    def build_messages(
        self,
        query: str,
        transactions: list[SourceTransaction],
        analytics: AnalyticsSummary | None,
    ) -> list[ChatMessage]:
        """Return LLM chat messages for one assistant query."""
        context = self.format_context(transactions)
        analytics_context = self.format_analytics(analytics)
        user_content = (
            f"Transaction context:\n{context}\n\n"
            f"Deterministic analytics:\n{analytics_context}\n\n"
            f"User question: {query}"
        )
        return [
            {"role": "system", "content": SYSTEM_PROMPT},
            {"role": "user", "content": user_content},
        ]

    def format_context(self, transactions: list[SourceTransaction]) -> str:
        """Format retrieved transactions for the LLM."""
        if not transactions:
            return "No matching transactions were retrieved."

        lines = [f"Retrieved {len(transactions)} relevant transactions:"]
        for index, transaction in enumerate(transactions, start=1):
            merchant = f", merchant: {transaction.merchant}" if transaction.merchant else ""
            lines.append(
                f"{index}. {transaction.date}, {transaction.category}{merchant}, "
                f"{transaction.description}, {transaction.amount:.2f} "
                f"{transaction.currency}, relevance={transaction.score:.4f}"
            )
        return "\n".join(lines)

    def format_analytics(self, analytics: AnalyticsSummary | None) -> str:
        """Format deterministic analytics for the LLM."""
        if analytics is None:
            return "No deterministic analytics were requested for this query."

        category_lines = [
            f"- {item.category}: {item.total:.2f} across {item.count} transactions"
            for item in analytics.spending_by_category[:5]
        ]
        merchant_lines = [
            f"- {item.merchant}: {item.total:.2f} across {item.count} transactions"
            for item in analytics.top_merchants[:5]
        ]
        recurring_lines = [
            (
                f"- {item.merchant} ({item.category}): {item.occurrences} occurrences, "
                f"average {item.average_amount:.2f}"
            )
            for item in analytics.recurring_candidates[:5]
        ]

        return "\n".join(
            [
                f"Total spending: {analytics.total_spending:.2f}",
                f"Expense transaction count: {analytics.transaction_count}",
                "Top categories:",
                *(category_lines or ["- None"]),
                "Top merchants:",
                *(merchant_lines or ["- None"]),
                "Recurring candidates:",
                *(recurring_lines or ["- None"]),
            ]
        )
