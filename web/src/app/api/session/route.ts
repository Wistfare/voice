import { NextResponse } from "next/server";
import { authenticatedFetch, clearVoiceSession } from "@/lib/voice-api";

export async function GET() {
  const response = await authenticatedFetch("/v1/auth/me");
  if (!response?.ok) {
    await clearVoiceSession();
    return NextResponse.json({ signedIn: false }, { status: 401 });
  }
  return NextResponse.json({ signedIn: true, user: await response.json() });
}
