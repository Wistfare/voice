import { NextResponse } from "next/server";
import { backendFetch, errorMessage, setVoiceSession, TokenPair } from "@/lib/voice-api";

export async function POST(request: Request) {
  const body = (await request.json().catch(() => null)) as { code?: string } | null;
  if (!body?.code) return NextResponse.json({ error: "Missing handoff code." }, { status: 400 });
  const response = await backendFetch("/v1/auth/web/exchange", {
    method: "POST",
    body: JSON.stringify({ code: body.code }),
  });
  if (!response.ok) {
    return NextResponse.json(
      { error: await errorMessage(response, "This secure link has expired.") },
      { status: response.status },
    );
  }
  const pair = (await response.json()) as TokenPair;
  await setVoiceSession(pair);
  return NextResponse.json({ user: pair.user });
}
