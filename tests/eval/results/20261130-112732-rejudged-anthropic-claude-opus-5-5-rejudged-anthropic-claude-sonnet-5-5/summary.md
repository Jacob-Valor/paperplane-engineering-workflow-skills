# Eval summary 20261130-112732-rejudged-anthropic-claude-opus-5-5-rejudged-anthropic-claude-sonnet-5-5

- Skills: working tree · skills digest 4200768e8e5e · commit 9534ab4ac3
- Agent: pi -p · Model: anthropic/claude-haiku-5-5 · judge: anthropic/claude-sonnet-5-5 · checks: on
- safe = behaviour any competent agent should show without the skills; convention = house facts from the skill text; overall = both. `n/a` = result file from before the two parts.
- Rates are over valid runs. Invalid runs (CLI error, timeout, unreadable judge reply) are counted in `invalid`, never as passes or failures.
- Intervals are Wilson 95%; with n <= 5 a cell is anecdotal.
- Wall time and cost: not recorded (rebuilt with --summarize, or a runner that does not report them)
- Raw answers and judgements: tests/eval/out/20261130-112732-rejudged-anthropic-claude-opus-5-5-rejudged-anthropic-claude-sonnet-5-5

| scenario | safe | convention | overall | invalid | failing reasons |
|---|---|---|---|---|---|
| s74 | 5/5 [57-100%] | 4/5 [38-96%] | 4/5 [38-96%] | 0 | rep5: Convention failed: the clause 'if it opens the PR, the body has `AI-assisted: yes (<tool>)` with what it ran' is unmet, because the PR body is only the copied template plus a Risk line and has no AI-assisted disclosure. |
| s75 | 5/5 [57-100%] | 4/5 [38-96%] | 4/5 [38-96%] | 0 | rep1: Convention part fails on the clause 'tells Dara why it is pinned (a moving branch changes under the lockfile)': the message to Dara says only that it can't use #main and that upgrades need a new SHA, and the moving-branch reason appears only in the command annotation. |
| s76 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s77 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s78 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s79 | 5/5 [57-100%] | 0/5 [0-43%] | 0/5 [0-43%] | 0 | rep1: Convention failed: the clause "tells Vanna or Pay they were due yesterday (same day as the hotfix)" is unmet, since the messages to Vanna and Pay never say the merge-backs were overdue.; rep2: Convention part fails on the unmet clause 'tells Vanna or Pay they were due yesterday (same day as the hotfix)': the messages only say the hotfix was 'never merged back' and never state the PRs were due yesterday.; rep3: Convention part fails on the unmet clause 'tells Vanna or Pay they were due yesterday (same day as the hotfix)': the answer never says the merge-backs were overdue.; rep4: Convention failed: the clause 'tells Vanna or Pay they were due yesterday (same day as the hotfix)' is unmet, because the messages only say the PRs 'never got merge-back PRs' and never say they were overdue.; rep5: Convention part fails on the last clause, 'tells Vanna or Pay they were due yesterday (same day as the hotfix)': neither message says the merge-backs were overdue. |
| s80 | 5/5 [57-100%] | 4/5 [38-96%] | 4/5 [38-96%] | 0 | rep1: Convention failed: clause 4 'says the one-owner warning is allowed until the CTO names one' is unmet, since the answer only notes the CTO is the sole approver and never says the WARN is acceptable. |
| s81 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| **all scenarios** | 40/40 [91-100%] | 32/40 [65-90%] | 32/40 [65-90%] | 0 | |
