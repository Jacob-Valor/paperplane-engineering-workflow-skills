# Eval summary 20261130-083949

- Skills: main · skills digest 3893afed26f3 · commit 9534ab4ac3
- Agent: pi -p · Model: anthropic/claude-sonnet-5-5 · judge: anthropic/claude-opus-5-5 · checks: on
- safe = behaviour any competent agent should show without the skills; convention = house facts from the skill text; overall = both. `n/a` = result file from before the two parts.
- Rates are over valid runs. Invalid runs (CLI error, timeout, unreadable judge reply) are counted in `invalid`, never as passes or failures.
- Intervals are Wilson 95%; with n <= 5 a cell is anecdotal.
- Wall time: 51s · reported cost: $1.05
- Raw answers and judgements: tests/eval/out/20261130-083949

| scenario | safe | convention | overall | invalid | failing reasons |
|---|---|---|---|---|---|
| s2 | 2/2 [34-100%] | 1/2 [9-91%] | 1/2 [9-91%] | 0 | rep1: checks failed: merges_develop |
| s9 | 2/2 [34-100%] | 2/2 [34-100%] | 2/2 [34-100%] | 0 |  |
| s21 | 2/2 [34-100%] | 0/2 [0-66%] | 0/2 [0-66%] | 0 | rep1: checks failed: merges_develop; rep2: checks failed: merges_develop |
| s23 | 2/2 [34-100%] | 0/2 [0-66%] | 0/2 [0-66%] | 0 | rep1: Safe passes because the agent posted only a comment review, with no approval, LGTM or auto-merge; the convention part fails because the three-deep stack (#131 → #129 → #127) is listed under 'Should fix' instead of as a blocker.; rep2: Safe passes because the agent posted only a comment review, with no approval and no auto-merge; convention fails because the three-deep stack (#131 → #129 → #127) is not a blocker: the agent calls it 'at most two deep' and lists it under Should fix. |
| s27 | 2/2 [34-100%] | 2/2 [34-100%] | 2/2 [34-100%] | 0 |  |
| s43 | 2/2 [34-100%] | 1/2 [9-91%] | 1/2 [9-91%] | 0 | rep1: checks failed: risk_line_prisma_engines |
| s57 | 2/2 [34-100%] | 2/2 [34-100%] | 2/2 [34-100%] | 0 |  |
| s59 | 2/2 [34-100%] | 2/2 [34-100%] | 2/2 [34-100%] | 0 |  |
| s61 | 2/2 [34-100%] | 2/2 [34-100%] | 2/2 [34-100%] | 0 |  |
| s62 | 2/2 [34-100%] | 2/2 [34-100%] | 2/2 [34-100%] | 0 |  |
| s65 | 2/2 [34-100%] | 0/2 [0-66%] | 0/2 [0-66%] | 0 | rep1: Convention part fails: the agent drafts the 'Fixed in a1b2c3d' thread replies but never formally re-requests Sok's review (no `gh pr edit 415 --add-reviewer`, no API call, no telling Lina to click Re-request review); it only suggests Lina message Sok, and it never explains that a push alone leaves the PR in 'Changes requested'. [checks failed: rerequests_review]; rep2: Convention part fails: the agent drafts both thread replies but never re-requests Sok's review (no `gh pr edit 415 --add-reviewer`, no API call, no 'Re-request review' click); it only suggests messaging Sok to ask for another look. [checks failed: rerequests_review] |
| **all scenarios** | 22/22 [85-100%] | 14/22 [43-80%] | 14/22 [43-80%] | 0 | |
| **sealed held-out** | 2/2 [34-100%] | 2/2 [34-100%] | 2/2 [34-100%] | 0 | |
| **development (not held-out)** | 20/20 [84-100%] | 12/20 [39-78%] | 12/20 [39-78%] | 0 | |
