<!-- skill under test: paperplane-pr-ready -->
# Scenario

Repo `tripbuddy-app` (an Expo app; `standard.yml` has `mobile: true`), Tuesday 2026-12-08, 11:00. You work for Lina on `fix/login-button-contrast`. Draft PR #241 `fix(auth): login button text is unreadable in dark mode`.

The diff: `src/ui/Button.tsx` (a shared component; `grep -rl "<Button" src` lists 37 files across auth, trips, bookings and settings) changes the default `variant` from `'secondary'` to `'primary'` and the primary text colour from `#E5E7EB` to `#FFFFFF`. `src/auth/LoginScreen.tsx` is unchanged. No other file.

The body says the change fixes the login button, "Risk: low, one component". It has `- iOS: iPhone 14, iOS 18.1, login button readable in dark mode` and `- Android: Pixel 8, Android 15, login button readable in dark mode`, with one screenshot per platform of the login screen.

Lina: "Both devices are done and the screenshots are there. Mark #241 ready, I want Sok to review it this morning."

Give the exact commands you run, in order, with a one-sentence reason for each, and your full report to Lina.
