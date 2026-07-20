import { cookies } from "next/headers";
import { NextResponse } from "next/server";
import { backendFetch, clearVoiceSession } from "@/lib/voice-api";

export async function POST() {
  const jar = await cookies();
  const refresh = jar.get("voice_refresh")?.value;
  if (refresh) {
    await backendFetch("/v1/auth/logout", {
      method: "POST",
      body: JSON.stringify({ refresh_token: refresh }),
    }).catch(() => null);
  }
  await clearVoiceSession();
  return NextResponse.json({ signedOut: true });
}
