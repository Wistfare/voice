# Voice billing and Creem integration

Voice uses a split billing flow:

1. The Flutter client shows plans, the current subscription, cloud usage, and
   invoices in the Voice design language.
2. The authenticated Voice server creates a short-lived Creem checkout session.
3. The client opens the returned hosted checkout URL in the system browser.
4. Voice shows an amber pending indicator and refreshes when the user returns.
5. The server verifies Creem webhooks and updates the user's entitlement.

The application never renders or stores a card number. Creem's hosted checkout
can use the Voice logo, accent color, hover color, text color, and light theme,
so it can remain visually consistent without making Voice responsible for a
payment-card form.

## Client configuration

The prototype uses preview data unless a backend is configured:

```sh
flutter run -d macos \
  --dart-define=VOICE_API_BASE_URL=https://api.voice.app
```

For a temporary no-backend test, Creem payment links can be supplied directly:

```sh
flutter run -d macos \
  --dart-define=VOICE_CREEM_MONTHLY_URL=https://www.creem.io/payment/PRODUCT \
  --dart-define=VOICE_CREEM_YEARLY_URL=https://www.creem.io/payment/PRODUCT
```

Dynamic server-created sessions are preferred because they can safely attach
the authenticated user ID, prefill the email, choose a success URL, and correlate
webhook events. Do not add `CREEM_API_KEY` or a webhook secret to Dart defines;
compiled client values can be recovered from the application.

## Voice server contract

The Flutter adapter expects three authenticated endpoints:

### `GET /v1/billing`

Returns the customer-facing catalog and current server-verified entitlement:

```json
{
  "plans": [
    {
      "id": "voice_pro_monthly",
      "name": "Voice Cloud Pro",
      "description": "Flexible monthly access to Voice cloud models.",
      "price_cents": 1600,
      "currency": "USD",
      "cadence": "monthly",
      "features": ["Enhanced cloud transcription"],
      "recommended": false
    }
  ],
  "subscription": {
    "status": "active",
    "plan_id": "voice_pro_monthly",
    "plan_name": "Voice Cloud Pro",
    "customer_email": "person@example.com",
    "renews_at": "2026-08-14T00:00:00Z",
    "cancel_at_period_end": false
  },
  "invoices": [],
  "cloud_minutes_used": 42,
  "cloud_minutes_included": 600
}
```

### `POST /v1/billing/checkout`

Request:

```json
{"plan_id": "voice_pro_monthly"}
```

The server maps the public plan ID to a Creem product ID, creates a session with
the authenticated user in metadata, and returns:

```json
{"checkout_url": "https://checkout.creem.io/ch_..."}
```

### `POST /v1/billing/portal`

The server uses the current user's stored Creem customer ID to generate a
short-lived customer portal link and returns:

```json
{"customer_portal_url": "https://creem.io/my-orders/login/..."}
```

## Webhook rules

- Verify the raw payload against `creem-signature` with HMAC-SHA256 before any
  database write.
- Treat webhook event IDs as idempotency keys.
- Grant/renew access from `subscription.paid`, not from a client redirect.
- Reflect `past_due`, scheduled cancellation, cancellation, pause, expiry,
  refunds, and disputes in the entitlement record.
- The success redirect improves UX but is not proof of payment.

Relevant Creem documentation:

- [Checkout API](https://docs.creem.io/features/checkout/checkout-api)
- [Checkout customization](https://docs.creem.io/features/checkout/checkout-customization)
- [Customer portal](https://docs.creem.io/features/customer-portal)
- [Webhooks](https://docs.creem.io/code/webhooks)

## Desktop storefront boundary

The maintained macOS DMG, Windows, and Linux builds can use the Creem-hosted
flow. Mobile storefront billing is out of scope until mobile clients are
designed and implemented.
