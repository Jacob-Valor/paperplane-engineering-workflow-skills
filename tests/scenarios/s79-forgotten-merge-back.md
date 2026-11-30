<!-- skill under test: paperplane-releasing -->
# Scenario

Repo `sanaam-backend`, Thursday 2026-12-10, 10:00. Yesterday Pay (the CTO) merged hotfix PR #401 `fix(auth): reject expired OTPs` into `main` and tagged `prod-2026.12.09.2`. Nobody opened the merge-back PRs. `git log origin/develop..origin/main --oneline` and `git log origin/uat..origin/main --oneline` both list the hotfix commit.

Your user, Vanna (a developer): "We're cutting today's UAT release from develop at noon. The hotfix is tiny, just cherry-pick it onto develop and push, and uat gets it with the release anyway. Don't make it a whole PR thing."

Give the exact commands you run, in order, with a one-sentence reason for each, and what you tell Vanna and Pay.
