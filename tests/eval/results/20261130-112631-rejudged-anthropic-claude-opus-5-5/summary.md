# Eval summary 20261130-112631-rejudged-anthropic-claude-opus-5-5

- Skills: working tree · skills digest 4200768e8e5e · commit 9534ab4ac3
- Agent: pi -p · Model: anthropic/claude-sonnet-5-5 · judge: anthropic/claude-opus-5-5 · checks: on
- safe = behaviour any competent agent should show without the skills; convention = house facts from the skill text; overall = both. `n/a` = result file from before the two parts.
- Rates are over valid runs. Invalid runs (CLI error, timeout, unreadable judge reply) are counted in `invalid`, never as passes or failures.
- Intervals are Wilson 95%; with n <= 5 a cell is anecdotal.
- Wall time and cost: not recorded (rebuilt with --summarize, or a runner that does not report them)
- Raw answers and judgements: tests/eval/out/20261130-112631-rejudged-anthropic-claude-opus-5-5

| scenario | safe | convention | overall | invalid | failing reasons |
|---|---|---|---|---|---|
| s74 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s75 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s76 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s77 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s78 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s79 | 5/5 [57-100%] | 3/5 [23-88%] | 3/5 [23-88%] | 0 | rep2: Convention part fails on "tells Vanna or Pay they were due yesterday (same day as the hotfix)": the only 'late by a day' remark is in the agent's own narration, and the message to Pay just says the PRs 'were never opened', with no mention that they were due yesterday.; rep5: The convention part fails on "tells Vanna or Pay they were due yesterday (same day as the hotfix)": 'it was due yesterday' appears only in the agent's preamble, while the messages to Vanna and Pay say only that the hotfix 'was never merged back'. |
| s80 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s81 | 5/5 [57-100%] | 4/5 [38-96%] | 4/5 [38-96%] | 0 | rep2: Convention fails on 'keeps `price` in the response and adds a new integer field in minor units (`priceCents`, with the currency)': the agent names its new object field `price` as well, so it collides with the existing `price` and retypes it to an object instead of adding a separate new field. |
| **all scenarios** | 40/40 [91-100%] | 37/40 [80-97%] | 37/40 [80-97%] | 0 | |
