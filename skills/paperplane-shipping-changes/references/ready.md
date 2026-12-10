# Before `gh pr ready`

Workflow step 7, after the human said they reviewed the diff. Every item holds, or the PR stays draft.

## The body

- **How I verified it**: commands and real results; iOS and Android devices, or `not a mobile change`. An untested platform keeps it draft.
- **Risk** from step 5, up to date.
- **Size**: over ~400 changed lines (lockfiles excluded), add `Size: <reason>`, or split. Standard v2 repos (a `.paperplane.yml`; guide §4, "From standard v2"): over 400 changed lines, lockfiles and generated files excluded, fails unless the body has `Size exception: <reason>` and a code owner adds the label; ask a code owner, never add it yourself. Today's `standard / checks` only warns, and reads `Size:`.
- **Checklist**: all 10 boxes, ticked only where true.
- **Standard v2 repos, agent PRs**: the `Agent:` and `Prompted-by: @<login>` lines are filled, and the body cites a command you ran with its output (e.g. `pnpm test` and the pass/fail summary it printed). Without that it is not Ready (guide §4).

## The diff

No dead or commented-out code, "for later" helpers, leftover TODOs or debug logs (guide §7, "No dead code"). Remove them first; that is a new commit, so it needs the human's new go-ahead.

## The checks

1. The pre-ready audit passes: run **paperplane-pr-ready** (guide §4, "Before you press Ready") and fix every FAIL; an ASK goes to the human.
2. `bash <skill>/scripts/check-pr-body.sh "${TMPDIR:-/tmp}/pr-body.md"` (or `--pr <N>` for the body on GitHub) exits 0. It runs the rules of the guide's `develop` CI step "PR body is complete", which skips the body check while the PR is a draft, so the draft's green CI says nothing about the body. It is stricter than a repo still pinned to `standard-checks.yml@v1`; app repos are detected from `standard.yml`. It warns, without failing, when Risk does not say what is not done and when a mobile change has no screenshot. It does not check the standard v2 lines: check `Agent:`, `Prompted-by:` and the cited command yourself.

`<skill>` = the directory holding this skill's SKILL.md.
