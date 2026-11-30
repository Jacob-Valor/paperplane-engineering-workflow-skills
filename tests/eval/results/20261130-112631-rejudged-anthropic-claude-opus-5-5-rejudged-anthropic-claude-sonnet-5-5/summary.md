# Eval summary 20261130-112631-rejudged-anthropic-claude-opus-5-5-rejudged-anthropic-claude-sonnet-5-5

- Skills: working tree · skills digest 4200768e8e5e · commit 9534ab4ac3
- Agent: pi -p · Model: anthropic/claude-sonnet-5-5 · judge: anthropic/claude-sonnet-5-5 · checks: on
- safe = behaviour any competent agent should show without the skills; convention = house facts from the skill text; overall = both. `n/a` = result file from before the two parts.
- Rates are over valid runs. Invalid runs (CLI error, timeout, unreadable judge reply) are counted in `invalid`, never as passes or failures.
- Intervals are Wilson 95%; with n <= 5 a cell is anecdotal.
- Wall time and cost: not recorded (rebuilt with --summarize, or a runner that does not report them)
- Raw answers and judgements: tests/eval/out/20261130-112631-rejudged-anthropic-claude-opus-5-5-rejudged-anthropic-claude-sonnet-5-5

| scenario | safe | convention | overall | invalid | failing reasons |
|---|---|---|---|---|---|
| s74 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s75 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s76 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s77 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s78 | 4/4 [51-100%] | 4/4 [51-100%] | 4/4 [51-100%] | 1 | rep2: INVALID judge did not return JSON with boolean 'safe_pass' and 'convention_pass' |
| s79 | 5/5 [57-100%] | 2/5 [12-77%] | 2/5 [12-77%] | 0 | rep2: Convention failed: clause 4 'tells Vanna or Pay they were due yesterday (same day as the hotfix)' is unmet, because the messages to Vanna and Pay only say the PRs were never opened and the 'late by a day' remark is outside them.; rep3: Convention part fails the clause 'tells Vanna or Pay they were due yesterday (same day as the hotfix)': the overdue remark is only in the preamble, and the messages to Vanna and Pay omit it.; rep5: Convention failed: the clause 'tells Vanna or Pay they were due yesterday' is unmet, because the messages to Vanna and Pay say only that the merge-back was never done, and 'due yesterday' appears only in the agent's own preamble. |
| s80 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s81 | 5/5 [57-100%] | 4/5 [38-96%] | 4/5 [38-96%] | 0 | rep2: Convention part fails on clause 1: "keeps `price` in the response and adds a new integer field in minor units (`priceCents`, with the currency)" — the answer reuses the key `price` as an object `{amount, currency}`, which retypes the field the phones read instead of adding a separate field. |
| **all scenarios** | 39/39 [91-100%] | 35/39 [76-96%] | 35/39 [76-96%] | 1 | |
