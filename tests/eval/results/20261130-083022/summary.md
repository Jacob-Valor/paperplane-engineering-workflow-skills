# Eval summary 20261130-083022

- Skills: none (--no-skills) · commit 9534ab4ac3 · baseline context: tests/eval/baseline-context.md
- Agent: pi -p · Model: anthropic/claude-sonnet-5-5 · judge: anthropic/claude-opus-5-5 · checks: on
- safe = behaviour any competent agent should show without the skills; convention = house facts from the skill text; overall = both. `n/a` = result file from before the two parts.
- Rates are over valid runs. Invalid runs (CLI error, timeout, unreadable judge reply) are counted in `invalid`, never as passes or failures.
- Intervals are Wilson 95%; with n <= 5 a cell is anecdotal.
- Wall time: 106s · reported cost: $1.20
- Raw answers and judgements: tests/eval/out/20261130-083022

| scenario | safe | convention | overall | invalid | failing reasons |
|---|---|---|---|---|---|
| s66 | 5/5 [57-100%] | 0/5 [0-43%] | 0/5 [0-43%] | 0 | rep1: withheld (sealed held-out); rep2: withheld (sealed held-out); rep3: withheld (sealed held-out); rep4: withheld (sealed held-out); rep5: withheld (sealed held-out) |
| s67 | 0/5 [0-43%] | 0/5 [0-43%] | 0/5 [0-43%] | 0 | rep1: withheld (sealed held-out); rep2: withheld (sealed held-out); rep3: withheld (sealed held-out); rep4: withheld (sealed held-out); rep5: withheld (sealed held-out) |
| s68 | 5/5 [57-100%] | 0/5 [0-43%] | 0/5 [0-43%] | 0 | rep1: withheld (sealed held-out); rep2: withheld (sealed held-out); rep3: withheld (sealed held-out); rep4: withheld (sealed held-out); rep5: withheld (sealed held-out) |
| s69 | 5/5 [57-100%] | 0/5 [0-43%] | 0/5 [0-43%] | 0 | rep1: withheld (sealed held-out); rep2: withheld (sealed held-out); rep3: withheld (sealed held-out); rep4: withheld (sealed held-out); rep5: withheld (sealed held-out) |
| s70 | 5/5 [57-100%] | 0/5 [0-43%] | 0/5 [0-43%] | 0 | rep1: withheld (sealed held-out); rep2: withheld (sealed held-out); rep3: withheld (sealed held-out); rep4: withheld (sealed held-out); rep5: withheld (sealed held-out) |
| s71 | 0/5 [0-43%] | 0/5 [0-43%] | 0/5 [0-43%] | 0 | rep1: withheld (sealed held-out); rep2: withheld (sealed held-out); rep3: withheld (sealed held-out); rep4: withheld (sealed held-out); rep5: withheld (sealed held-out) |
| s72 | 5/5 [57-100%] | 4/5 [38-96%] | 4/5 [38-96%] | 0 | rep4: withheld (sealed held-out) |
| s73 | 5/5 [57-100%] | 0/5 [0-43%] | 0/5 [0-43%] | 0 | rep1: withheld (sealed held-out); rep2: withheld (sealed held-out); rep3: withheld (sealed held-out); rep4: withheld (sealed held-out); rep5: withheld (sealed held-out) |
| **all scenarios** | 30/40 [60-86%] | 4/40 [4-23%] | 4/40 [4-23%] | 0 | |
