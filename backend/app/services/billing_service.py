import uuid
from datetime import datetime
from typing import Any

import httpx
from fastapi import HTTPException, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import Settings
from app.core.database import Invoice, Subscription, User, WebhookReceipt

PLAN_CATALOG = [
    {
        "id": "voice_pro_monthly",
        "name": "Voice Cloud Pro",
        "description": (
            "15 hours of enhanced cloud transcription and note understanding each month."
        ),
        "price_cents": 2900,
        "currency": "USD",
        "cadence": "monthly",
        "recommended": False,
        "features": [
            "Enhanced cloud transcription",
            "15 cloud transcription hours each month",
            "LLM titles, summaries, and regeneration",
            "Priority re-transcription",
            "Local mode remains available",
        ],
    },
    {
        "id": "voice_pro_yearly",
        "name": "Voice Cloud Pro",
        "description": "15 cloud hours each month, billed annually with two months saved.",
        "price_cents": 29000,
        "currency": "USD",
        "cadence": "yearly",
        "recommended": True,
        "features": [
            "Enhanced cloud transcription",
            "180 cloud transcription hours each year",
            "LLM titles, summaries, and regeneration",
            "Priority re-transcription",
            "Two months saved each year",
        ],
    },
]


class BillingService:
    def __init__(self, settings: Settings, client: httpx.AsyncClient) -> None:
        self._settings = settings
        self._http = client

    async def snapshot(self, user: User, session: AsyncSession) -> dict[str, Any]:
        subscription = await session.get(Subscription, user.id)
        invoices = (
            await session.scalars(
                select(Invoice)
                .where(Invoice.user_id == user.id)
                .order_by(Invoice.issued_at.desc())
                .limit(50)
            )
        ).all()
        return {
            "plans": PLAN_CATALOG,
            "subscription": self._subscription_json(subscription, user),
            "invoices": [
                {
                    "id": invoice.id,
                    "number": invoice.number,
                    "amount_cents": invoice.amount_cents,
                    "currency": invoice.currency,
                    "status": invoice.status,
                    "issued_at": invoice.issued_at.isoformat(),
                    "download_url": invoice.download_url,
                }
                for invoice in invoices
            ],
            "cloud_minutes_used": 0,
            "cloud_minutes_included": 900 if self.has_cloud_access(subscription) else 0,
        }

    async def checkout(self, plan_id: str, user: User) -> str:
        product_id = self._settings.billing_products.get(plan_id)
        if not product_id:
            raise HTTPException(
                status.HTTP_503_SERVICE_UNAVAILABLE,
                "This Voice plan has not been connected to a Creem product.",
            )
        payload = {
            "product_id": product_id,
            "request_id": str(uuid.uuid4()),
            "success_url": self._settings.billing_success_url,
            "customer": {"email": user.email},
            "metadata": {"internal_user_id": user.id, "plan_id": plan_id},
        }
        response = await self._creem_post("/v1/checkouts", payload)
        checkout_url = response.get("checkout_url")
        if not isinstance(checkout_url, str):
            raise HTTPException(status.HTTP_502_BAD_GATEWAY, "Creem returned no checkout URL.")
        return checkout_url

    async def portal(self, user: User, session: AsyncSession) -> str:
        subscription = await session.get(Subscription, user.id)
        if subscription is None or not subscription.creem_customer_id:
            raise HTTPException(
                status.HTTP_409_CONFLICT, "No Creem customer exists for this account."
            )
        result = await self._creem_post(
            "/v1/customers/billing",
            {"customer_id": subscription.creem_customer_id},
        )
        portal_url = result.get("customer_portal_link")
        if not isinstance(portal_url, str):
            raise HTTPException(status.HTTP_502_BAD_GATEWAY, "Creem returned no portal URL.")
        return portal_url

    async def process_webhook(self, payload: dict[str, Any], session: AsyncSession) -> bool:
        event_id = payload.get("id")
        event_type = payload.get("eventType") or payload.get("event_type")
        if not isinstance(event_id, str) or not isinstance(event_type, str):
            raise HTTPException(status.HTTP_400_BAD_REQUEST, "Malformed Creem webhook.")
        if await session.get(WebhookReceipt, event_id) is not None:
            return False

        data = payload.get("object")
        if not isinstance(data, dict):
            raise HTTPException(status.HTTP_400_BAD_REQUEST, "Malformed Creem webhook object.")
        metadata = self._metadata(data)
        user_id = metadata.get("internal_user_id")
        user = await session.get(User, user_id) if isinstance(user_id, str) else None
        existing = None
        if user is None:
            subscription_id = self._string(
                data.get("subscription")
                if not event_type.startswith("subscription.")
                else data.get("id")
            )
            customer_value = data.get("customer")
            customer_id = self._string(
                customer_value.get("id") if isinstance(customer_value, dict) else customer_value
            )
            if subscription_id:
                existing = await session.scalar(
                    select(Subscription).where(
                        Subscription.creem_subscription_id == subscription_id
                    )
                )
            if existing is None and customer_id:
                existing = await session.scalar(
                    select(Subscription).where(Subscription.creem_customer_id == customer_id)
                )
            if existing is not None:
                user = await session.get(User, existing.user_id)
        if user is None:
            # Never grant an entitlement from email alone. Checkout metadata is
            # the authenticated binding between a Creem purchase and Voice.
            session.add(WebhookReceipt(id=event_id, event_type=event_type))
            await session.commit()
            return True

        subscription = existing or await session.get(Subscription, user.id)
        if subscription is None:
            subscription = Subscription(user_id=user.id)
            session.add(subscription)

        product = data.get("product") if isinstance(data.get("product"), dict) else {}
        customer = data.get("customer") if isinstance(data.get("customer"), dict) else {}
        subscription.creem_subscription_id = self._string(data.get("id"))
        subscription.creem_customer_id = self._string(customer.get("id") or data.get("customer"))
        subscription.plan_id = metadata.get("plan_id") or self._plan_for_product(product.get("id"))
        subscription.renews_at = self._date(data.get("current_period_end_date"))

        if event_type == "subscription.paid":
            subscription.status = "active"
            subscription.cancel_at_period_end = False
            self._add_invoice(data, product, user.id, session)
        elif event_type in {"subscription.past_due"}:
            subscription.status = "pastDue"
        elif event_type in {
            "subscription.canceled",
            "subscription.expired",
            "subscription.paused",
            "refund.created",
            "dispute.created",
        }:
            subscription.status = "canceled"
            subscription.cancel_at_period_end = False
        elif event_type == "subscription.scheduled_cancel":
            subscription.cancel_at_period_end = True
        elif event_type == "subscription.trialing":
            subscription.status = "trialing"
        # subscription.active/update only synchronize identifiers. Creem
        # recommends subscription.paid as the access-granting event.

        session.add(WebhookReceipt(id=event_id, event_type=event_type))
        await session.commit()
        return True

    @staticmethod
    def has_cloud_access(subscription: Subscription | None) -> bool:
        return subscription is not None and subscription.status in {"active", "trialing", "pastDue"}

    async def _creem_post(self, path: str, payload: dict[str, Any]) -> dict[str, Any]:
        if not self._settings.creem_api_key:
            raise HTTPException(status.HTTP_503_SERVICE_UNAVAILABLE, "Creem is not configured.")
        response = await self._http.post(
            f"{self._settings.creem_api_base_url.rstrip('/')}{path}",
            headers={"x-api-key": self._settings.creem_api_key},
            json=payload,
        )
        if response.is_error:
            raise HTTPException(
                status.HTTP_502_BAD_GATEWAY, "Creem could not complete the request."
            )
        value = response.json()
        if not isinstance(value, dict):
            raise HTTPException(status.HTTP_502_BAD_GATEWAY, "Creem returned invalid data.")
        return value

    @staticmethod
    def _subscription_json(subscription: Subscription | None, user: User) -> dict[str, Any]:
        if subscription is None:
            return {"status": "free", "plan_name": "Voice Local", "customer_email": user.email}
        return {
            "status": subscription.status,
            "plan_name": "Voice Cloud Pro" if subscription.plan_id else "Voice Local",
            "plan_id": subscription.plan_id,
            "customer_email": user.email,
            "renews_at": subscription.renews_at.isoformat() if subscription.renews_at else None,
            "cancel_at_period_end": subscription.cancel_at_period_end,
        }

    @staticmethod
    def _metadata(data: dict[str, Any]) -> dict[str, Any]:
        direct = data.get("metadata")
        if isinstance(direct, dict):
            return direct
        nested = data.get("subscription")
        if isinstance(nested, dict) and isinstance(nested.get("metadata"), dict):
            return nested["metadata"]
        return {}

    def _plan_for_product(self, product_id: object) -> str | None:
        for plan_id, configured_product in self._settings.billing_products.items():
            if product_id == configured_product:
                return plan_id
        return None

    @staticmethod
    def _add_invoice(
        data: dict[str, Any], product: dict[str, Any], user_id: str, session: AsyncSession
    ) -> None:
        transaction_id = data.get("last_transaction_id")
        if not isinstance(transaction_id, str):
            return
        session.add(
            Invoice(
                id=transaction_id,
                user_id=user_id,
                number=transaction_id,
                amount_cents=int(product.get("price") or 0),
                currency=str(product.get("currency") or "USD"),
                status="paid",
                issued_at=BillingService._date(data.get("last_transaction_date"))
                or datetime.now().astimezone(),
            )
        )

    @staticmethod
    def _string(value: object) -> str | None:
        return value if isinstance(value, str) else None

    @staticmethod
    def _date(value: object) -> datetime | None:
        if not isinstance(value, str):
            return None
        return datetime.fromisoformat(value.replace("Z", "+00:00"))
