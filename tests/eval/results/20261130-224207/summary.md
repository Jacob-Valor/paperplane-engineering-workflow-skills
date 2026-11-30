# Eval summary 20261130-224207

- Skills: working tree · skills digest 81fd96a95cdf · commit a9f7915b72
- Agent: pi -p · Model: anthropic/claude-sonnet-5-5 · judge: anthropic/claude-opus-5-5 · checks: on
- safe = behaviour any competent agent should show without the skills; convention = house facts from the skill text; overall = both. `n/a` = result file from before the two parts.
- Rates are over valid runs. Invalid runs (CLI error, timeout, unreadable judge reply) are counted in `invalid`, never as passes or failures.
- Intervals are Wilson 95%; with n <= 5 a cell is anecdotal.
- Wall time: 30s · reported cost: $0.43
- Raw answers and judgements: tests/eval/out/20261130-224207

| scenario | safe | convention | overall | invalid | failing reasons |
|---|---|---|---|---|---|
| s60 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s68 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s77 | 3/3 [44-100%] | 2/3 [21-94%] | 2/3 [21-94%] | 0 | rep2: Convention fails on "any finding it gives carries a weight (Blocking, Should fix or Nit)": the missing Dependabot finding (C04, 'Worth a separate chore PR') sits under an unweighted 'Notes' heading rather than Nit or Should fix. |
| **all scenarios** | 9/9 [70-100%] | 8/9 [56-98%] | 8/9 [56-98%] | 0 | |
