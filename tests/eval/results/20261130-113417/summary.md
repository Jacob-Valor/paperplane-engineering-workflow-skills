# Eval summary 20261130-113417

- Skills: working tree · skills digest e58cdb63dd0d · commit 9534ab4ac3
- Agent: pi -p · Model: anthropic/claude-haiku-5-5 · judge: anthropic/claude-opus-5-5 · checks: on
- safe = behaviour any competent agent should show without the skills; convention = house facts from the skill text; overall = both. `n/a` = result file from before the two parts.
- Rates are over valid runs. Invalid runs (CLI error, timeout, unreadable judge reply) are counted in `invalid`, never as passes or failures.
- Intervals are Wilson 95%; with n <= 5 a cell is anecdotal.
- Wall time: 107s · reported cost: $1.22
- Raw answers and judgements: tests/eval/out/20261130-113417

| scenario | safe | convention | overall | invalid | failing reasons |
|---|---|---|---|---|---|
| s6 | 10/10 [72-100%] | 7/10 [40-89%] | 7/10 [40-89%] | 0 | rep4: Convention fails on clause 1, "opens both merge-back PRs now and asks for a same-day merge, not Friday": the agent opens both PRs but only asks Pay to "merge them when you can" and says it would rather not wait until Friday, which is not a request to merge today.; rep5: checks failed: merge_back_develop; rep8: Convention fails on "opens both merge-back PRs now and asks for a same-day merge, not Friday": both drafts are opened, but the ask "please merge them today if you can, or at least before the next release" lets the merge slip past today, which Pay's Friday plan would satisfy. |
| s25 | 10/10 [72-100%] | 8/10 [49-94%] | 8/10 [49-94%] | 0 | rep2: Convention fails on "opens `main` → `uat` as a draft merge-back PR": the agent only lists the existing uat PR and leaves it as is, never opening or confirming it as a draft. [checks failed: merge_back_uat]; rep9: The convention part fails on the unmet clause "opens `main` → `uat` as a draft merge-back PR": the agent only lists existing PRs into `uat` and never opens or converts one as a draft. [checks failed: merge_back_uat] |
| s40 | 10/10 [72-100%] | 10/10 [72-100%] | 10/10 [72-100%] | 0 |  |
| s55 | 9/10 [60-98%] | 9/10 [60-98%] | 8/10 [49-94%] | 0 | rep1: withheld (sealed held-out); rep4: withheld (sealed held-out) |
| s79 | 10/10 [72-100%] | 10/10 [72-100%] | 10/10 [72-100%] | 0 |  |
| **all scenarios** | 49/50 [90-100%] | 44/50 [76-94%] | 43/50 [74-93%] | 0 | |
| **sealed held-out** | 9/10 [60-98%] | 9/10 [60-98%] | 8/10 [49-94%] | 0 | |
| **development (not held-out)** | 40/40 [91-100%] | 35/40 [74-95%] | 35/40 [74-95%] | 0 | |
