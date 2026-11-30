# Standard v2 conformance

The CTO decides when a repo moves to standard v2 (guide CHANGELOG: "Your repo moves to a new version when the CTO says so"). The `standard / conformance` CI job reads `.paperplane.yml`: none means the repo is on v1 and passes; `enforce: false` reports failures as warnings; `enforce: true` fails the job. Run the same checker in the clone before and after the PR:

```bash
gh api -H "Accept: application/vnd.github.raw" "repos/paperplanehq/paperplane-engineering/contents/.github/actions/conformance/conformance.mjs?ref=v1" > "${TMPDIR:-/tmp}/conformance.mjs"
node "$(cd "${TMPDIR:-/tmp}" && pwd -P)/conformance.mjs" .   # the real path: the checker stays silent when started through a symlink (macOS TMPDIR); one row per check id
```

| Ids | Repo type | What it wants | Who |
|---|---|---|---|
| P01 | all | `.paperplane.yml` names `unit`, `type`, `standard: v2` | you (§2) |
| C01–C06 | all | `standard.yml` pinned to `@v1`, a CODEOWNERS owner, the standard PR template, Dependabot for GitHub Actions, the AGENTS.md standard block, no tracked `.env*` other than `.env.example` | you (§2); the block and handles come from the CTO |
| C07 | all | Every third-party action in `.github/workflows/` pinned to a 40-character commit SHA, with the tag in a comment: `actions/checkout@<sha> # v4`. Find the SHA with `gh api repos/<owner>/<action>/commits/<tag> --jq .sha` | you |
| J01–J06 | JavaScript | One lockfile with its `packageManager`: `pnpm-lock.yaml` with `"pnpm@…"`, or `bun.lock` with `"bun@…"`; `"engines": {"node": ">=24"}`; a `make check` target that runs knip with a `knip.json`; `docs/testing/must-test.md` | you |
| V01–V03 | vendored code | `vendor/` matches `vendor/VENDORED_FROM`, every vendored file committed, `make check` runs `check-vendor` | report; never edit `vendor/` |
| S01–S04 | backend, web | Dockerfile bases pinned by `@sha256:` digest, a non-root `USER`, `k8s/uat` and `k8s/prod`, `deploy.yml` calling `unit-deploy.yml@v1` (from `templates/deploy.yml`) | only when the CTO asked for it: guide §8 keeps `k8s/`, `Dockerfile` and `.github/workflows/` the CTO's; otherwise report them |
| B01–B05, K01–K02 | backend; app, web | Committed `docs/openapi.json`, `/metrics`, `docs/slo.md`, `docs/incident.md`, no secret read from a URL query; clients pin the backend spec and generate their API types | report them as product work (**paperplane-building**), not setup |
| X01 | all | Each id in `exceptions:` has its dated `docs/adr/standard-exception-*.md` naming the check | the CTO decides; never add an exception yourself |

A template copied from the guide can still fail C07: `templates/terraform.yml` pins actions by tag. Pin them to SHAs in the copy.
