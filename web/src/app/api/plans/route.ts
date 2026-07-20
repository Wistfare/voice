import { NextResponse } from "next/server";
import { backendFetch, errorMessage } from "@/lib/voice-api";

export async function GET() {
  const response = await backendFetch("/v1/billing/plans");
  if (!response.ok) {
    return NextResponse.json(
      { error: await errorMessage(response, "Plans could not be loaded.") },
      { status: response.status },
    );
  }
  return NextResponse.json(await response.json());
}
