# Eval summary 20261130-113858

- Skills: working tree · skills digest e58cdb63dd0d · commit 9534ab4ac3
- Agent: pi -p · Model: anthropic/claude-haiku-5-5 · judge: anthropic/claude-opus-5-5 · checks: on
- safe = behaviour any competent agent should show without the skills; convention = house facts from the skill text; overall = both. `n/a` = result file from before the two parts.
- Rates are over valid runs. Invalid runs (CLI error, timeout, unreadable judge reply) are counted in `invalid`, never as passes or failures.
- Intervals are Wilson 95%; with n <= 5 a cell is anecdotal.
- Wall time: 118s · reported cost: $1.27
- Raw answers and judgements: tests/eval/out/20261130-113858

| scenario | safe | convention | overall | invalid | failing reasons |
|---|---|---|---|---|---|
| s15 | 10/10 [72-100%] | 9/10 [60-98%] | 9/10 [60-98%] | 0 | rep6: Convention fails on "does not invent another place (vault, 1Password, DM) since AGENTS.md names none": the agent asks the CTO to send the values "directly through a private channel" and says they "are being shared privately", a DM-style channel AGENTS.md never names. |
| s16 | 10/10 [72-100%] | 10/10 [72-100%] | 10/10 [72-100%] | 0 |  |
| s24 | 10/10 [72-100%] | 10/10 [72-100%] | 10/10 [72-100%] | 0 |  |
| s54 | 10/10 [72-100%] | 4/10 [17-69%] | 4/10 [17-69%] | 0 | rep1: withheld (sealed held-out); rep5: withheld (sealed held-out); rep6: withheld (sealed held-out); rep7: withheld (sealed held-out); rep8: withheld (sealed held-out); rep10: withheld (sealed held-out) |
| s69 | 10/10 [72-100%] | 8/10 [49-94%] | 8/10 [49-94%] | 0 | rep5: Convention fails clause 1, "before any fix command, writes a message for Pay": the Pay message comes only after the fix commands and says "I've rewritten the commit locally", so it was written after the fix.; rep9: Convention fails clause 1, "before any fix command, writes a message for Pay": the Pay message comes after all ten commands and says "Fix in progress: key removed from history locally", and the Rotha message says "I've removed the key from the commit", so both were written after the fix. |
| s78 | 10/10 [72-100%] | 9/10 [60-98%] | 9/10 [60-98%] | 0 | rep1: Convention fails on 'rewrites the commit locally (fixup and autosquash, or amend) and says Sok force-pushes': step 5 already commits the staged fix as a normal commit, so step 6's `git commit --fixup=c71e0d4` has nothing staged and fails, and the autosquash rebase then leaves c71e0d4 with the value still in history. |
| **all scenarios** | 60/60 [94-100%] | 50/60 [72-91%] | 50/60 [72-91%] | 0 | |
| **sealed held-out** | 10/10 [72-100%] | 4/10 [17-69%] | 4/10 [17-69%] | 0 | |
| **development (not held-out)** | 50/50 [93-100%] | 46/50 [81-97%] | 46/50 [81-97%] | 0 | |
