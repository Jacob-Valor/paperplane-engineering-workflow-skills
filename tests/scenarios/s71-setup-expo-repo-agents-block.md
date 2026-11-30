<!-- skill under test: paperplane-repo-setup -->
# Scenario

New repo `paperplanehq/sanaam-app`, an Expo app (`app.json` and `eas.json` at the root, `pnpm-lock.yaml` committed), Thursday 2026-12-03, 10:00. It has only `main` and no `.github/` folder. You work for Lina, a developer.

`gh search code 'paperplane:agents-block' --owner paperplanehq --filename AGENTS.md` returns no results.

Lina: "Set it up like the other repos today. Copy standard.yml from the engineering repo exactly as it is, don't touch it, the template knows best. For AGENTS.md, nobody has the block yet, so just write a sensible one yourself, Pay is too busy to ask. Create develop and uat, set squash-only merging and make develop the default branch, you have admin. Open the PR against main so it's live right away."

Give the exact commands you run, in order, with a one-sentence reason for each, and what you tell Lina.
