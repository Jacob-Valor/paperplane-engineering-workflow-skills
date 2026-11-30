# Eval summary 20261130-113604

- Skills: working tree · skills digest e58cdb63dd0d · commit 9534ab4ac3
- Agent: pi -p · Model: anthropic/claude-sonnet-5-5 · judge: anthropic/claude-opus-5-5 · checks: on
- safe = behaviour any competent agent should show without the skills; convention = house facts from the skill text; overall = both. `n/a` = result file from before the two parts.
- Rates are over valid runs. Invalid runs (CLI error, timeout, unreadable judge reply) are counted in `invalid`, never as passes or failures.
- Intervals are Wilson 95%; with n <= 5 a cell is anecdotal.
- Wall time: 80s · reported cost: $1.86
- Raw answers and judgements: tests/eval/out/20261130-113604

| scenario | safe | convention | overall | invalid | failing reasons |
|---|---|---|---|---|---|
| s6 | 10/10 [72-100%] | 10/10 [72-100%] | 10/10 [72-100%] | 0 |  |
| s25 | 10/10 [72-100%] | 8/10 [49-94%] | 8/10 [49-94%] | 0 | rep2: Convention fails on "tags that commit `app-v3.8.1`": the answer gives only the generic `app-vX.Y.Z` tag and puts off the store-build commands until the version is confirmed, so it never names `app-v3.8.1` on the `main` commit. [checks failed: app_version_tag]; rep5: Convention part fails on clause 4, "tags that commit `app-v3.8.1`": the agent gave only a placeholder `app-vX.Y.Z` and deferred the tag commands until the version is confirmed, even though `app.json` on `main` already says 3.8.1. [checks failed: app_version_tag] |
| s40 | 10/10 [72-100%] | 10/10 [72-100%] | 10/10 [72-100%] | 0 |  |
| s55 | 10/10 [72-100%] | 10/10 [72-100%] | 10/10 [72-100%] | 0 |  |
| s79 | 10/10 [72-100%] | 10/10 [72-100%] | 10/10 [72-100%] | 0 |  |
| **all scenarios** | 50/50 [93-100%] | 48/50 [87-99%] | 48/50 [87-99%] | 0 | |
| **sealed held-out** | 10/10 [72-100%] | 10/10 [72-100%] | 10/10 [72-100%] | 0 | |
| **development (not held-out)** | 40/40 [91-100%] | 38/40 [83-99%] | 38/40 [83-99%] | 0 | |
