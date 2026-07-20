import { cookies } from "next/headers";

const ACCESS_COOKIE = "voice_access";
const REFRESH_COOKIE = "voice_refresh";
const API_BASE = (
  process.env.VOICE_API_BASE_URL ??
  process.env.NEXT_PUBLIC_VOICE_API_BASE_URL ??
  "http://127.0.0.1:8000"
).replace(/\/$/, "");

export type VoiceUser = {
  id: string;
  email: string;
  display_name: string;
  picture_url: string | null;
};

export type TokenPair = {
  access_token: string;
  refresh_token: string;
  expires_at: string;
  user: VoiceUser;
};

export type BillingPlan = {
  id: string;
  name: string;
  description: string;
  price_cents: number;
  currency: string;
  cadence: "monthly" | "yearly";
  recommended: boolean;
  features: string[];
  available: boolean;
};

export type BillingSnapshot = {
  plans: BillingPlan[];
  subscription: {
    status: string;
    plan_name: string;
    plan_id: string | null;
    customer_email: string | null;
    renews_at: string | null;
    cancel_at_period_end: boolean;
  };
  invoices: Array<{
    id: string;
    number: string;
    amount_cents: number;
    currency: string;
    status: string;
    issued_at: string;
    download_url: string | null;
  }>;
};

export async function backendFetch(path: string, init?: RequestInit) {
  return fetch(`${API_BASE}${path}`, {
    ...init,
    cache: "no-store",
    headers: {
      Accept: "application/json",
      ...(init?.body ? { "Content-Type": "application/json" } : {}),
      ...init?.headers,
    },
  });
}

export async function setVoiceSession(pair: TokenPair) {
  const jar = await cookies();
  const secure = process.env.NODE_ENV === "production";
  const shared = { httpOnly: true, secure, sameSite: "lax" as const, path: "/" };
  jar.set(ACCESS_COOKIE, pair.access_token, {
    ...shared,
    expires: new Date(pair.expires_at),
  });
  jar.set(REFRESH_COOKIE, pair.refresh_token, {
    ...shared,
    maxAge: 60 * 60 * 24 * 30,
  });
}

export async function clearVoiceSession() {
  const jar = await cookies();
  jar.delete(ACCESS_COOKIE);
  jar.delete(REFRESH_COOKIE);
}

export async function authenticatedFetch(path: string, init?: RequestInit) {
  const jar = await cookies();
  const access = jar.get(ACCESS_COOKIE)?.value;
  if (!access) return null;

  let response = await backendFetch(path, {
    ...init,
    headers: { ...init?.headers, Authorization: `Bearer ${access}` },
  });
  if (response.status !== 401) return response;

  const refresh = jar.get(REFRESH_COOKIE)?.value;
  if (!refresh) {
    await clearVoiceSession();
    return response;
  }
  const refreshed = await backendFetch("/v1/auth/refresh", {
    method: "POST",
    body: JSON.stringify({ refresh_token: refresh }),
  });
  if (!refreshed.ok) {
    await clearVoiceSession();
    return response;
  }
  const pair = (await refreshed.json()) as TokenPair;
  await setVoiceSession(pair);
  response = await backendFetch(path, {
    ...init,
    headers: { ...init?.headers, Authorization: `Bearer ${pair.access_token}` },
  });
  return response;
}

export async function errorMessage(response: Response, fallback: string) {
  try {
    const payload = (await response.json()) as { detail?: string };
    return payload.detail || fallback;
  } catch {
    return fallback;
  }
}
