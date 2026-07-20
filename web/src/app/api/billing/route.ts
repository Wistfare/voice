import { NextResponse } from "next/server";
import { authenticatedFetch, errorMessage } from "@/lib/voice-api";

export async function GET() {
  const response = await authenticatedFetch("/v1/billing");
  if (!response) return NextResponse.json({ error: "Open this page from Voice to sign in." }, { status: 401 });
  if (!response.ok) {
    return NextResponse.json(
      { error: await errorMessage(response, "Billing could not be loaded.") },
      { status: response.status },
    );
  }
  return NextResponse.json(await response.json());
}
