from app.services.retrieval import (
    QueryClassifier,
    QueryIntent,
    SearchResult,
    reciprocal_rank_fusion,
)


def test_rrf_fusion_prefers_items_seen_by_both_retrievers() -> None:
    shared_payload = {
        "date": "2026-06-01",
        "amount": 42.10,
        "category": "Restaurants",
        "description": "Lunch",
        "currency": "USD",
        "is_expense": True,
    }
    dense = [
        SearchResult(point_id="dense-only", payload={**shared_payload, "description": "Coffee"}),
        SearchResult(point_id="shared", payload=shared_payload),
    ]
    sparse = [
        SearchResult(point_id="shared", payload=shared_payload),
        SearchResult(point_id="sparse-only", payload={**shared_payload, "description": "Dinner"}),
    ]

    fused = reciprocal_rank_fusion(dense, sparse, limit=3)

    assert fused[0].id == "shared"
    assert len(fused) == 3


def test_query_classifier_estimates_aggregation_limits() -> None:
    classification = QueryClassifier().classify("How much did I spend on restaurants last month?")

    assert classification.intent == QueryIntent.AGGREGATION
    assert classification.limit == 300
    assert classification.use_full_analytics is True
