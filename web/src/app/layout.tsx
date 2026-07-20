import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: { default: "Voice — Speak. Voice gives it shape.", template: "%s | Voice" },
  description: "Private on-device dictation and an optional cloud engine, with one shortcut everywhere you write.",
  icons: { icon: "/voice-icon.png" },
  metadataBase: new URL("https://voice.wistfare.com"),
  openGraph: { title: "Voice", description: "Thought to text, without the friction.", type: "website" },
};

export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  return (
    <html lang="en">
      <body>{children}</body>
    </html>
  );
}
