"use client";

import Image from "next/image";
import Link from "next/link";
import { ArrowLeft, ArrowUpRight, Check, CreditCard, FileText, LogOut, ShieldCheck, Sparkles } from "lucide-react";
import { useCallback, useEffect, useState } from "react";
import type { BillingPlan, BillingSnapshot, VoiceUser } from "@/lib/voice-api";

type PortalData = { user: VoiceUser | null; billing: BillingSnapshot | null; plans: BillingPlan[] };

function money(cents: number, currency: string) {
  return new Intl.NumberFormat("en-US", { style: "currency", currency, maximumFractionDigits: 0 }).format(cents / 100);
}

function cadence(plan: BillingPlan) {
  return plan.cadence === "yearly" ? "year" : "month";
}

export function PortalClient() {
  const [data, setData] = useState<PortalData | null>(null);
  const [error, setError] = useState("");
  const [busy, setBusy] = useState("");

  const load = useCallback(async () => {
    const sessionResponse = await fetch("/api/session", { cache: "no-store" });
    const signedIn = sessionResponse.ok;
    const session = signedIn ? await sessionResponse.json() as { user: VoiceUser } : null;
    const billingResponse = await fetch(signedIn ? "/api/billing" : "/api/plans", { cache: "no-store" });
    if (!billingResponse.ok) {
      const payload = await billingResponse.json().catch(() => null) as { error?: string } | null;
      throw new Error(payload?.error || "Voice plans could not be loaded.");
    }
    const payload = await billingResponse.json() as BillingSnapshot | { plans: BillingPlan[] };
    setData({
      user: session?.user ?? null,
      billing: signedIn ? payload as BillingSnapshot : null,
      plans: payload.plans,
    });
  }, []);

  useEffect(() => {
    let active = true;
    async function start() {
      try {
        await load();
      } catch (cause: unknown) {
        if (active) setError(cause instanceof Error ? cause.message : "Voice could not connect.");
      }
    }
    void start();
    return () => { active = false; };
  }, [load]);

  async function choose(plan: BillingPlan) {
    if (!data?.user) {
      setError("Open Settings → Billing in the Voice app to continue with your signed-in account.");
      return;
    }
    if (!plan.available) {
      setError("Checkout is not connected on this environment yet. Add the Creem product IDs and API key to enable it.");
      return;
    }
    setBusy(plan.id); setError("");
    const response = await fetch("/api/billing/checkout", {
      method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ plan_id: plan.id }),
    });
    const payload = await response.json().catch(() => null) as { checkout_url?: string; error?: string } | null;
    if (!response.ok || !payload?.checkout_url) { setBusy(""); setError(payload?.error || "Checkout could not be opened."); return; }
    window.location.assign(payload.checkout_url);
  }

  async function manage() {
    setBusy("portal"); setError("");
    const response = await fetch("/api/billing/portal", { method: "POST" });
    const payload = await response.json().catch(() => null) as { customer_portal_url?: string; error?: string } | null;
    if (!response.ok || !payload?.customer_portal_url) { setBusy(""); setError(payload?.error || "Subscription management could not be opened."); return; }
    window.location.assign(payload.customer_portal_url);
  }

  async function logout() {
    await fetch("/api/logout", { method: "POST" });
    window.location.replace("/portal");
  }

  const paid = data?.billing ? ["active", "trialing", "pastDue"].includes(data.billing.subscription.status) : false;
  return (
    <main className="portal-shell">
      <aside className="portal-sidebar">
        <Link className="brand" href="/"><Image src="/voice-icon.png" alt="" width={34} height={34} /><span>Voice</span></Link>
        <nav aria-label="Account portal"><span className="portal-nav-active"><CreditCard size={18} />Billing</span></nav>
        {data?.user ? <div className="portal-user"><div className="portal-avatar">{(data.user.display_name || data.user.email).slice(0, 1).toUpperCase()}</div><div><strong>{data.user.display_name || "Voice account"}</strong><span>{data.user.email}</span></div></div> : null}
        <div className="portal-sidebar-actions"><Link href="/"><ArrowLeft size={15} />Voice home</Link>{data?.user ? <button onClick={logout}><LogOut size={15} />Sign out</button> : null}</div>
      </aside>
      <section className="portal-content">
        <div className="portal-heading"><div><p className="eyebrow">VOICE CLOUD</p><h1>Your Voice account</h1><p className="portal-intro">Choose cloud when you want polished transcription anywhere. Your private local engine remains free.</p></div>{data?.user ? <span className="secure-chip"><ShieldCheck size={15} />Signed in from Voice</span> : null}</div>
        {error ? <div className="portal-alert" role="alert">{error}<button onClick={() => setError("")}>Dismiss</button></div> : null}
        {!data && !error ? <div className="portal-loading"><span className="auth-loader" />Loading your account…</div> : null}
        {data ? <>
          <section className="portal-plan-summary">
            <div className="plan-icon"><Sparkles size={23} /></div>
            <div><span>CURRENT PLAN</span><h2>{paid ? data.billing?.subscription.plan_name : "Voice Local"}</h2><p>{paid ? "Cloud and on-device dictation are ready." : "Private, unlimited on-device dictation."}</p></div>
            <div className="portal-plan-action">{paid ? <><span className="status-pill status-paid"><Check size={14} />Active</span><button className="button button-secondary" disabled={busy === "portal"} onClick={manage}>{busy === "portal" ? "Opening…" : "Manage subscription"}</button></> : <span className="status-pill"><Check size={14} />Free</span>}</div>
          </section>
          {!paid ? <section className="portal-pricing"><div className="portal-section-title"><div><p className="eyebrow">UPGRADE</p><h2>Give Voice a cloud engine.</h2></div><p>Same dictation gesture. More places to use it.</p></div><div className="portal-price-grid">{data.plans.map((plan) => <article className={plan.recommended ? "portal-price-card recommended" : "portal-price-card"} key={plan.id}>{plan.recommended ? <span className="recommended-label">BEST VALUE</span> : null}<h3>{plan.cadence === "yearly" ? "Cloud Annual" : "Cloud Monthly"}</h3><div className="price"><strong>{money(plan.price_cents, plan.currency)}</strong><span>/{cadence(plan)}</span></div>{plan.cadence === "yearly" ? <p className="price-saving">Two months included</p> : <p>Flexible monthly billing</p>}<ul>{plan.features.map(feature => <li key={feature}><Check size={15} />{feature}</li>)}</ul><button className="button button-primary" disabled={busy === plan.id} onClick={() => choose(plan)}>{busy === plan.id ? "Opening checkout…" : data.user ? `Choose ${plan.cadence === "yearly" ? "annual" : "monthly"}` : "Open Voice to subscribe"}<ArrowUpRight size={16} /></button></article>)}</div></section> : null}
          {data.user ? <section className="portal-receipts"><div className="portal-section-title"><div><p className="eyebrow">PAYMENTS & RECEIPTS</p><h2>Billing history</h2></div><span>{data.billing?.subscription.customer_email || data.user.email}</span></div>{data.billing?.invoices.length ? <div className="invoice-list">{data.billing.invoices.map(invoice => <a href={invoice.download_url || undefined} key={invoice.id}><FileText size={18} /><div><strong>{invoice.number}</strong><span>{new Date(invoice.issued_at).toLocaleDateString()}</span></div><span>{money(invoice.amount_cents, invoice.currency)}</span></a>)}</div> : <div className="empty-receipts"><FileText size={20} /><span>Your receipts will appear here after your first Cloud payment.</span></div>}</section> : <div className="portal-open-app"><ShieldCheck size={20} /><div><strong>Continue securely from the desktop app</strong><p>Open Voice, choose Settings → Billing, then select Upgrade. Voice will bring you back here already signed in.</p></div></div>}
        </> : null}
      </section>
    </main>
  );
}
