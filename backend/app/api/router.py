from fastapi import APIRouter

from app.api.routes import auth, rag, transactions

api_router = APIRouter(prefix="/api/v1")
api_router.include_router(auth.router)
api_router.include_router(transactions.router)
api_router.include_router(transactions.legacy_router)
api_router.include_router(rag.router)
api_router.include_router(rag.legacy_router)
