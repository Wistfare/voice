import { NextResponse } from "next/server";
import { authenticatedFetch, errorMessage } from "@/lib/voice-api";

export async function POST() {
  const response = await authenticatedFetch("/v1/billing/portal", { method: "POST" });
  if (!response) return NextResponse.json({ error: "Your session has expired. Open Billing from Voice again." }, { status: 401 });
  if (!response.ok) {
    return NextResponse.json(
      { error: await errorMessage(response, "Subscription management could not be opened.") },
      { status: response.status },
    );
  }
  return NextResponse.json(await response.json());
}
