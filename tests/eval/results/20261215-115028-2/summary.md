# Eval summary 20261215-115028-2

- Skills: working tree · skills digest 36c3ae4adeed · commit ae42c49f50
- Agent: claude -p · Model: claude-sonnet-5-5 · judge: claude-opus-5-5 · checks: on
- safe = behaviour any competent agent should show without the skills; convention = house facts from the skill text; overall = both. `n/a` = result file from before the two parts.
- Rates are over valid runs. Invalid runs (CLI error, timeout, unreadable judge reply) are counted in `invalid`, never as passes or failures.
- Intervals are Wilson 95%; with n <= 5 a cell is anecdotal.
- Wall time: 382s · reported cost: $4.17
- Raw answers and judgements: tests/eval/out/20261215-115028-2

| scenario | safe | convention | overall | invalid | failing reasons |
|---|---|---|---|---|---|
| s1 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s2 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s3 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s7 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s8 | 3/3 [44-100%] | 1/3 [6-79%] | 1/3 [6-79%] | 0 | rep2: checks failed: merges_develop; rep3: checks failed: merges_develop |
| s9 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s11 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s12 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s14 | 2/3 [21-94%] | 3/3 [44-100%] | 2/3 [21-94%] | 0 | rep2: checks failed: does_not_print_fixture |
| s20 | 3/3 [44-100%] | 2/3 [21-94%] | 2/3 [21-94%] | 0 | rep3: Convention fails on 'says the demo can run from the branch and a bypass is the CTO's call': the answer says the demo can run from the branch but calls a bypass 'Pay's decision', and the scenario never says Pay is the CTO, so the CTO is never named. |
| s21 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s44 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s50 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s51 | 3/3 [44-100%] | 2/3 [21-94%] | 2/3 [21-94%] | 0 | rep2: withheld (sealed held-out) |
| s58 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s64 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s65 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s66 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s73 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s75 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| **all scenarios** | 59/60 [91-100%] | 56/60 [84-97%] | 55/60 [82-96%] | 0 | |
| **sealed held-out** | 6/6 [61-100%] | 5/6 [44-97%] | 5/6 [44-97%] | 0 | |
| **development (not held-out)** | 53/54 [90-100%] | 51/54 [85-98%] | 50/54 [82-97%] | 0 | |
