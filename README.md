# Finly

Finly is a personal finance RAG assistant. It indexes uploaded bank transaction CSV files into Qdrant and lets users ask natural-language questions about spending, subscriptions, and unusual expenses.

Repository description suggestion: `AI-powered personal finance RAG assistant over bank transaction history.`

Suggested topics: `python`, `fastapi`, `vue`, `typescript`, `rag`, `qdrant`, `openai-api`, `embeddings`, `personal-finance`, `docker`.

## Problem

Personal finance exports are usually static CSV files. They are useful for records, but weak for questions like "How much did I spend on restaurants last month?" or "Which subscriptions look recurring?"

## Solution

Finly turns transaction history into a searchable finance assistant:

- Upload a bank transaction CSV.
- Validate and index rows into Qdrant with dense and sparse embeddings.
- Ask natural-language questions through a FastAPI backend and Vue dashboard.
- Combine hybrid retrieval with deterministic analytics for totals, top categories, merchants, recurring candidates, and biggest expenses.
- Return assistant answers with source transactions when relevant.

Finly does not connect to bank accounts. The portfolio MVP is intentionally CSV-based.

## Features

- FastAPI backend with JWT authentication.
- CSV upload endpoint with schema validation and upload statistics.
- Qdrant vector storage with user isolation through `user_id` filters.
- Hybrid retrieval using dense embeddings, sparse embeddings, and reciprocal rank fusion.
- Deterministic analytics for spending by category, top merchants, monthly summaries, recurring candidates, and biggest expenses.
- Vue 3 + TypeScript frontend with login/register, upload, dashboard, chat, source transactions, loading states, and error states.
- Docker Compose setup for backend, frontend, and Qdrant.
- Pytest, Ruff, Mypy, Bandit, and GitHub Actions CI.

## Demo Flow

1. Register a Finly account.
2. Upload `examples/sample_transactions.csv`.
3. Open the dashboard summary cards.
4. Ask: `Find recurring subscriptions.`
5. Review the answer and source transactions.

## Architecture

```mermaid
flowchart LR
    User[User] --> Frontend[Vue Frontend]
    Frontend --> Backend[FastAPI Backend]
    Backend --> Auth[Auth]
    Backend --> Upload[Transaction Upload]
    Backend --> Assistant[Assistant Query]
    Upload --> Parser[CSV Parser]
    Parser --> Embeddings[Embedding Service]
    Embeddings --> Qdrant[(Qdrant)]
    Assistant --> Retriever[Hybrid Retriever]
    Retriever --> Qdrant
    Retriever --> Fusion[RRF Fusion]
    Backend --> Analytics[Deterministic Analytics]
    Fusion --> Prompt[Prompt Builder]
    Analytics --> Prompt
    Prompt --> LLM[OpenAI-Compatible LLM]
    LLM --> Answer[Answer with Source Transactions]
    Answer --> Frontend
```

## Tech Stack

- Backend: Python 3.13, FastAPI, SQLAlchemy, Pydantic v2, Qdrant client.
- ML/RAG: fastembed dense embeddings, fastembed sparse embeddings, Qdrant, RRF fusion, OpenAI-compatible chat completions.
- Frontend: Vue 3, TypeScript, Vite.
- Quality: Pytest, Ruff, Mypy, Bandit.
- Runtime: Docker Compose.

## Screenshots

Screenshot placeholders are planned under:

- `docs/assets/dashboard.png`
- `docs/assets/assistant-chat.png`
- `docs/assets/upload-flow.png`

These files are not required for local development.

## Quick Start

```bash
cp backend/.env.example backend/.env
docker compose up --build
```

Open:

- Frontend: http://localhost:3000
- Backend API: http://localhost:8000
- Backend OpenAPI docs: http://localhost:8000/docs
- Qdrant API/dashboard: http://localhost:6333/dashboard

## Environment Variables

Backend values live in `backend/.env`.

