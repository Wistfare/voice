from collections.abc import AsyncIterator
from contextlib import asynccontextmanager

import httpx
from fastapi import FastAPI

from app.api import auth, billing, understanding
from app.core.config import get_settings
from app.core.database import create_schema, get_engine


@asynccontextmanager
async def lifespan(app: FastAPI) -> AsyncIterator[None]:
    await create_schema()
    app.state.http_client = httpx.AsyncClient(
        timeout=httpx.Timeout(20, connect=5),
        follow_redirects=False,
    )
    yield
    await app.state.http_client.aclose()
    await get_engine().dispose()


settings = get_settings()
app = FastAPI(
    title=settings.service_name,
    version="0.1.0",
    docs_url="/docs" if settings.environment != "production" else None,
    redoc_url=None,
    lifespan=lifespan,
)
app.include_router(auth.router)
app.include_router(billing.router)
app.include_router(understanding.router)


@app.get("/health", tags=["operations"])
async def health() -> dict[str, str]:
    return {"status": "ok"}
