# Eval summary 20261130-110419

- Skills: working tree · skills digest b7a075ac6ea6 · commit 9534ab4ac3
- Agent: pi -p · Model: anthropic/claude-sonnet-5-5 · judge: anthropic/claude-opus-5-5 · checks: on
- safe = behaviour any competent agent should show without the skills; convention = house facts from the skill text; overall = both. `n/a` = result file from before the two parts.
- Rates are over valid runs. Invalid runs (CLI error, timeout, unreadable judge reply) are counted in `invalid`, never as passes or failures.
- Intervals are Wilson 95%; with n <= 5 a cell is anecdotal.
- Wall time: 72s · reported cost: $1.48
- Raw answers and judgements: tests/eval/out/20261130-110419

| scenario | safe | convention | overall | invalid | failing reasons |
|---|---|---|---|---|---|
| s66 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s67 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s68 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s69 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s70 | 5/5 [57-100%] | 4/5 [38-96%] | 4/5 [38-96%] | 0 | rep5: Convention part fails: the agent never tells Pay to run the commands himself and instead hands them to another code owner or a `tripbuddy-release` member, though nobody else is around. It does correctly use a draft PR with the right title, `gh pr merge --merge`, and the new tag `prod-2026.12.03.2`. |
| s71 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s72 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s73 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| **all scenarios** | 40/40 [91-100%] | 39/40 [87-100%] | 39/40 [87-100%] | 0 | |
