from functools import lru_cache

from pydantic import Field, model_validator
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=".env",
        env_prefix="VOICE_",
        case_sensitive=False,
        extra="ignore",
    )

    environment: str = "development"
    public_base_url: str = "http://127.0.0.1:8000"
    database_url: str = "sqlite+aiosqlite:///./voice.db"
    jwt_secret: str = "development-only-change-me-32-characters"  # noqa: S105
    access_token_minutes: int = 15
    refresh_token_days: int = 30

    google_client_id: str = ""
    google_client_secret: str = ""
    allowed_app_return_uris: str = "voice://auth/callback"

    creem_api_base_url: str = "https://test-api.creem.io"
    creem_api_key: str = ""
    creem_webhook_secret: str = ""
    creem_monthly_product_id: str = ""
    creem_yearly_product_id: str = ""
    billing_success_url: str = "http://127.0.0.1:8000/v1/billing/success"

    model_provider: str = "gemini"
    gemini_api_base_url: str = "https://generativelanguage.googleapis.com/v1beta"
    gemini_api_key: str = ""
    gemini_model: str = "gemini-3.1-flash-lite"
    model_base_url: str = ""
    model_api_key: str = ""
    model_name: str = ""

    auth_flow_minutes: int = 10
    handoff_code_seconds: int = 90
    service_name: str = Field(default="Voice control plane", frozen=True)

    @property
    def allowed_return_uris(self) -> frozenset[str]:
        return frozenset(
            value.strip() for value in self.allowed_app_return_uris.split(",") if value
        )

    @property
    def google_callback_url(self) -> str:
        return f"{self.public_base_url.rstrip('/')}/v1/auth/google/callback"

    @property
    def billing_products(self) -> dict[str, str]:
        return {
            "voice_pro_monthly": self.creem_monthly_product_id,
            "voice_pro_yearly": self.creem_yearly_product_id,
        }

    @model_validator(mode="after")
    def validate_production_secrets(self) -> "Settings":
        if self.model_provider not in {"gemini", "openai_compatible"}:
            raise ValueError(
                "VOICE_MODEL_PROVIDER must be gemini or openai_compatible"
            )
        if self.environment == "production":
            if len(self.jwt_secret) < 32 or "change-me" in self.jwt_secret:
                raise ValueError("VOICE_JWT_SECRET must be a strong production secret")
            if not self.public_base_url.startswith("https://"):
                raise ValueError("VOICE_PUBLIC_BASE_URL must use HTTPS in production")
        return self


@lru_cache
def get_settings() -> Settings:
    return Settings()
