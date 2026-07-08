# Architecture

Finly is a modular monolith with a FastAPI backend, Vue frontend, SQLite user database, and Qdrant vector store.

## Backend API

The backend exposes `/api/v1` endpoints for authentication, transaction upload, transaction statistics, and assistant queries. `/health` remains outside the API prefix for container and platform checks.

Route modules:

- `app/api/routes/auth.py`
- `app/api/routes/transactions.py`
- `app/api/routes/rag.py`
- `app/api/routes/health.py`

## Auth

Users register with email, username, and password. Passwords are hashed with Argon2. Login returns a JWT bearer token signed with configurable settings from `backend/.env`.

## CSV Ingestion

CSV upload validates required columns:

- `date`
- `amount`
- `category`
- `description`

Optional columns are `merchant`, `currency`, `mcc`, and `cashback`. Invalid rows are skipped and counted. The raw uploaded file is written only to a temporary path during processing and deleted after indexing.

## Transaction Indexing

Each valid transaction is converted into embedding text and Qdrant payload metadata. Transaction IDs are deterministic hashes over user ID and transaction fields, so repeated uploads update duplicates instead of creating unlimited copies.

Payload fields include date, amount, category, description, merchant, currency, `is_expense`, `user_id`, year, month, quarter, and day of week.

## Dense And Sparse Embeddings

Finly uses fastembed for:

- Dense semantic embeddings.
- Sparse lexical embeddings.

Both vectors are stored in the same Qdrant point.

## Qdrant Collection

The `financial_transactions` collection contains:

- Dense vector named `dense`.
- Sparse vector named `sparse`.
- Payload indexes for user, date parts, category, merchant, and expense filtering.

All retrieval uses a `user_id` filter so one user cannot search another user's transaction history.

## RRF Fusion

The hybrid retriever runs dense search and sparse search separately. Reciprocal rank fusion combines both rankings so exact merchant/category matches and semantic matches can both influence the final source list.

## Assistant Query Flow

1. User asks a question in the frontend.
2. Backend classifies the query intent and estimates a retrieval limit.
3. Hybrid search retrieves source transactions from Qdrant.
4. For aggregation-oriented questions, deterministic analytics are computed over the user's indexed transactions.
5. Prompt builder passes transaction context and analytics to the LLM.
6. The API returns the assistant answer, source transactions, and analytics when applicable.

## Frontend Flow

The Vue frontend stores the JWT in `localStorage` for the portfolio MVP. Authenticated users can upload CSV files, view spending cards, ask suggested or custom finance questions, and inspect source transactions returned by the assistant.
