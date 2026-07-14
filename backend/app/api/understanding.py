import httpx
from fastapi import APIRouter, HTTPException, Request, status

from app.api.dependencies import AppSettings, CurrentUser, DatabaseSession
from app.core.database import Subscription
from app.schemas import NoteAnalysisResult, NoteAnalyzeRequest
from app.services.billing_service import BillingService
from app.services.understanding_service import UnderstandingService

router = APIRouter(prefix="/v1/understanding", tags=["understanding"])


def service(request: Request, settings: AppSettings) -> UnderstandingService:
    client: httpx.AsyncClient = request.app.state.http_client
    return UnderstandingService(settings, client)


@router.get("/status")
async def understanding_status(
    request: Request,
    user: CurrentUser,
    session: DatabaseSession,
    settings: AppSettings,
) -> dict[str, bool | str]:
    subscription = await session.get(Subscription, user.id)
    return {
        "configured": service(request, settings).configured,
        "entitled": BillingService.has_cloud_access(subscription),
        "protocol": "openai-chat-completions",
    }


@router.post("/notes", response_model=NoteAnalysisResult)
async def analyze_note(
    payload: NoteAnalyzeRequest,
    request: Request,
    user: CurrentUser,
    session: DatabaseSession,
    settings: AppSettings,
) -> NoteAnalysisResult:
    subscription = await session.get(Subscription, user.id)
    if not BillingService.has_cloud_access(subscription):
        raise HTTPException(status.HTTP_403_FORBIDDEN, "Voice Cloud Pro is required.")
    return await service(request, settings).analyze(payload)
