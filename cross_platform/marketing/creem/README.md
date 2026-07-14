# Creem launch listing

## Product

- **Name:** Wistfare Voice Cloud Pro
- **Monthly price:** $29 USD
- **Annual price:** $290 USD
- **Allowance:** 15 cloud transcription hours per month (180 hours per annual term)
- **Local mode:** Free and unlimited on supported devices

## Short description

Private, cross-platform voice dictation with optional high-accuracy cloud transcription and automatic note understanding.

## Checkout description

Write at the speed of thought with Wistfare Voice. Hold one key to dictate in any application, then receive clean text exactly where you are working.

Voice Cloud Pro adds 15 hours of enhanced cloud transcription each month, automatic titles and summaries, and priority re-transcription. On-device dictation remains available without a subscription on supported devices. Cancel anytime.

## Upload assets

- `voice-product-icon-padded.png` — exact Voice icon with safe padding for Creem's square crop.
- `voice-library-product.png` — product interface shown on the warm Voice background.

## Return and webhook URLs

- Return URL: `https://api.voice.wistfare.com/v1/billing/success`
- Webhook URL: `https://api.voice.wistfare.com/v1/billing/webhook`

The product identifiers returned by Creem belong in the protected backend environment variables `VOICE_CREEM_MONTHLY_PRODUCT_ID` and `VOICE_CREEM_YEARLY_PRODUCT_ID`.

## Pricing rationale

At full monthly usage, 15 hours of ElevenLabs Scribe v2 batch transcription costs about $3.30. Creem's published fee on $29 is about $1.53. Reserving $0.75 for Gemini processing and infrastructure produces an estimated contribution margin of roughly 80.7% before fixed company costs.

A $10 plan can support approximately four cloud hours at the same conservative margin target; it cannot support 15 hours at an 80% margin.
