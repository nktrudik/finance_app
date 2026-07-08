from app.services.rag_service import RAGService
from app.services.types import ChatMessage, SourceTransaction


class FakeRetriever:
    async def search(self, query: str, user_id: int, limit: int) -> list[SourceTransaction]:
        return [
            SourceTransaction(
                id="tx-1",
                date="2026-06-01",
                amount=42.10,
                category="Restaurants",
                description="Lunch",
                merchant="Urban Bowl",
                currency="USD",
                score=0.5,
            )
        ]


class FakeLLM:
    async def generate(self, messages: list[ChatMessage]) -> str:
        return "Restaurants total: 42.10 USD."


class FakeStore:
    def get_user_transactions(self, user_id: int, limit: int = 1000) -> list[SourceTransaction]:
        return [
            SourceTransaction(
                id="tx-1",
                date="2026-06-01",
                amount=42.10,
                category="Restaurants",
                description="Lunch",
                merchant="Urban Bowl",
                currency="USD",
                score=1.0,
            )
        ]


async def test_rag_service_uses_mocked_llm() -> None:
    service = RAGService(
        retriever=FakeRetriever(),
        llm=FakeLLM(),
        indexing_service=FakeStore(),
    )

    result = await service.ask("How much did I spend on restaurants?", user_id=1)

    assert result.answer == "Restaurants total: 42.10 USD."
    assert len(result.sources) == 1
    assert result.analytics is not None
