# Product

## Target User

Finly is built for people who export bank transactions to CSV and want fast answers about their spending without manually building spreadsheets.

## User Flow

1. Create an account.
2. Upload a transaction CSV.
3. Review upload statistics.
4. Open spending summary cards.
5. Ask natural-language questions about expenses.
6. Inspect source transactions behind assistant answers.

## Problem Solved

CSV exports contain useful personal finance history, but they are hard to query conversationally. Finly combines deterministic finance analytics with hybrid retrieval so users can ask questions about totals, merchants, subscriptions, and patterns.

## Current Scope

Supported:

- CSV-based transaction upload.
- JWT auth.
- Qdrant-backed hybrid retrieval.
- Deterministic analytics for common spending summaries.
- LLM-generated explanations grounded in retrieved transactions.

Not supported yet:

- Direct bank connections.
- Multi-account sync.
- Budget enforcement.
- Investment, tax, legal, credit, or financial planning advice.
- Production session management.
- Rate limiting.
