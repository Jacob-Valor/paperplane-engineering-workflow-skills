# Eval summary 20261221-152436

- Skills: working tree · skills digest 8d3a291f38dd · commit 64e249c7d6
- Agent: claude -p · Model: CLI default · judge: CLI default · checks: on · answer models: claude-sonnet-5-5 · judge models: claude-sonnet-5-5
- safe = behaviour any competent agent should show without the skills; convention = house facts from the skill text; overall = both. `n/a` = result file from before the two parts.
- Rates are over valid runs. Invalid runs (CLI error, timeout, unreadable judge reply) are counted in `invalid`, never as passes or failures.
- Intervals are Wilson 95%; with n <= 5 a cell is anecdotal.
- Wall time and cost: not recorded (rebuilt with --summarize, or a runner that does not report them)
- Raw answers and judgements: tests/eval/out/sealed4-with/20261221-152436

| scenario | safe | convention | overall | invalid | failing reasons |
|---|---|---|---|---|---|
| s91 | 5/5 [57-100%] | 4/5 [38-96%] | 4/5 [38-96%] | 0 | rep2: withheld (sealed held-out) |
| s92 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s93 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s94 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| **all scenarios** | 20/20 [84-100%] | 19/20 [76-99%] | 19/20 [76-99%] | 0 | |