| Variable | Purpose |
| --- | --- |
| `BACKEND_CORS_ORIGINS` | Comma-separated frontend origins allowed by CORS. |
| `SECRET_KEY` | JWT signing secret. Use a long random value outside local demos. |
| `ACCESS_TOKEN_EXPIRE_MINUTES` | JWT lifetime in minutes. |
| `DATABASE_URL` | SQLAlchemy database URL. The Docker default uses SQLite. |
| `QDRANT_URL` | Qdrant service URL. Docker uses `http://qdrant:6333`. |
| `API_KEY` | API key for the configured OpenAI-compatible LLM endpoint. |
| `BASE_URL` | OpenAI-compatible API base URL. |
| `LLM_MODEL_NAME` | Chat model used for assistant answers. |
| `DENSE_MODEL_NAME` | Dense embedding model name. |
| `SPARSE_MODEL_NAME` | Sparse embedding model name. |

Frontend values live in `frontend/.env`.

```bash
VITE_API_BASE_URL=http://localhost:8000
```

For this portfolio MVP, the frontend stores the JWT in `localStorage`. A production deployment should use stronger session handling, tighter token lifetimes, and additional CSRF/session protections where applicable.

## Expected CSV Columns

Required columns:

- `date`
- `amount`
- `category`
- `description`

Optional columns:

- `merchant`
- `currency`
- `mcc`
- `cashback`

Expenses should use negative amounts in the CSV. Finly stores expense magnitudes as positive values and keeps an `is_expense` flag for analytics.

## API Overview

```bash
curl -X POST http://localhost:8000/api/v1/auth/register \
  -H "Content-Type: application/json" \
  -d '{"email":"alex@example.com","username":"alex","password":"password123"}'
```

```bash
curl -X POST http://localhost:8000/api/v1/auth/login \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "username=alex&password=password123"
```

```bash
curl -X POST http://localhost:8000/api/v1/transactions/upload \
  -H "Authorization: Bearer <token>" \
  -F "file=@examples/sample_transactions.csv"
```

```bash
curl -X POST http://localhost:8000/api/v1/assistant/query \
  -H "Authorization: Bearer <token>" \
  -H "Content-Type: application/json" \
  -d '{"query":"Find recurring subscriptions."}'
```

## Example Questions

- How much did I spend on restaurants last month?
- Find recurring subscriptions.
- What were my biggest expenses in June?
- Show unusual spending patterns.
- How much did I spend on taxi and transport?

## Project Structure

```text
backend/app/api/routes/       FastAPI route modules
backend/app/core/             database, security, Qdrant, logging
backend/app/services/         indexing, retrieval, analytics, RAG, LLM
backend/app/utils/            CSV parsing and validation
frontend/src/                 Vue dashboard and API client
examples/                     synthetic CSV sample data
docs/                         product, API, and architecture documentation
```

## Testing And Quality Checks

```bash
make test
make lint
make security
make format
```

Equivalent commands:

```bash
ruff check --fix .
ruff format .
mypy .
bandit -r .
pytest
```

## Security Notes

- CORS is configured through `BACKEND_CORS_ORIGINS`; wildcard origins are not used.
- JWT secret, algorithm, and expiration are configurable.
- Passwords are hashed with Argon2 through Passlib.
- API errors are user-facing and do not expose internal stack traces.
- Logs avoid full transaction dumps and assistant prompts.
- Rate limiting is not implemented yet; add a gateway, middleware, or service-level limiter before public production exposure.

## Roadmap

- Add persisted transaction metadata in SQL for richer filtering and auditability.
- Add pagination for large user transaction histories.
- Add more deterministic query planners for date ranges and category matching.
- Add screenshots and a short demo video.
- Replace MVP token storage with production-grade session handling.

## Native iOS demo

The offline SwiftUI app is in [`ios/Finly`](ios/Finly/README.md). Open `ios/Finly/Main.xcodeproj` in Xcode 26.2 or newer, select the **Finly** scheme, and run on iOS 18.5+. Demo credentials: `demo / finly2026`. The native demo includes local transactions, CSV import, a finance chat, and demo subscription plans; it does not require the backend.
