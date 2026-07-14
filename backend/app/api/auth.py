import httpx
from fastapi import APIRouter, HTTPException, Request, Response, status
from fastapi.responses import RedirectResponse

from app.api.dependencies import AppSettings, DatabaseSession
from app.schemas import (
    DesktopAuthExchange,
    DesktopAuthStart,
    DesktopAuthStartResult,
    RefreshRequest,
    TokenPair,
)
from app.services.auth_service import AuthService

router = APIRouter(prefix="/v1/auth", tags=["authentication"])


def service(request: Request, settings: AppSettings) -> AuthService:
    client: httpx.AsyncClient = request.app.state.http_client
    return AuthService(settings, client)


@router.post("/desktop/start", response_model=DesktopAuthStartResult)
async def start_desktop_auth(
    payload: DesktopAuthStart,
    request: Request,
    session: DatabaseSession,
    settings: AppSettings,
) -> DesktopAuthStartResult:
    return await service(request, settings).start(payload, session)


@router.get("/google/callback", response_class=RedirectResponse)
async def google_callback(
    request: Request,
    session: DatabaseSession,
    settings: AppSettings,
    state: str | None = None,
    code: str | None = None,
    error: str | None = None,
) -> RedirectResponse:
    if error:
        raise HTTPException(
            status.HTTP_401_UNAUTHORIZED, f"Google login was not completed: {error}"
        )
    if not state or not code:
        raise HTTPException(status.HTTP_400_BAD_REQUEST, "Missing Google callback state or code.")
    destination = await service(request, settings).complete_google(
        state_value=state,
        authorization_code=code,
        session=session,
    )
    return RedirectResponse(destination, status_code=status.HTTP_302_FOUND)


@router.post("/desktop/exchange", response_model=TokenPair)
async def exchange_desktop_code(
    payload: DesktopAuthExchange,
    request: Request,
    session: DatabaseSession,
    settings: AppSettings,
) -> TokenPair:
    return await service(request, settings).exchange(
        raw_code=payload.code,
        verifier=payload.code_verifier,
        session=session,
    )


@router.post("/refresh", response_model=TokenPair)
async def refresh_session(
    payload: RefreshRequest,
    request: Request,
    session: DatabaseSession,
    settings: AppSettings,
) -> TokenPair:
    return await service(request, settings).refresh(payload.refresh_token, session)


@router.post("/logout", status_code=status.HTTP_204_NO_CONTENT)
async def logout(
    payload: RefreshRequest,
    request: Request,
    session: DatabaseSession,
    settings: AppSettings,
) -> Response:
    await service(request, settings).logout(payload.refresh_token, session)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
