import logging
from typing import Protocol

from app.services.analytics import TransactionAnalytics
from app.services.llm_service import LLMService
from app.services.prompt_builder import PromptBuilder
from app.services.retrieval import HybridSearchService, QueryClassifier
from app.services.types import AnalyticsSummary, AssistantResult, ChatMessage, SourceTransaction

logger = logging.getLogger(__name__)


class Retriever(Protocol):
    """Search dependency used by the RAG service."""

    async def search(self, query: str, user_id: int, limit: int) -> list[SourceTransaction]:
        """Return relevant source transactions."""


class Generator(Protocol):
    """LLM dependency used by the RAG service."""

    async def generate(self, messages: list[ChatMessage]) -> str:
        """Generate a text answer."""


class TransactionStore(Protocol):
    """Transaction source used for deterministic analytics."""

    def get_user_transactions(self, user_id: int, limit: int = 1000) -> list[SourceTransaction]:
        """Fetch transactions for one user."""


class RAGService:
    """Coordinate retrieval, deterministic analytics, prompting, and generation."""

    def __init__(
        self,
        retriever: Retriever,
        llm: Generator,
        indexing_service: TransactionStore,
        prompt_builder: PromptBuilder | None = None,
        analytics: TransactionAnalytics | None = None,
        classifier: QueryClassifier | None = None,
    ) -> None:
        self.retriever = retriever
        self.llm = llm
        self.indexing_service = indexing_service
        self.prompt_builder = prompt_builder or PromptBuilder()
        self.analytics = analytics or TransactionAnalytics()
        self.classifier = classifier or QueryClassifier()

    async def ask(self, query: str, user_id: int) -> AssistantResult:
        """Answer one user question over that user's indexed transactions."""
        classification = self.classifier.classify(query)
        sources = await self.retriever.search(query, user_id, classification.limit)

        analytics_summary: AnalyticsSummary | None = None
        if classification.use_full_analytics:
            user_transactions = self.indexing_service.get_user_transactions(user_id, limit=1000)
            analytics_summary = self.analytics.summarize(user_transactions)

        messages = self.prompt_builder.build_messages(query, sources, analytics_summary)
        answer = await self.llm.generate(messages)
        logger.info(
            "Assistant query completed for user_id=%s with %s sources",
            user_id,
            len(sources),
        )
        return AssistantResult(
            query=query,
            answer=answer,
            sources=sources,
            analytics=analytics_summary,
        )


def build_rag_service(
    retriever: HybridSearchService,
    indexing_service: TransactionStore,
) -> RAGService:
    """Create the default RAG service for a request."""
    return RAGService(
        retriever=retriever,
        llm=LLMService(),
        indexing_service=indexing_service,
    )
