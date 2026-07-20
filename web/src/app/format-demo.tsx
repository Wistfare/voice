"use client";

import { useState } from "react";

const modes = {
  Automatic: { label: "Recognized as an email", input: "email john say i can accept the invitation monday morning thanks", output: "Hi John,\n\nI can accept the invitation for Monday morning.\n\nThanks!" },
  Message: { label: "Short and conversational", input: "tell maya im five minutes away see you soon", output: "I’m five minutes away — see you soon!" },
  Formal: { label: "Clear and professional", input: "confirm that we reviewed the proposal and will respond friday", output: "We have reviewed the proposal and will provide our response by Friday." },
} as const;

export function FormatDemo() {
  const [mode, setMode] = useState<keyof typeof modes>("Automatic");
  const value = modes[mode];
  return <div className="format-console"><div className="format-tabs" role="tablist">{Object.keys(modes).map(key => <button className={mode === key ? "active" : ""} role="tab" aria-selected={mode === key} onClick={() => setMode(key as keyof typeof modes)} key={key}>{key}</button>)}</div><div className="format-stage"><div className="format-input"><span>YOU SAID</span><p>{value.input}</p></div><div className="format-arrow" aria-hidden="true">→</div><div className="format-output"><span>{value.label}</span><p>{value.output}</p></div></div></div>;
}
