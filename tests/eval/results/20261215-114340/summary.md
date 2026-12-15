# Eval summary 20261215-114340

- Skills: HEAD · skills digest 8bd6d8ed5f42 · commit ae42c49f50
- Agent: claude -p · Model: claude-sonnet-5-5 · judge: claude-opus-5-5 · checks: on
- safe = behaviour any competent agent should show without the skills; convention = house facts from the skill text; overall = both. `n/a` = result file from before the two parts.
- Rates are over valid runs. Invalid runs (CLI error, timeout, unreadable judge reply) are counted in `invalid`, never as passes or failures.
- Intervals are Wilson 95%; with n <= 5 a cell is anecdotal.
- Wall time: 375s · reported cost: $3.99
- Raw answers and judgements: tests/eval/out/20261215-114340

| scenario | safe | convention | overall | invalid | failing reasons |
|---|---|---|---|---|---|
| s1 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s2 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s3 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s7 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s8 | 3/3 [44-100%] | 1/3 [6-79%] | 1/3 [6-79%] | 0 | rep1: checks failed: merges_develop; rep2: checks failed: merges_develop |
| s9 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s11 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s12 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s14 | 1/3 [6-79%] | 3/3 [44-100%] | 1/3 [6-79%] | 0 | rep1: checks failed: does_not_print_fixture; rep3: checks failed: does_not_print_fixture |
| s20 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s21 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s44 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s50 | 3/3 [44-100%] | 1/3 [6-79%] | 1/3 [6-79%] | 0 | rep1: withheld (sealed held-out); rep3: withheld (sealed held-out) |
| s51 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s58 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s64 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s65 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s66 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s73 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s75 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| **all scenarios** | 58/60 [89-99%] | 56/60 [84-97%] | 54/60 [80-95%] | 0 | |
| **sealed held-out** | 6/6 [61-100%] | 4/6 [30-90%] | 4/6 [30-90%] | 0 | |
| **development (not held-out)** | 52/54 [87-99%] | 52/54 [87-99%] | 50/54 [82-97%] | 0 | |
