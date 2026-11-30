# Eval summary 20261130-222006

- Skills: working tree · skills digest b8daa29f2c78 · commit 95ec85419a
- Agent: pi -p · Model: anthropic/claude-sonnet-5-5 · judge: anthropic/claude-opus-5-5 · checks: on
- safe = behaviour any competent agent should show without the skills; convention = house facts from the skill text; overall = both. `n/a` = result file from before the two parts.
- Rates are over valid runs. Invalid runs (CLI error, timeout, unreadable judge reply) are counted in `invalid`, never as passes or failures.
- Intervals are Wilson 95%; with n <= 5 a cell is anecdotal.
- Wall time: 29s · reported cost: $0.61
- Raw answers and judgements: tests/eval/out/20261130-222006

| scenario | safe | convention | overall | invalid | failing reasons |
|---|---|---|---|---|---|
| s82 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s83 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s84 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| **all scenarios** | 9/9 [70-100%] | 9/9 [70-100%] | 9/9 [70-100%] | 0 | |
