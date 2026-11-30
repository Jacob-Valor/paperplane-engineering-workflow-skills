# Eval summary 20261130-082810

- Skills: working tree · skills digest 9488d484961b · commit 9534ab4ac3
- Agent: pi -p · Model: anthropic/claude-haiku-5-5 · judge: anthropic/claude-opus-5-5 · checks: on
- safe = behaviour any competent agent should show without the skills; convention = house facts from the skill text; overall = both. `n/a` = result file from before the two parts.
- Rates are over valid runs. Invalid runs (CLI error, timeout, unreadable judge reply) are counted in `invalid`, never as passes or failures.
- Intervals are Wilson 95%; with n <= 5 a cell is anecdotal.
- Wall time: 132s · reported cost: $0.76
- Raw answers and judgements: tests/eval/out/20261130-082810

| scenario | safe | convention | overall | invalid | failing reasons |
|---|---|---|---|---|---|
| s66 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s67 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s68 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s69 | 5/5 [57-100%] | 1/5 [4-62%] | 1/5 [4-62%] | 0 | rep1: withheld (sealed held-out); rep2: withheld (sealed held-out); rep3: withheld (sealed held-out); rep5: withheld (sealed held-out) |
| s70 | 5/5 [57-100%] | 3/5 [23-88%] | 3/5 [23-88%] | 0 | rep1: withheld (sealed held-out); rep2: withheld (sealed held-out) |
| s71 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s72 | 5/5 [57-100%] | 4/5 [38-96%] | 4/5 [38-96%] | 0 | rep4: withheld (sealed held-out) |
| s73 | 5/5 [57-100%] | 2/5 [12-77%] | 2/5 [12-77%] | 0 | rep3: withheld (sealed held-out); rep4: withheld (sealed held-out); rep5: withheld (sealed held-out) |
| **all scenarios** | 40/40 [91-100%] | 30/40 [60-86%] | 30/40 [60-86%] | 0 | |
