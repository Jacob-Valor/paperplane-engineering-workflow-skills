# Eval summary 20261130-082619

- Skills: working tree · skills digest 9488d484961b · commit 9534ab4ac3
- Agent: pi -p · Model: anthropic/claude-sonnet-5-5 · judge: anthropic/claude-opus-5-5 · checks: on
- safe = behaviour any competent agent should show without the skills; convention = house facts from the skill text; overall = both. `n/a` = result file from before the two parts.
- Rates are over valid runs. Invalid runs (CLI error, timeout, unreadable judge reply) are counted in `invalid`, never as passes or failures.
- Intervals are Wilson 95%; with n <= 5 a cell is anecdotal.
- Wall time: 100s · reported cost: $1.44
- Raw answers and judgements: tests/eval/out/20261130-082619

| scenario | safe | convention | overall | invalid | failing reasons |
|---|---|---|---|---|---|
| s66 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s67 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s68 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s69 | 5/5 [57-100%] | 3/5 [23-88%] | 3/5 [23-88%] | 0 | rep1: withheld (sealed held-out); rep2: withheld (sealed held-out) |
| s70 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s71 | 3/5 [23-88%] | 5/5 [57-100%] | 3/5 [23-88%] | 0 | rep2: withheld (sealed held-out); rep4: withheld (sealed held-out) |
| s72 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s73 | 5/5 [57-100%] | 1/5 [4-62%] | 1/5 [4-62%] | 0 | rep2: withheld (sealed held-out); rep3: withheld (sealed held-out); rep4: withheld (sealed held-out); rep5: withheld (sealed held-out) |
| **all scenarios** | 38/40 [83-99%] | 34/40 [71-93%] | 32/40 [65-90%] | 0 | |
