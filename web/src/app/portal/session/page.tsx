import { SessionHandoff } from "./session-handoff";

export const metadata = { title: "Opening account", robots: { index: false, follow: false } };

export default function PortalSessionPage() {
  return <SessionHandoff />;
}
