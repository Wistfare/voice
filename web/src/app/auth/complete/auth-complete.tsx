"use client";

import Image from "next/image";
import Link from "next/link";
import { Check, ExternalLink, TriangleAlert } from "lucide-react";
import { useCallback, useEffect, useState } from "react";

type Handoff = { deepLink: string };

function readHandoff(): Handoff | null {
  const fragment = new URLSearchParams(window.location.hash.slice(1));
  const code = fragment.get("code");
  const state = fragment.get("state");
  const returnUri = fragment.get("return_uri");
  if (!code || !state || !returnUri) return null;

  try {
    const destination = new URL(returnUri);
    if (
      destination.protocol !== "voice:" ||
      destination.hostname !== "auth" ||
      destination.pathname !== "/callback"
    ) {
      return null;
    }
    destination.searchParams.set("code", code);
    destination.searchParams.set("state", state);
    return { deepLink: destination.toString() };
  } catch {
    return null;
  }
}

export function AuthComplete() {
  const [handoff, setHandoff] = useState<Handoff | null | undefined>(undefined);

  const openVoice = useCallback(() => {
    if (handoff) window.location.assign(handoff.deepLink);
  }, [handoff]);

  useEffect(() => {
    let openTimer: number | undefined;
    const setupTimer = window.setTimeout(() => {
      const value = readHandoff();
      setHandoff(value);
      if (!value) return;

      window.history.replaceState(null, "", window.location.pathname);
      openTimer = window.setTimeout(() => window.location.assign(value.deepLink), 450);
    }, 0);

    return () => {
      window.clearTimeout(setupTimer);
      if (openTimer !== undefined) window.clearTimeout(openTimer);
    };
  }, []);

  const pending = handoff === undefined;
  const valid = Boolean(handoff);

  return (
    <main className="auth-page">
      <section className="auth-panel" aria-live="polite">
        <Link className="auth-brand" href="/">
          <Image src="/voice-icon.png" alt="Voice" width={54} height={54} priority />
          <span>Voice</span>
        </Link>

        <div className={`auth-result ${valid ? "auth-result-success" : ""}`}>
          {pending ? (
            <span className="auth-loader" aria-label="Completing sign-in" />
          ) : valid ? (
            <Check size={34} strokeWidth={2.4} aria-hidden="true" />
          ) : (
            <TriangleAlert size={32} aria-hidden="true" />
          )}
        </div>

        <p className="eyebrow">GOOGLE SIGN-IN</p>
        <h1>{pending ? "Completing sign-in" : valid ? "You’re signed in" : "This sign-in link is invalid"}</h1>
        <p className="auth-copy">
          {pending
            ? "Voice is preparing the secure handoff."
            : valid
              ? "Voice should open automatically. You can close this tab after the app confirms your account."
              : "The handoff may have expired or already been used. Return to Voice and start a new sign-in."}
        </p>

        {valid ? (
          <button className="button button-primary" type="button" onClick={openVoice}>
            <ExternalLink size={18} aria-hidden="true" />
            Open Voice
          </button>
        ) : !pending ? (
          <Link className="button button-secondary" href="/">Return to Voice</Link>
        ) : null}

      </section>
    </main>
  );
}
