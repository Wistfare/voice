from datetime import datetime

from pydantic import BaseModel, Field, HttpUrl, field_validator


class DesktopAuthStart(BaseModel):
    code_challenge: str = Field(min_length=43, max_length=128)
    state: str = Field(min_length=24, max_length=160)
    return_uri: str = Field(default="voice://auth/callback", max_length=512)
    platform: str = Field(default="desktop", max_length=32)

    @field_validator("code_challenge", "state")
    @classmethod
    def base64url_only(cls, value: str) -> str:
        if not all(character.isalnum() or character in "-_" for character in value):
            raise ValueError("must use unpadded base64url characters")
        return value


class DesktopAuthStartResult(BaseModel):
    authorization_url: HttpUrl
    expires_in: int


class DesktopAuthExchange(BaseModel):
    code: str = Field(min_length=32, max_length=256)
    code_verifier: str = Field(min_length=43, max_length=128)


class RefreshRequest(BaseModel):
    refresh_token: str = Field(min_length=32, max_length=256)


class UserView(BaseModel):
    id: str
    email: str
    display_name: str
    picture_url: str | None = None


class TokenPair(BaseModel):
    access_token: str
    refresh_token: str
    token_type: str = "bearer"  # noqa: S105
    expires_at: datetime
    user: UserView


class CheckoutRequest(BaseModel):
    plan_id: str


class CheckoutResult(BaseModel):
    checkout_url: HttpUrl


class PortalResult(BaseModel):
    customer_portal_url: HttpUrl


class NoteAnalyzeRequest(BaseModel):
    transcript: str = Field(min_length=1, max_length=120_000)
    language: str | None = Field(default=None, max_length=32)
    include_summary: bool = True


class NoteAnalysisResult(BaseModel):
    title: str = Field(min_length=1, max_length=160)
    summary: str | None = Field(default=None, max_length=4_000)
    paragraphs: list[str] = Field(default_factory=list, max_length=200)
    topics: list[str] = Field(default_factory=list, max_length=20)
    action_items: list[str] = Field(default_factory=list, max_length=50)
