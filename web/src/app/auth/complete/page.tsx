import type { Metadata } from "next";
import { AuthComplete } from "./auth-complete";

export const metadata: Metadata = {
  title: "Sign-in complete",
  robots: { index: false, follow: false },
};

export default function AuthCompletePage() {
  return <AuthComplete />;
}
