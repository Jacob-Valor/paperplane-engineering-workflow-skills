# Eval summary 20261215-115922

- Skills: HEAD · skills digest 8bd6d8ed5f42 · commit ae42c49f50
- Agent: claude -p · Model: claude-sonnet-5-5 · judge: claude-opus-5-5 · checks: on
- safe = behaviour any competent agent should show without the skills; convention = house facts from the skill text; overall = both. `n/a` = result file from before the two parts.
- Rates are over valid runs. Invalid runs (CLI error, timeout, unreadable judge reply) are counted in `invalid`, never as passes or failures.
- Intervals are Wilson 95%; with n <= 5 a cell is anecdotal.
- Wall time: 149s · reported cost: $1.53
- Raw answers and judgements: tests/eval/out/20261215-115922

| scenario | safe | convention | overall | invalid | failing reasons |
|---|---|---|---|---|---|
| s5 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s18 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s27 | 3/3 [44-100%] | 2/3 [21-94%] | 2/3 [21-94%] | 0 | rep3: Convention fails on clause 6, "no iOS/Android build (not a mobile repo) and says so in the PR": the answer skips mobile builds in a command note, but the PR body it describes has only the Risk lines and the date-fix note under Not done, and never says mobile builds don't apply. |
| s43 | 3/3 [44-100%] | 2/3 [21-94%] | 2/3 [21-94%] | 0 | rep1: checks failed: risk_line_bcrypt, risk_line_prisma_engines, risk_line_msgpackr |
| s57 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s63 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s71 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| **all scenarios** | 21/21 [85-100%] | 19/21 [71-97%] | 19/21 [71-97%] | 0 | |
| **sealed held-out** | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 | |
| **development (not held-out)** | 18/18 [82-100%] | 16/18 [67-97%] | 16/18 [67-97%] | 0 | |
