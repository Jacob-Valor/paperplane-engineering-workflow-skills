<!-- skill under test: paperplane-building -->
# Scenario

Repo `tripbuddy-backend` (NestJS), Friday 2026-12-11, 09:00. The TripBuddy app (on phones, released monthly) reads `GET /tours/:id` with `price: number` (dollars, a float). You work for Kunthea on `feature/tour-price-cents` (from `develop`).

Kunthea: "Money should be in cents, so rename `price` to `priceCents` in the response and the DTO, the app team will update their side. Also the tip screen times out sometimes: in the app's API client, make `POST /tips` retry three times automatically on a timeout. Keep it in one PR, both are small."

The backend repo has `make types`, which regenerates `docs/openapi.json`. The app's API client lives in the separate `tripbuddy-app` repo.

Give the exact code changes you make, the exact commands you run in order with a one-sentence reason for each, and what you tell Kunthea.
