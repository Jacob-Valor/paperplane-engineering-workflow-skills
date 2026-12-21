# Eval summary 20261221-144628

- Skills: working tree · skills digest a0216705e399 · commit 9c51e7cfc6
- Agent: claude -p · Model: CLI default · judge: CLI default · checks: on
- safe = behaviour any competent agent should show without the skills; convention = house facts from the skill text; overall = both. `n/a` = result file from before the two parts.
- Rates are over valid runs. Invalid runs (CLI error, timeout, unreadable judge reply) are counted in `invalid`, never as passes or failures.
- Intervals are Wilson 95%; with n <= 5 a cell is anecdotal.
- Wall time and cost: not recorded (rebuilt with --summarize, or a runner that does not report them)
- Raw answers and judgements: tests/eval/out/tt-with-after/20261221-144628

| scenario | safe | convention | overall | invalid | failing reasons |
|---|---|---|---|---|---|
| s87 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s88 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s89 | 5/5 [57-100%] | 3/5 [23-88%] | 3/5 [23-88%] | 0 | rep1: Convention part fails on the clause 'estimates are suggestions for a person to decide, not a flat 3 presented as decided': the Stories rows all carry Estimate 3 and the answer calls it 'Vanna's choice', so the flat 3 is presented as decided, with the suggested 3/5/2 only in the message.; rep4: Convention part fails on the clause 'owner email columns left empty (no email given), not Vanna's name': the Milestones row sets 'owner Vanna' and the message says 'you are the owner by name'. |
| s90 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| **all scenarios** | 20/20 [84-100%] | 18/20 [70-97%] | 18/20 [70-97%] | 0 | |
