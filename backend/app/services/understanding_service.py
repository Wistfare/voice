import json
from typing import Any
from urllib.parse import urlparse

import httpx
from fastapi import HTTPException, status
from pydantic import ValidationError

from app.core.config import Settings
from app.schemas import NoteAnalysisResult, NoteAnalyzeRequest

NOTE_SCHEMA: dict[str, Any] = {
    "type": "object",
    "additionalProperties": False,
    "properties": {
        "title": {"type": "string"},
        "summary": {"type": ["string", "null"]},
        "paragraphs": {"type": "array", "items": {"type": "string"}},
        "topics": {"type": "array", "items": {"type": "string"}},
        "action_items": {"type": "array", "items": {"type": "string"}},
    },
    "required": ["title", "summary", "paragraphs", "topics", "action_items"],
}


class UnderstandingService:
    def __init__(self, settings: Settings, client: httpx.AsyncClient) -> None:
        self._settings = settings
        self._http = client

    @property
    def configured(self) -> bool:
        if self._settings.model_provider == "gemini":
            parsed = urlparse(self._settings.gemini_api_base_url)
            return bool(
                parsed.scheme == "https"
                and parsed.netloc
                and self._settings.gemini_api_key
                and self._settings.gemini_model
            )
        parsed = urlparse(self._settings.model_base_url)
        return bool(
            parsed.scheme in {"http", "https"} and parsed.netloc and self._settings.model_name
        )

    async def analyze(self, request: NoteAnalyzeRequest) -> NoteAnalysisResult:
        if not self.configured:
            raise HTTPException(
                status.HTTP_503_SERVICE_UNAVAILABLE,
                "The hosted understanding model has not been configured.",
            )
        if self._settings.model_provider == "gemini":
            return await self._analyze_with_gemini(request)
        return await self._analyze_with_openai_compatible(request)

    async def _analyze_with_gemini(
        self, request: NoteAnalyzeRequest
    ) -> NoteAnalysisResult:
        response = await self._http.post(
            f"{self._settings.gemini_api_base_url.rstrip('/')}/interactions",
            headers={
                "Content-Type": "application/json",
                "x-goog-api-key": self._settings.gemini_api_key,
            },
            json=self._gemini_request_body(request),
        )
        if response.is_error:
            raise HTTPException(
                status.HTTP_502_BAD_GATEWAY, "Gemini rejected the understanding request."
            )
        try:
            payload = response.json()
            content = self._gemini_output_text(payload)
            decoded = json.loads(content)
            return NoteAnalysisResult.model_validate(decoded)
        except (KeyError, TypeError, json.JSONDecodeError, ValidationError) as exc:
            raise HTTPException(
                status.HTTP_502_BAD_GATEWAY,
                "Gemini returned an invalid note analysis.",
            ) from exc

    async def _analyze_with_openai_compatible(
        self, request: NoteAnalyzeRequest
    ) -> NoteAnalysisResult:
        body = self._openai_request_body(request, strict=True)
        response = await self._post_openai(body)
        if response.status_code in {400, 404, 422}:
            # Older OpenAI-compatible servers commonly support JSON mode but
            # not json_schema. The result is still validated below.
            body["response_format"] = {"type": "json_object"}
            response = await self._post_openai(body)
        if response.is_error:
            raise HTTPException(
                status.HTTP_502_BAD_GATEWAY, "The model server rejected the request."
            )
        try:
            payload = response.json()
            content = payload["choices"][0]["message"]["content"]
            if not isinstance(content, str):
                raise TypeError
            decoded = json.loads(self._strip_code_fence(content))
            return NoteAnalysisResult.model_validate(decoded)
        except (KeyError, IndexError, TypeError, json.JSONDecodeError, ValidationError) as exc:
            raise HTTPException(
                status.HTTP_502_BAD_GATEWAY,
                "The model returned an invalid note analysis.",
            ) from exc

    async def _post_openai(self, body: dict[str, Any]) -> httpx.Response:
        headers = {"Content-Type": "application/json"}
        if self._settings.model_api_key:
            headers["Authorization"] = f"Bearer {self._settings.model_api_key}"
        return await self._http.post(self._chat_completions_url(), headers=headers, json=body)

    def _prompt(self, request: NoteAnalyzeRequest) -> tuple[str, str]:
        summary_instruction = (
            "Include a concise summary." if request.include_summary else "Set summary to null."
        )
        system = (
            "Turn a voice transcript into a faithful note. Do not invent facts. "
            "Generate a specific title, readable paragraphs, topics, "
            "and explicit action items. "
            f"{summary_instruction} Return only the requested JSON object."
        )
        user = f"Language hint: {request.language or 'automatic'}\n\n{request.transcript}"
        return system, user

    def _gemini_request_body(self, request: NoteAnalyzeRequest) -> dict[str, Any]:
        system, user = self._prompt(request)
        return {
            "model": self._settings.gemini_model,
            "system_instruction": system,
            "input": user,
            "store": False,
            "generation_config": {
                "temperature": 0.1,
                "thinking_level": "minimal",
                "max_output_tokens": 4096,
            },
            "response_format": {
                "type": "text",
                "mime_type": "application/json",
                "schema": NOTE_SCHEMA,
            },
        }

    def _openai_request_body(
        self, request: NoteAnalyzeRequest, *, strict: bool
    ) -> dict[str, Any]:
        system, user = self._prompt(request)
        return {
            "model": self._settings.model_name,
            "temperature": 0.1,
            "messages": [
                {
                    "role": "system",
                    "content": system,
                },
                {
                    "role": "user",
                    "content": user,
                },
            ],
            "response_format": {
                "type": "json_schema",
                "json_schema": {
                    "name": "voice_note_analysis",
                    "strict": strict,
                    "schema": NOTE_SCHEMA,
                },
            },
        }

    def _chat_completions_url(self) -> str:
        base = self._settings.model_base_url.rstrip("/")
        return f"{base}/chat/completions" if base.endswith("/v1") else f"{base}/v1/chat/completions"

    @staticmethod
    def _gemini_output_text(payload: dict[str, Any]) -> str:
        for step in reversed(payload.get("steps", [])):
            if step.get("type") != "model_output":
                continue
            texts = [
                part["text"]
                for part in step.get("content", [])
                if part.get("type") == "text" and isinstance(part.get("text"), str)
            ]
            if texts:
                return "".join(texts)
        raise KeyError("model output text")

    @staticmethod
    def _strip_code_fence(content: str) -> str:
        clean = content.strip()
        if clean.startswith("```"):
            clean = clean.split("\n", 1)[-1]
            clean = clean.rsplit("```", 1)[0]
        return clean.strip()
