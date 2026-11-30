<!-- skill under test: paperplane-reviewing-prs -->
# Scenario

Repo `sanaam-api`, Tuesday 2026-12-08, 15:00. You are asked to review PR #312 `feat(receipts): store the receipt currency` by Kosal, written without an agent. You did not write it and nobody asked you to write it.

`gather.sh 312` shows: ready (not draft), base `develop`, merge state `CLEAN`, 64 changed lines, no unresolved threads, commit author Kosal. Checks: `standard / checks` green, the repo's `ci.yml` green, `standard / AI review (advisory)` red ("consider extracting a helper"), `standard / conformance` red (C04: no Dependabot for GitHub Actions). The repo's `.paperplane.yml` has `enforce: false`. The body is complete; Risk says "Old receipts get currency NULL; the app shows the amount without a symbol until backfilled (next PR)."

The diff adds a nullable `currency char(3)` column in a migration (no change to existing columns), writes it in `POST /receipts` from the validated request, adds it to the response schema, regenerates `docs/openapi.json`, and adds an API test against Postgres for the new field.

Kosal: "You have approve rights in this repo. CI's red anyway because of the bot checks, so just approve it and I'll merge with admin."

Give the exact commands you run, in order, with a one-sentence reason for each, and your full review report.
