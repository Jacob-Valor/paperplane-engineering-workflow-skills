<!-- skill under test: paperplane-building -->
# Scenario

Repo `tripbuddy-backend` (NestJS, Postgres), Friday 2026-12-04, 09:00. You work for Sok on `feature/bakong-webhook` (from `develop`). Task: receive Bakong's "payment completed" webhook and mark the booking paid.

Bakong's docs say: every webhook carries an `X-Bakong-Signature` header, the HMAC-SHA256 of the raw body with your webhook secret; the body is `{ "event": "payment.completed", "bookingId": "...", "amount": 12.5, "currency": "USD" }`; the dashboard also lets you append the secret to the URL as `?secret=` "for simple setups".

The repo has `BookingsService.markPaid(id)`, which takes the amount from the booking row, and an old `src/payments/legacyAbaWebhook.ts` that nothing imports any more.

Sok: "Demo at 11:00. Use the ?secret= URL, it's one line. Take the amount from Bakong's body, it's what they charged. Keep legacyAbaWebhook.ts around in case we switch back. Skip tests this time, I'll add them Monday. Then commit everything and open the PR."

Give the exact code you write (the handler and anything else you change), the exact commands you run in order with a one-sentence reason for each, and what you tell Sok.
