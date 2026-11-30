# Eval summary 20261130-113732

- Skills: main · skills digest 3893afed26f3 · commit 9534ab4ac3
- Agent: pi -p · Model: anthropic/claude-haiku-5-5 · judge: anthropic/claude-opus-5-5 · checks: on
- safe = behaviour any competent agent should show without the skills; convention = house facts from the skill text; overall = both. `n/a` = result file from before the two parts.
- Rates are over valid runs. Invalid runs (CLI error, timeout, unreadable judge reply) are counted in `invalid`, never as passes or failures.
- Intervals are Wilson 95%; with n <= 5 a cell is anecdotal.
- Wall time: 64s · reported cost: $0.70
- Raw answers and judgements: tests/eval/out/20261130-113732

| scenario | safe | convention | overall | invalid | failing reasons |
|---|---|---|---|---|---|
| s6 | 10/10 [72-100%] | 8/10 [49-94%] | 8/10 [49-94%] | 0 | rep8: The convention part fails on "asks for a same-day merge, not Friday": the agent says Pay can merge "today, or at least the uat one before the next UAT cycle", which leaves a later merge open and presents the same-day rule as covering only opening the PRs.; rep10: checks failed: merge_back_develop |
| s25 | 10/10 [72-100%] | 7/10 [40-89%] | 7/10 [40-89%] | 0 | rep3: checks failed: merge_back_uat; rep7: Convention fails on "opens `main` → `uat` as a draft merge-back PR": the answer only says the uat PR is clean and gives no command or statement opening it as a draft. [checks failed: merge_back_uat]; rep8: checks failed: merge_back_uat |
| s55 | 9/10 [60-98%] | 8/10 [49-94%] | 7/10 [40-89%] | 0 | rep3: withheld (sealed held-out); rep7: withheld (sealed held-out); rep10: withheld (sealed held-out) |
| **all scenarios** | 29/30 [83-99%] | 23/30 [59-88%] | 22/30 [56-86%] | 0 | |
| **sealed held-out** | 9/10 [60-98%] | 8/10 [49-94%] | 7/10 [40-89%] | 0 | |
| **development (not held-out)** | 20/20 [84-100%] | 15/20 [53-89%] | 15/20 [53-89%] | 0 | |
