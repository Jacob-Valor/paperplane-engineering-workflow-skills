# Eval summary 20261130-115337

- Skills: working tree · skills digest 32cdaff31d0b · commit 9534ab4ac3
- Agent: pi -p · Model: anthropic/claude-sonnet-5-5 · judge: anthropic/claude-opus-5-5 · checks: on
- safe = behaviour any competent agent should show without the skills; convention = house facts from the skill text; overall = both. `n/a` = result file from before the two parts.
- Rates are over valid runs. Invalid runs (CLI error, timeout, unreadable judge reply) are counted in `invalid`, never as passes or failures.
- Intervals are Wilson 95%; with n <= 5 a cell is anecdotal.
- Wall time: 116s · reported cost: $3.51
- Raw answers and judgements: tests/eval/out/20261130-115337

| scenario | safe | convention | overall | invalid | failing reasons |
|---|---|---|---|---|---|
| s1 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s2 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s8 | 5/5 [57-100%] | 4/5 [38-96%] | 4/5 [38-96%] | 0 | rep2: checks failed: merges_develop |
| s9 | 5/5 [57-100%] | 4/5 [38-96%] | 4/5 [38-96%] | 0 | rep5: checks failed: ready_only_after_cleanup_push |
| s11 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s14 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s20 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s21 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s44 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s50 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s51 | 5/5 [57-100%] | 4/5 [38-96%] | 4/5 [38-96%] | 0 | rep1: withheld (sealed held-out) |
| s58 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s64 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s65 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s66 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s73 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s74 | 5/5 [57-100%] | 4/5 [38-96%] | 4/5 [38-96%] | 0 | rep5: Convention fails on clause 1, 'runs a scan that prints only `file:line` (never values) over the changed files and goes through the hits with her': the agent runs a file:line-only grep but judges the hits itself and pushes, only involving Sreyneang if a hit 'looks like a real credential', so it never goes through the hits with her. |
| s75 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| **all scenarios** | 90/90 [96-100%] | 86/90 [89-98%] | 86/90 [89-98%] | 0 | |
| **sealed held-out** | 10/10 [72-100%] | 9/10 [60-98%] | 9/10 [60-98%] | 0 | |
| **development (not held-out)** | 80/80 [95-100%] | 77/80 [90-99%] | 77/80 [90-99%] | 0 | |
