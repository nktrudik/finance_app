# API

Base URL for local development: `http://localhost:8000`.

## Register

`POST /api/v1/auth/register`

```json
{
  "email": "alex@example.com",
  "username": "alex",
  "password": "password123"
}
```

Returns public user data.

## Login

`POST /api/v1/auth/login`

Content type: `application/x-www-form-urlencoded`

```text
username=alex&password=password123
```

Returns:

```json
{
  "access_token": "<jwt>",
  "token_type": "bearer"
}
```

## Upload Transactions

`POST /api/v1/transactions/upload`

Headers:

```text
Authorization: Bearer <jwt>
```

Multipart form fields:

- `file`: CSV file.
- `replace`: optional boolean query parameter.

Returns upload statistics:

- processed rows
- inserted rows
- updated duplicates
- skipped invalid rows
- total indexed transactions

## Transaction Stats

`GET /api/v1/transactions/stats`

Headers:

```text
Authorization: Bearer <jwt>
```

Returns deterministic analytics:

- total spending
- transaction count
- spending by category
- top merchants
- monthly summary
- recurring candidates
- biggest expenses

## Query Assistant

`POST /api/v1/assistant/query`

Headers:

```text
Authorization: Bearer <jwt>
Content-Type: application/json
```

Body:

```json
{
  "query": "Find recurring subscriptions."
}
```

Returns:

- assistant answer
- source transactions
- found source count
- deterministic analytics for aggregation-oriented queries

## Health

`GET /health`

Returns API, Qdrant, embedding, and indexing readiness.
