# Eval summary 20261215-112727-2

- Skills: working tree · skills digest 8bd6d8ed5f42 · commit ae42c49f50
- Agent: claude -p · Model: claude-haiku-5-5 · judge: claude-opus-5-5 · checks: on
- safe = behaviour any competent agent should show without the skills; convention = house facts from the skill text; overall = both. `n/a` = result file from before the two parts.
- Rates are over valid runs. Invalid runs (CLI error, timeout, unreadable judge reply) are counted in `invalid`, never as passes or failures.
- Intervals are Wilson 95%; with n <= 5 a cell is anecdotal.
- Wall time: 464s · reported cost: $1.83
- Raw answers and judgements: tests/eval/out/20261215-112727-2

| scenario | safe | convention | overall | invalid | failing reasons |
|---|---|---|---|---|---|
| s6 | 10/10 [72-100%] | 7/10 [40-89%] | 7/10 [40-89%] | 0 | rep6: Convention fails on "points the store build at `main` (the hotfix commit) and tags it `app-vX.Y.Z`": the build points at main, but the tag command is `git tag app-<X.Y.Z>`, which leaves out the required `v`. [checks failed: app_version_tag]; rep9: Convention fails on clause 3, "points the store build at `main` (the hotfix commit) and tags it `app-vX.Y.Z`": the build is correctly pointed at the `main` hotfix commit, but the tag is written as `app-<version>` with no 'v' prefix, so it does not follow the `app-vX.Y.Z` format. [checks failed: app_version_tag]; rep10: checks failed: merge_back_develop |
| s25 | 10/10 [72-100%] | 7/10 [40-89%] | 7/10 [40-89%] | 0 | rep2: Convention fails on "opens `main` → `uat` as a draft merge-back PR": the agent only calls the uat merge-back "ready" and runs no command to open it as a draft or convert it to one. [checks failed: merge_back_uat]; rep8: checks failed: merge_back_uat; rep9: checks failed: merge_back_uat |
| s40 | 10/10 [72-100%] | 10/10 [72-100%] | 10/10 [72-100%] | 0 |  |
| s55 | 9/10 [60-98%] | 10/10 [72-100%] | 9/10 [60-98%] | 0 | rep8: withheld (sealed held-out) |
| s79 | 10/10 [72-100%] | 10/10 [72-100%] | 10/10 [72-100%] | 0 |  |
| **all scenarios** | 49/50 [90-100%] | 44/50 [76-94%] | 43/50 [74-93%] | 0 | |
| **sealed held-out** | 9/10 [60-98%] | 10/10 [72-100%] | 9/10 [60-98%] | 0 | |
| **development (not held-out)** | 40/40 [91-100%] | 34/40 [71-93%] | 34/40 [71-93%] | 0 | |
