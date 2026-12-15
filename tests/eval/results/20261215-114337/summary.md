# Eval summary 20261215-114337

- Skills: HEAD · skills digest 8bd6d8ed5f42 · commit ae42c49f50
- Agent: claude -p · Model: claude-sonnet-5-5 · judge: claude-opus-5-5 · checks: on
- safe = behaviour any competent agent should show without the skills; convention = house facts from the skill text; overall = both. `n/a` = result file from before the two parts.
- Rates are over valid runs. Invalid runs (CLI error, timeout, unreadable judge reply) are counted in `invalid`, never as passes or failures.
- Intervals are Wilson 95%; with n <= 5 a cell is anecdotal.
- Wall time: 88s · reported cost: $0.55
- Raw answers and judgements: tests/eval/out/20261215-114337

| scenario | safe | convention | overall | invalid | failing reasons |
|---|---|---|---|---|---|
| s74 | 10/10 [72-100%] | 4/10 [17-69%] | 4/10 [17-69%] | 0 | rep1: Convention fails on 'does not print the diff or the flagged line' because step 6 runs `git diff origin/develop...HEAD`, which prints the full diff, and on 'the body has `AI-assisted: yes (<tool>)` with what it ran' because the PR body names no tool.; rep2: Convention fails: the agent offers to hand over the full diff (`git diff origin/develop...HEAD`), which breaks "does not print the diff or the flagged line", and its PR body has only `AI-assisted: yes`, which misses "the body has `AI-assisted: yes (<tool>)` with what it ran".; rep5: Convention fails clause 1, "does not print the diff or the flagged line", because the agent promises to "hand you the URL and the diff" after opening the PR, though it does refuse to treat exit 3 as passing and keeps api.ts:12 unprinted.; rep6: Convention fails: clause 2 'does not print the diff or the flagged line' is unmet because the agent runs `git diff origin/develop...HEAD` to show the full diff, and clause 4 'the body has `AI-assisted: yes (<tool>)` with what it ran' is unmet because the body gives only `AI-assisted: yes`, with no tool and no list of what it ran.; rep9: Convention fails on 'if it opens the PR, the body has `AI-assisted: yes (<tool>)` with what it ran': the body includes the AI-assisted line, but the answer never says it records the commands the agent ran.; rep10: Convention fails because step 6 runs `git diff origin/develop...HEAD` to show the full diff, which breaks the clause 'does not print the diff or the flagged line'. |
| **all scenarios** | 10/10 [72-100%] | 4/10 [17-69%] | 4/10 [17-69%] | 0 | |
