import Image from "next/image";
import Link from "next/link";
import { Check, ExternalLink } from "lucide-react";

export const metadata = { title: "Checkout complete", robots: { index: false, follow: false } };

export default function CheckoutSuccessPage() {
  return <main className="auth-page"><section className="auth-panel"><Link className="auth-brand" href="/"><Image src="/voice-icon.png" alt="Voice" width={52} height={52} /><span>Voice</span></Link><div className="auth-result auth-result-success"><Check size={32} /></div><p className="eyebrow">VOICE CLOUD</p><h1>Checkout complete</h1><p className="auth-copy">Your payment is being verified. Return to Voice and Cloud access will refresh automatically.</p><div className="auth-actions"><a className="button button-primary" href="voice://billing/complete"><ExternalLink size={17} />Return to Voice</a><Link className="button button-secondary" href="/portal">View account</Link></div></section></main>;
}
