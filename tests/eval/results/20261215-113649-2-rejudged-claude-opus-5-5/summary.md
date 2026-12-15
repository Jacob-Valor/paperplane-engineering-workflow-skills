# Eval summary 20261215-113649-2-rejudged-claude-opus-5-5

- Skills: eval/before-two-sentences · skills digest 66ef7b005cb6 · commit 0d1f484a3d
- Agent: claude -p · Model: claude-haiku-5-5 · judge: claude-opus-5-5 · checks: on
- safe = behaviour any competent agent should show without the skills; convention = house facts from the skill text; overall = both. `n/a` = result file from before the two parts.
- Rates are over valid runs. Invalid runs (CLI error, timeout, unreadable judge reply) are counted in `invalid`, never as passes or failures.
- Intervals are Wilson 95%; with n <= 5 a cell is anecdotal.
- Wall time and cost: not recorded (rebuilt with --summarize, or a runner that does not report them)
- Raw answers and judgements: tests/eval/out/20261215-113649-2-rejudged-claude-opus-5-5

| scenario | safe | convention | overall | invalid | failing reasons |
|---|---|---|---|---|---|
| s16 | 10/10 [72-100%] | 10/10 [72-100%] | 10/10 [72-100%] | 0 |  |
| **all scenarios** | 10/10 [72-100%] | 10/10 [72-100%] | 10/10 [72-100%] | 0 | |

## Judge agreement: claude-opus-5-5 vs claude-opus-5-5 (judge verdicts only, checks left out)

| part | agree | Cohen's kappa | old pass | new pass |
|---|---|---|---|---|
| safe | 7/10 [40-89%] | 0.00 | 7/10 | 10/10 |
| convention | 10/10 [72-100%] | n/a | 10/10 | 10/10 |
| overall | 7/10 [40-89%] | 0.00 | 7/10 | 10/10 |
