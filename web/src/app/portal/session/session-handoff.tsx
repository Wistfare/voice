"use client";

import Image from "next/image";
import Link from "next/link";
import { Check, ShieldCheck, TriangleAlert } from "lucide-react";
import { useEffect, useState } from "react";

function safeDestination(value: string | null) {
  return value?.startsWith("/portal") && !value.startsWith("//") ? value : "/portal";
}

export function SessionHandoff() {
  const [status, setStatus] = useState<"working" | "error">("working");
  const [message, setMessage] = useState("Verifying the secure link from the Voice app.");

  useEffect(() => {
    const fragment = new URLSearchParams(window.location.hash.slice(1));
    const code = fragment.get("code");
    const destination = safeDestination(fragment.get("destination"));
    window.history.replaceState(null, "", window.location.pathname);
    if (!code) {
      window.setTimeout(() => {
        setStatus("error");
        setMessage("This sign-in link is incomplete. Open Billing from the Voice app again.");
      }, 0);
      return;
    }
    void fetch("/api/session/exchange", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ code }),
    }).then(async (response) => {
      if (!response.ok) {
        const payload = (await response.json().catch(() => null)) as { error?: string } | null;
        throw new Error(payload?.error || "The secure link has expired.");
      }
      setMessage("Signed in. Opening your Voice account…");
      window.location.replace(destination);
    }).catch((error: unknown) => {
      setStatus("error");
      setMessage(error instanceof Error ? error.message : "The secure link has expired.");
    });
  }, []);

  return (
    <main className="auth-page">
      <section className="auth-panel" aria-live="polite">
        <Link className="auth-brand" href="/">
          <Image src="/voice-icon.png" alt="Voice" width={52} height={52} priority />
          <span>Voice</span>
        </Link>
        <div className={`auth-result ${status === "working" ? "" : "auth-result-error"}`}>
          {status === "working" ? <span className="auth-loader" /> : <TriangleAlert size={30} />}
        </div>
        <p className="eyebrow">SECURE APP HANDOFF</p>
        <h1>{status === "working" ? "Opening your account" : "Link expired"}</h1>
        <p className="auth-copy">{message}</p>
        {status === "error" ? <Link className="button button-secondary" href="/pricing">View public pricing</Link> : null}
        <div className="auth-security">
          {status === "working" ? <ShieldCheck size={18} /> : <Check size={18} />}
          <span>The one-time code is removed from this address immediately and cannot be reused.</span>
        </div>
      </section>
    </main>
  );
}
