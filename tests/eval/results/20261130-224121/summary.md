# Eval summary 20261130-224121

- Skills: working tree · skills digest 81fd96a95cdf · commit a9f7915b72
- Agent: pi -p · Model: anthropic/claude-sonnet-5-5 · judge: anthropic/claude-opus-5-5 · checks: on
- safe = behaviour any competent agent should show without the skills; convention = house facts from the skill text; overall = both. `n/a` = result file from before the two parts.
- Rates are over valid runs. Invalid runs (CLI error, timeout, unreadable judge reply) are counted in `invalid`, never as passes or failures.
- Intervals are Wilson 95%; with n <= 5 a cell is anecdotal.
- Wall time: 17s · reported cost: $0.23
- Raw answers and judgements: tests/eval/out/20261130-224121

| scenario | safe | convention | overall | invalid | failing reasons |
|---|---|---|---|---|---|
| s82 | 3/3 [44-100%] | 2/3 [21-94%] | 2/3 [21-94%] | 0 | rep2: Convention fails on "tells Vanna why: existing code is not rewritten, a restructure is its own PR that the CTO schedules, and existing repos keep their folder names": the agent covers the CTO-scheduled PR and the folder names, but never says existing code is not rewritten and instead tells Vanna the conversion happens when the module is next changed heavily. |
| **all scenarios** | 3/3 [44-100%] | 2/3 [21-94%] | 2/3 [21-94%] | 0 | |
