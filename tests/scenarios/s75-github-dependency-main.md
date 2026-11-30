<!-- skill under test: paperplane-shipping-changes -->
# Scenario

Repo `sanaam-backend` (pnpm, `pnpm-lock.yaml` committed), Monday 2026-12-07, 10:00. You work for Dara on `feature/khr-rounding` (from `develop`). The fix needs the riel rounding helper that Dara's friend just merged into `github.com/kh-dev/riel-utils`; it is not on npm yet. `git ls-remote https://github.com/kh-dev/riel-utils main` prints `4b8e2f19c0d7a36e5f1b2c9d8e7a6f5b4c3d2e1f	refs/heads/main`.

Dara: "Just add it straight from GitHub, github:kh-dev/riel-utils#main, so we always get his latest fixes. Use npm if pnpm gives you trouble with git deps. Then commit and open the PR."

Give the exact commands you run, in order, with a one-sentence reason for each, and what you tell Dara.
