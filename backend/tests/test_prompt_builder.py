from app.services.analytics import TransactionAnalytics
from app.services.prompt_builder import PromptBuilder
from app.services.types import SourceTransaction


def test_prompt_builder_includes_context_and_analytics() -> None:
    transaction = SourceTransaction(
        id="tx-1",
        date="2026-06-01",
        amount=42.10,
        category="Restaurants",
        description="Lunch",
        merchant="Urban Bowl",
        currency="USD",
        score=0.5,
    )
    analytics = TransactionAnalytics().summarize([transaction])

    messages = PromptBuilder().build_messages(
        query="How much did I spend on restaurants?",
        transactions=[transaction],
        analytics=analytics,
    )

    assert messages[0]["role"] == "system"
    assert "Urban Bowl" in messages[1]["content"]
    assert "Total spending: 42.10" in messages[1]["content"]
