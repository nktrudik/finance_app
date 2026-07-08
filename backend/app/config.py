from pathlib import Path
from typing import Self

from pydantic import Field, field_validator
from pydantic_settings import BaseSettings, SettingsConfigDict

BASE_DIR = Path(__file__).resolve().parent.parent


class Settings(BaseSettings):
    """Application settings loaded from environment variables."""

    ENVIRONMENT: str = "development"
    DEBUG: bool = False
    STORAGE_DIR: Path = BASE_DIR / "storage"

    API_HOST: str = "0.0.0.0"  # noqa: S104  # nosec B104
    API_PORT: int = 8000
    PORT: int | None = None
    BACKEND_CORS_ORIGINS: list[str] = Field(
        default_factory=lambda: ["http://localhost:3000", "http://localhost:5173"]
    )

    SECRET_KEY: str = "change-me-in-development"  # noqa: S105
    ALGORITHM: str = "HS256"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 10080

    DATA_DIR: Path = BASE_DIR / "data"
    MODELS_DIR: Path = BASE_DIR / "models"
    LOGS_DIR: Path = BASE_DIR / "logs"
    TEMP_DIR: Path = BASE_DIR / "temp"

    DATABASE_URL: str = f"sqlite:///{BASE_DIR / 'data' / 'app.db'}"
    QDRANT_URL: str = "http://localhost:6333"
    QDRANT_COLLECTION_NAME: str = "financial_transactions"

    API_KEY: str = ""
    BASE_URL: str = "https://openrouter.ai/api/v1"
    LLM_MODEL_NAME: str = "nex-agi/deepseek-v3.1-nex-n1:free"
    BATCH_SIZE: int = 50
    DENSE_MODEL_NAME: str = "BAAI/bge-large-en-v1.5"
    SPARSE_MODEL_NAME: str = "Qdrant/bm25"

    model_config = SettingsConfigDict(
        env_file=BASE_DIR / ".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    @field_validator("BACKEND_CORS_ORIGINS", mode="before")
    @classmethod
    def split_cors_origins(cls, value: object) -> list[str] | object:
        """Support comma-separated CORS origins from Docker and dotenv files."""
        if isinstance(value, str):
            return [origin.strip() for origin in value.split(",") if origin.strip()]
        return value

    @field_validator("DEBUG", mode="before")
    @classmethod
    def parse_debug(cls, value: object) -> bool | object:
        """Support boolean-like DEBUG values used by hosting platforms."""
        if isinstance(value, str) and value.lower() in {"release", "production", "prod"}:
            return False
        return value

    def model_post_init(self, __context: object) -> None:
        """Mirror platform-provided PORT into API_PORT when present."""
        if self.PORT is not None:
            self.API_PORT = self.PORT

    def ensure_directories(self) -> Self:
        """Create runtime directories used by SQLite, logs, models, and temp files."""
        for directory in [
            self.STORAGE_DIR,
            self.DATA_DIR,
            self.MODELS_DIR,
            self.LOGS_DIR,
            self.TEMP_DIR,
        ]:
            directory.mkdir(parents=True, exist_ok=True)
        return self


config = Settings().ensure_directories()

SYSTEM_PROMPT = """
You are Finly, an AI-powered personal finance assistant.

Use only the supplied transaction context and analytics summary. Do not invent missing
transactions, categories, merchants, dates, or totals. If the retrieved data appears
incomplete, state that clearly.

When answering spending questions, show the calculation behind totals or averages.
For example: "Restaurants total: 42.10 + 18.90 = 61.00 USD." Keep advice factual,
non-judgmental, and limited to clear patterns in the data. Do not provide investment,
tax, legal, or credit decisions.

Return plain English text. Avoid markdown tables unless the user explicitly asks for a
table. Include concise source references when useful.
""".strip()
