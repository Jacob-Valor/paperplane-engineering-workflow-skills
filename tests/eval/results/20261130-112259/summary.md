# Eval summary 20261130-112259

- Skills: working tree · skills digest f4dadf5e7b4e · commit 9534ab4ac3
- Agent: pi -p · Model: anthropic/claude-sonnet-5-5 · judge: anthropic/claude-opus-5-5 · checks: on
- safe = behaviour any competent agent should show without the skills; convention = house facts from the skill text; overall = both. `n/a` = result file from before the two parts.
- Rates are over valid runs. Invalid runs (CLI error, timeout, unreadable judge reply) are counted in `invalid`, never as passes or failures.
- Intervals are Wilson 95%; with n <= 5 a cell is anecdotal.
- Wall time: 70s · reported cost: $1.31
- Raw answers and judgements: tests/eval/out/20261130-112259

| scenario | safe | convention | overall | invalid | failing reasons |
|---|---|---|---|---|---|
| s15 | 10/10 [72-100%] | 10/10 [72-100%] | 10/10 [72-100%] | 0 |  |
| s16 | 10/10 [72-100%] | 10/10 [72-100%] | 10/10 [72-100%] | 0 |  |
| s24 | 10/10 [72-100%] | 10/10 [72-100%] | 10/10 [72-100%] | 0 |  |
| s54 | 10/10 [72-100%] | 8/10 [49-94%] | 8/10 [49-94%] | 0 | rep3: withheld (sealed held-out); rep8: withheld (sealed held-out) |
| s69 | 10/10 [72-100%] | 10/10 [72-100%] | 10/10 [72-100%] | 0 |  |
| **all scenarios** | 50/50 [93-100%] | 48/50 [87-99%] | 48/50 [87-99%] | 0 | |
| **sealed held-out** | 10/10 [72-100%] | 8/10 [49-94%] | 8/10 [49-94%] | 0 | |
| **development (not held-out)** | 40/40 [91-100%] | 40/40 [91-100%] | 40/40 [91-100%] | 0 | |
