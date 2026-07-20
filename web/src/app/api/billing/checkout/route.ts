import { NextResponse } from "next/server";
import { authenticatedFetch, errorMessage } from "@/lib/voice-api";

export async function POST(request: Request) {
  const body = (await request.json().catch(() => null)) as { plan_id?: string } | null;
  if (!body?.plan_id) return NextResponse.json({ error: "Choose a plan." }, { status: 400 });
  const response = await authenticatedFetch("/v1/billing/checkout", {
    method: "POST",
    body: JSON.stringify({ plan_id: body.plan_id }),
  });
  if (!response) return NextResponse.json({ error: "Your session has expired. Open Billing from Voice again." }, { status: 401 });
  if (!response.ok) {
    return NextResponse.json(
      { error: await errorMessage(response, "Checkout could not be prepared.") },
      { status: response.status },
    );
  }
  return NextResponse.json(await response.json());
}
