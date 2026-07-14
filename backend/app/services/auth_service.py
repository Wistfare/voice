import uuid
from datetime import timedelta
from urllib.parse import urlencode, urlsplit, urlunsplit

import anyio
import httpx
from fastapi import HTTPException, status
from google.auth.transport.requests import Request as GoogleRequest
from google.oauth2 import id_token
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import Settings
from app.core.database import AuthFlow, HandoffCode, RefreshToken, User
from app.core.security import (
    create_access_token,
    is_future,
    now_utc,
    opaque_token,
    sha256_text,
    verify_pkce,
)
from app.schemas import DesktopAuthStart, DesktopAuthStartResult, TokenPair, UserView


class AuthService:
    def __init__(self, settings: Settings, http_client: httpx.AsyncClient) -> None:
        self._settings = settings
        self._http = http_client

    async def start(
        self, request: DesktopAuthStart, session: AsyncSession
    ) -> DesktopAuthStartResult:
        self._require_google_configuration()
        if request.return_uri not in self._settings.allowed_return_uris:
            raise HTTPException(status.HTTP_400_BAD_REQUEST, "Unapproved app return URI.")

        google_state = opaque_token()
        flow = AuthFlow(
            id=str(uuid.uuid4()),
            google_state_hash=sha256_text(google_state),
            app_state=request.state,
            code_challenge=request.code_challenge,
            return_uri=request.return_uri,
            nonce=opaque_token(),
            expires_at=now_utc() + timedelta(minutes=self._settings.auth_flow_minutes),
        )
        session.add(flow)
        await session.commit()

        query = urlencode(
            {
                "client_id": self._settings.google_client_id,
                "redirect_uri": self._settings.google_callback_url,
                "response_type": "code",
                "scope": "openid email profile",
                "state": google_state,
                "nonce": flow.nonce,
                "prompt": "select_account",
            }
        )
        return DesktopAuthStartResult(
            authorization_url=f"https://accounts.google.com/o/oauth2/v2/auth?{query}",
            expires_in=self._settings.auth_flow_minutes * 60,
        )

    async def complete_google(
        self,
        *,
        state_value: str,
        authorization_code: str,
        session: AsyncSession,
    ) -> str:
        flow = await session.scalar(
            select(AuthFlow).where(AuthFlow.google_state_hash == sha256_text(state_value))
        )
        if flow is None or flow.consumed or not is_future(flow.expires_at):
            raise HTTPException(
                status.HTTP_400_BAD_REQUEST, "Login attempt expired or was already used."
            )

        response = await self._http.post(
            "https://oauth2.googleapis.com/token",
            data={
                "code": authorization_code,
                "client_id": self._settings.google_client_id,
                "client_secret": self._settings.google_client_secret,
                "redirect_uri": self._settings.google_callback_url,
                "grant_type": "authorization_code",
            },
        )
        if response.is_error:
            raise HTTPException(
                status.HTTP_401_UNAUTHORIZED, "Google did not accept the login code."
            )
        raw_id_token = response.json().get("id_token")
        if not isinstance(raw_id_token, str):
            raise HTTPException(status.HTTP_401_UNAUTHORIZED, "Google did not return an ID token.")

        claims = await anyio.to_thread.run_sync(
            id_token.verify_oauth2_token,
            raw_id_token,
            GoogleRequest(),
            self._settings.google_client_id,
        )
        if claims.get("nonce") != flow.nonce or not claims.get("email_verified"):
            raise HTTPException(status.HTTP_401_UNAUTHORIZED, "Google identity validation failed.")

        user = await session.scalar(select(User).where(User.google_subject == claims["sub"]))
        if user is None:
            user = User(
                id=str(uuid.uuid4()),
                google_subject=claims["sub"],
                email=claims["email"],
                display_name=claims.get("name", ""),
                picture_url=claims.get("picture"),
            )
            session.add(user)
        else:
            user.email = claims["email"]
            user.display_name = claims.get("name", user.display_name)
            user.picture_url = claims.get("picture", user.picture_url)

        raw_handoff = opaque_token()
        session.add(
            HandoffCode(
                code_hash=sha256_text(raw_handoff),
                user_id=user.id,
                code_challenge=flow.code_challenge,
                expires_at=now_utc() + timedelta(seconds=self._settings.handoff_code_seconds),
            )
        )
        flow.consumed = True
        await session.commit()
        return self._return_url(flow.return_uri, code=raw_handoff, state=flow.app_state)

    async def exchange(
        self,
        *,
        raw_code: str,
        verifier: str,
        session: AsyncSession,
    ) -> TokenPair:
        handoff = await session.get(HandoffCode, sha256_text(raw_code))
        if (
            handoff is None
            or handoff.consumed
            or not is_future(handoff.expires_at)
            or not verify_pkce(verifier, handoff.code_challenge)
        ):
            raise HTTPException(
                status.HTTP_401_UNAUTHORIZED, "Invalid or expired app handoff code."
            )
        handoff.consumed = True
        user = await session.get(User, handoff.user_id)
        if user is None:
            raise HTTPException(status.HTTP_401_UNAUTHORIZED, "Voice account no longer exists.")
        pair = self._new_token_pair(user)
        session.add(
            RefreshToken(
                token_hash=sha256_text(pair.refresh_token),
                user_id=user.id,
                expires_at=now_utc() + timedelta(days=self._settings.refresh_token_days),
            )
        )
        await session.commit()
        return pair

    async def refresh(self, raw_token: str, session: AsyncSession) -> TokenPair:
        stored = await session.get(RefreshToken, sha256_text(raw_token))
        if stored is None or stored.revoked or not is_future(stored.expires_at):
            raise HTTPException(
                status.HTTP_401_UNAUTHORIZED, "Refresh token is invalid or expired."
            )
        stored.revoked = True
        user = await session.get(User, stored.user_id)
        if user is None:
            raise HTTPException(status.HTTP_401_UNAUTHORIZED, "Voice account no longer exists.")
        pair = self._new_token_pair(user)
        session.add(
            RefreshToken(
                token_hash=sha256_text(pair.refresh_token),
                user_id=user.id,
                expires_at=now_utc() + timedelta(days=self._settings.refresh_token_days),
            )
        )
        await session.commit()
        return pair

    async def logout(self, raw_token: str, session: AsyncSession) -> None:
        stored = await session.get(RefreshToken, sha256_text(raw_token))
        if stored is not None:
            stored.revoked = True
            await session.commit()

    def _new_token_pair(self, user: User) -> TokenPair:
        access_token, expires_at = create_access_token(user.id, self._settings)
        return TokenPair(
            access_token=access_token,
            refresh_token=opaque_token(48),
            expires_at=expires_at,
            user=UserView(
                id=user.id,
                email=user.email,
                display_name=user.display_name,
                picture_url=user.picture_url,
            ),
        )

    def _require_google_configuration(self) -> None:
        if not self._settings.google_client_id or not self._settings.google_client_secret:
            raise HTTPException(
                status.HTTP_503_SERVICE_UNAVAILABLE,
                "Google login has not been configured on this server.",
            )

    @staticmethod
    def _return_url(base: str, **parameters: str) -> str:
        parts = urlsplit(base)
        return urlunsplit((parts.scheme, parts.netloc, parts.path, urlencode(parameters), ""))
