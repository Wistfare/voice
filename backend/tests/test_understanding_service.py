import json

import httpx
import pytest

from app.core.config import Settings
from app.schemas import NoteAnalyzeRequest
from app.services.understanding_service import NOTE_SCHEMA, UnderstandingService


@pytest.mark.asyncio
async def test_validates_an_openai_compatible_chat_completion() -> None:
    async def handler(request: httpx.Request) -> httpx.Response:
        payload = json.loads(request.content)
        assert request.url.path == "/v1/chat/completions"
        assert payload["response_format"]["type"] == "json_schema"
        return httpx.Response(
            200,
            json={
                "choices": [
                    {
                        "message": {
                            "content": json.dumps(
                                {
                                    "title": "Review the launch plan",
                                    "summary": "The team reviewed the launch sequence.",
                                    "paragraphs": ["The team reviewed the launch sequence."],
                                    "topics": ["launch"],
                                    "action_items": ["Confirm the release owner."],
                                }
                            )
                        }
                    }
                ]
            },
        )

    settings = Settings(
        model_provider="openai_compatible",
        model_base_url="http://localhost:11434/v1",
        model_name="qwen3:8b",
    )
    async with httpx.AsyncClient(transport=httpx.MockTransport(handler)) as client:
        result = await UnderstandingService(settings, client).analyze(
            NoteAnalyzeRequest(transcript="We reviewed the launch sequence.")
        )

    assert result.title == "Review the launch plan"


@pytest.mark.asyncio
async def test_falls_back_to_json_mode_for_older_compatible_servers() -> None:
    formats: list[str] = []

    async def handler(request: httpx.Request) -> httpx.Response:
        payload = json.loads(request.content)
        formats.append(payload["response_format"]["type"])
        if len(formats) == 1:
            return httpx.Response(400, json={"error": "json_schema is unsupported"})
        return httpx.Response(
            200,
            json={
                "choices": [
                    {
                        "message": {
                            "content": (
                                '{"title":"Short note","summary":null,"paragraphs":["Text"],'
                                '"topics":[],"action_items":[]}'
                            )
                        }
                    }
                ]
            },
        )

    settings = Settings(
        model_provider="openai_compatible",
        model_base_url="http://model.local",
        model_name="small-model",
    )
    async with httpx.AsyncClient(transport=httpx.MockTransport(handler)) as client:
        await UnderstandingService(settings, client).analyze(
            NoteAnalyzeRequest(transcript="Text", include_summary=False)
        )

    assert formats == ["json_schema", "json_object"]


@pytest.mark.asyncio
async def test_uses_gemini_interactions_with_structured_output() -> None:
    async def handler(request: httpx.Request) -> httpx.Response:
        payload = json.loads(request.content)
        assert request.url.path == "/v1beta/interactions"
        assert request.headers["x-goog-api-key"] == "test-gemini-key"
        assert payload["model"] == "gemini-3.1-flash-lite"
        assert payload["store"] is False
        assert payload["generation_config"]["thinking_level"] == "minimal"
        assert payload["response_format"]["schema"] == NOTE_SCHEMA
        return httpx.Response(
            200,
            json={
                "status": "completed",
                "steps": [
                    {
                        "type": "model_output",
                        "content": [
                            {
                                "type": "text",
                                "text": json.dumps(
                                    {
                                        "title": "Prepare the release",
                                        "summary": "A concise release plan.",
                                        "paragraphs": ["Prepare the release."],
                                        "topics": ["release"],
                                        "action_items": ["Run the final checks."],
                                    }
                                ),
                            }
                        ],
                    }
                ],
            },
        )

    settings = Settings(gemini_api_key="test-gemini-key")
    async with httpx.AsyncClient(transport=httpx.MockTransport(handler)) as client:
        result = await UnderstandingService(settings, client).analyze(
            NoteAnalyzeRequest(transcript="Prepare the release and run checks.")
        )

    assert result.title == "Prepare the release"
