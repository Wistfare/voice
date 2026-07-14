import json

import httpx
from fastapi import APIRouter, Header, HTTPException, Request, status
from fastapi.responses import HTMLResponse

from app.api.dependencies import AppSettings, CurrentUser, DatabaseSession
from app.core.security import verify_creem_signature
from app.schemas import CheckoutRequest, CheckoutResult, PortalResult
from app.services.billing_service import BillingService

router = APIRouter(prefix="/v1/billing", tags=["billing"])


def service(request: Request, settings: AppSettings) -> BillingService:
    client: httpx.AsyncClient = request.app.state.http_client
    return BillingService(settings, client)


@router.get("")
async def billing_snapshot(
    request: Request,
    user: CurrentUser,
    session: DatabaseSession,
    settings: AppSettings,
) -> dict:
    return await service(request, settings).snapshot(user, session)


@router.post("/checkout", response_model=CheckoutResult)
async def create_checkout(
    payload: CheckoutRequest,
    request: Request,
    user: CurrentUser,
    settings: AppSettings,
) -> CheckoutResult:
    url = await service(request, settings).checkout(payload.plan_id, user)
    return CheckoutResult(checkout_url=url)


@router.post("/portal", response_model=PortalResult)
async def create_portal(
    request: Request,
    user: CurrentUser,
    session: DatabaseSession,
    settings: AppSettings,
) -> PortalResult:
    url = await service(request, settings).portal(user, session)
    return PortalResult(customer_portal_url=url)


@router.post("/webhook", status_code=status.HTTP_200_OK)
async def creem_webhook(
    request: Request,
    session: DatabaseSession,
    settings: AppSettings,
    creem_signature: str = Header(default=""),
) -> dict[str, bool]:
    raw_body = await request.body()
    if not verify_creem_signature(raw_body, creem_signature, settings.creem_webhook_secret):
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, "Invalid Creem webhook signature.")
    try:
        payload = json.loads(raw_body)
    except json.JSONDecodeError as exc:
        raise HTTPException(status.HTTP_400_BAD_REQUEST, "Invalid webhook JSON.") from exc
    if not isinstance(payload, dict):
        raise HTTPException(status.HTTP_400_BAD_REQUEST, "Invalid webhook payload.")
    processed = await service(request, settings).process_webhook(payload, session)
    return {"processed": processed}


@router.get("/success", response_class=HTMLResponse, include_in_schema=False)
async def checkout_success() -> HTMLResponse:
    return HTMLResponse(
        """<!doctype html><html><head><meta name="viewport" content="width=device-width">
        <title>Voice checkout complete</title><style>
        body{font-family:system-ui;background:#f7f3eb;color:#201e1a;display:grid;place-items:center;
        min-height:100vh;margin:0}.card{background:white;border:1px solid #e6e0d7;
        border-radius:20px;
        padding:42px;max-width:480px;text-align:center;box-shadow:0 18px 60px #4f3d2420}
        h1{font-family:Georgia,serif}a{display:inline-block;background:#ee4b3e;color:white;
        text-decoration:none;border-radius:10px;padding:12px 20px;font-weight:650}</style></head>
        <body><main class="card"><h1>Checkout complete</h1><p>Your payment is being verified.
        Return to Voice and it will refresh your Cloud Pro access.</p>
        <a href="voice://billing/complete">Return to Voice</a></main></body></html>"""
    )
