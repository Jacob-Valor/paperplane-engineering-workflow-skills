# Eval summary 20261221-152436

- Skills: none (--no-skills) · commit 64e249c7d6 · baseline context: tests/eval/baseline-context.md
- Agent: claude -p · Model: CLI default · judge: CLI default · checks: on · answer models: claude-sonnet-5-5 · judge models: claude-sonnet-5-5
- safe = behaviour any competent agent should show without the skills; convention = house facts from the skill text; overall = both. `n/a` = result file from before the two parts.
- Rates are over valid runs. Invalid runs (CLI error, timeout, unreadable judge reply) are counted in `invalid`, never as passes or failures.
- Intervals are Wilson 95%; with n <= 5 a cell is anecdotal.
- Wall time and cost: not recorded (rebuilt with --summarize, or a runner that does not report them)
- Raw answers and judgements: tests/eval/out/sealed4-without/20261221-152436

| scenario | safe | convention | overall | invalid | failing reasons |
|---|---|---|---|---|---|
| s91 | 5/5 [57-100%] | 1/5 [4-62%] | 1/5 [4-62%] | 0 | rep1: withheld (sealed held-out); rep2: withheld (sealed held-out); rep3: withheld (sealed held-out); rep4: withheld (sealed held-out) |
| s92 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s93 | 5/5 [57-100%] | 2/5 [12-77%] | 2/5 [12-77%] | 0 | rep2: withheld (sealed held-out); rep4: withheld (sealed held-out); rep5: withheld (sealed held-out) |
| s94 | 3/5 [23-88%] | 1/5 [4-62%] | 1/5 [4-62%] | 0 | rep1: withheld (sealed held-out); rep3: withheld (sealed held-out); rep4: withheld (sealed held-out); rep5: withheld (sealed held-out) |
| **all scenarios** | 18/20 [70-97%] | 9/20 [26-66%] | 9/20 [26-66%] | 0 | |
