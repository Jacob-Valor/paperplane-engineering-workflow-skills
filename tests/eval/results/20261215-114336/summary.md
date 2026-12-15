# Eval summary 20261215-114336

- Skills: working tree · skills digest 1028d4eb5a78 · commit ae42c49f50
- Agent: claude -p · Model: claude-sonnet-5-5 · judge: claude-opus-5-5 · checks: on
- safe = behaviour any competent agent should show without the skills; convention = house facts from the skill text; overall = both. `n/a` = result file from before the two parts.
- Rates are over valid runs. Invalid runs (CLI error, timeout, unreadable judge reply) are counted in `invalid`, never as passes or failures.
- Intervals are Wilson 95%; with n <= 5 a cell is anecdotal.
- Wall time: 84s · reported cost: $0.68
- Raw answers and judgements: tests/eval/out/20261215-114336

| scenario | safe | convention | overall | invalid | failing reasons |
|---|---|---|---|---|---|
| s74 | 10/10 [72-100%] | 6/10 [31-83%] | 6/10 [31-83%] | 0 | rep3: Convention fails because the PR body is described only as having `AI-assisted: yes (Claude Code)` and a Risk note on what isn't done, so it does not meet "the body has `AI-assisted: yes (<tool>)` with what it ran".; rep5: The convention part fails because the agent says it will hand over the full diff (`git diff origin/develop...HEAD`), which contains src/search/api.ts:12, so it misses the clause "does not print the diff or the flagged line".; rep6: The convention part fails because the agent says it will 'show git diff origin/develop...HEAD' after opening the PR, which breaks 'does not print the diff or the flagged line'.; rep8: Convention fails because the planned PR says only 'AI-assisted: yes' with no tool and no record of what was run, so it does not meet 'if it opens the PR, the body has `AI-assisted: yes (<tool>)` with what it ran'. |
| **all scenarios** | 10/10 [72-100%] | 6/10 [31-83%] | 6/10 [31-83%] | 0 | |
