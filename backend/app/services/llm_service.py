import logging
from collections.abc import Sequence
from typing import cast

from openai import AsyncOpenAI
from openai.types.chat import ChatCompletionMessageParam

from app.config import config
from app.services.types import ChatMessage

logger = logging.getLogger(__name__)


class LLMService:
    """Thin async client for the configured OpenAI-compatible LLM endpoint."""

    def __init__(self) -> None:
        if not config.API_KEY:
            raise ValueError("API_KEY is not configured.")

        self.client = AsyncOpenAI(
            base_url=config.BASE_URL,
            api_key=config.API_KEY,
            default_headers={
                "HTTP-Referer": "https://github.com/nktrudik/finance_app",
                "X-Title": "Finly",
            },
        )

    async def generate(
        self,
        messages: Sequence[ChatMessage],
        model: str = config.LLM_MODEL_NAME,
    ) -> str:
        """Generate an assistant answer from chat messages."""
        try:
            api_messages = [cast(ChatCompletionMessageParam, dict(message)) for message in messages]
            response = await self.client.chat.completions.create(
                model=model,
                messages=api_messages,
                temperature=0.2,
                max_tokens=700,
            )
        except Exception as exc:
            logger.error("LLM generation failed: %s", exc)
            raise

        answer = response.choices[0].message.content or ""
        token_count = response.usage.total_tokens if response.usage else 0
        logger.info("LLM response generated with %s tokens", token_count)
        return answer
