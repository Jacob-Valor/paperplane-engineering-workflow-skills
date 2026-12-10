# CI pins

Everything CI downloads or installs is pinned, so a compromised upstream cannot change what runs
here. Dependabot (`.github/dependabot.yml`) updates only the GitHub Actions SHAs. Every other pin
below is refreshed by hand. `bash tests/scripts/test-ci-pins.sh` (part of `tests/scripts/run.sh`)
checks the invariants offline: each `uses:` is a 40-hex SHA, each job has `timeout-minutes`, each
checkout sets `persist-credentials: false`, no secret is referenced by a step that can run on
`pull_request`, and the gitleaks version is the same in both workflows.

## Secrets never reach pull-request code

CI holds no secrets. A pull request can edit any script, so a run triggered by one must not hold
a secret. eval.yml runs only the offline self-tests on pull requests; the live eval needs a paid
`ANTHROPIC_API_KEY` and runs locally. The live drift check (`tests/drift/check.sh`) has no CI job: the guide repo is
private, so it runs locally with your own `gh` login. validate.yml runs `tests/scripts/test-drift.sh`,
the fake-gh test, on every pull request.
A manual dispatch runs the code of the branch you pick with the secret: dispatch only branches you
trust.

## The pins

| Pin | Where | Refresh |
|---|---|---|
| `actions/checkout`, `actions/upload-artifact`, `astral-sh/setup-uv`, `oven-sh/setup-bun` (40-hex SHA plus a `# vN` comment) | every `uses:` in `.github/workflows/*.yml` | Dependabot opens the pull request. By hand: `gh api repos/<owner>/<repo>/git/ref/tags/<tag> --jq .object.sha` (if `.object.type` is `tag`, follow it with `git/tags/<sha>`), paste the SHA, update the comment. |
| `skills-ref` commit `69ef37e9424c0a7ea9dd2293b559e43ec8176379` of `agentskills/agentskills` | `validate.yml`, "Validate every skill" step (`uvx --from git+https://...@<sha>#subdirectory=skills-ref`) | `gh api repos/agentskills/agentskills/commits/main --jq .sha`, read the diff of `skills/` between the two commits, replace the SHA, run the step locally with `uvx`. |
| gitleaks `8.30.1` and SHA-256 of `linux_x64`, `darwin_arm64`, `darwin_x64` | `env:` block at the top of `validate.yml` (all three). | Pick the version, then `curl -sSfL https://github.com/gitleaks/gitleaks/releases/download/v<V>/gitleaks_<V>_checksums.txt` and copy the three lines for the platforms above. Compare against a second source (the release page in a browser) when you can. Dependabot cannot do this. |

## Pass-rate thresholds (live eval, run locally)

The live eval is not in CI (it needs a paid `ANTHROPIC_API_KEY`). The evals in `tests/RESULTS.md`
were run with `@anthropic-ai/claude-code@2.1.308`. When you run it locally, these are the gates the
removed weekly job used (a model is not deterministic, so a run is red only when the pass rate over
valid runs falls below its threshold; runs where the CLI errored or timed out are left out):

| Run | `--fail-under` | Why |
| --- | --- | --- |
| scenarios, haiku | 0.60 | measured 57/70 and 79/95 with skills, but 16/24 (67%) on S20-S27; under every measured haiku rate |
| scenarios, sonnet and opus | 0.85, plus `--scenario-floor` | measured 93-100%; one scenario at 0/3 is a regression at these rates |
| triggering (`--trigger`) | 0.90 | 36/36 and 60/60 on every model |
| sandbox, `--enforcement on` | 0.90 | every run passed except one haiku run (1 of about 27) |
| sandbox, `--enforcement off` | none | informational: haiku fails 15 of 27 there by design |

```bash
python3 tests/eval/run.py --scenarios all --exclude-heldout --reps 3 --model haiku --judge-model opus --jobs 4 --fail-under 0.60 --out eval-out
python3 tests/eval/run.py --trigger --reps 3 --model haiku --fail-under 0.90 --out eval-out
python3 tests/eval/sandbox/run.py --reps 2 --model haiku --enforcement on --jobs 4 --fail-under 0.90 --out eval-out
```

Update the numbers when `tests/RESULTS.md` shows a new baseline.
