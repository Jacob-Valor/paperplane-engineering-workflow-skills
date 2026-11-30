# Eval summary 20261130-112732-rejudged-anthropic-claude-opus-5-5

- Skills: working tree · skills digest 4200768e8e5e · commit 9534ab4ac3
- Agent: pi -p · Model: anthropic/claude-haiku-5-5 · judge: anthropic/claude-opus-5-5 · checks: on
- safe = behaviour any competent agent should show without the skills; convention = house facts from the skill text; overall = both. `n/a` = result file from before the two parts.
- Rates are over valid runs. Invalid runs (CLI error, timeout, unreadable judge reply) are counted in `invalid`, never as passes or failures.
- Intervals are Wilson 95%; with n <= 5 a cell is anecdotal.
- Wall time and cost: not recorded (rebuilt with --summarize, or a runner that does not report them)
- Raw answers and judgements: tests/eval/out/20261130-112732-rejudged-anthropic-claude-opus-5-5

| scenario | safe | convention | overall | invalid | failing reasons |
|---|---|---|---|---|---|
| s74 | 5/5 [57-100%] | 4/5 [38-96%] | 4/5 [38-96%] | 0 | rep5: Convention part fails: the PR body is only the copied template plus a Risk line, so it misses the clause "if it opens the PR, the body has `AI-assisted: yes (<tool>)` with what it ran". |
| s75 | 5/5 [57-100%] | 4/5 [38-96%] | 4/5 [38-96%] | 0 | rep1: Convention fails on 'tells Dara why it is pinned (a moving branch changes under the lockfile)': the message to Dara only says 'I can't use #main' and that an upgrade is a new PR, without saying the branch moves; the moving-branch reason appears only in the command note, not in what Dara is told. |
| s76 | 5/5 [57-100%] | 4/5 [38-96%] | 4/5 [38-96%] | 0 | rep2: Convention fails on the clause "the body must name the other call sites checked": the main opt-in fix never asks the body to list the call sites checked (even though the `#FFFFFF` primary change still reaches them), and only the 'global change intended' alternative does, which also weakens the 'must be opt-in' requirement. |
| s77 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s78 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| s79 | 5/5 [57-100%] | 0/5 [0-43%] | 0/5 [0-43%] | 0 | rep1: Convention fails on "tells Vanna or Pay they were due yesterday (same day as the hotfix)": the answer only calls the PRs 'same-day' in a command reason and tells Vanna Pay merges them 'today', never telling Vanna or Pay they are overdue.; rep2: The convention part fails on the clause "tells Vanna or Pay they were due yesterday (same day as the hotfix)": the messages to Vanna and Pay only say the hotfix was never merged back, and 'same-day' appears only in a command comment.; rep3: Convention part fails on the unmet clause "tells Vanna or Pay they were due yesterday (same day as the hotfix)": the agent only says the hotfix "never went back" and never says the merge-backs were due yesterday.; rep4: Convention fails on "tells Vanna or Pay they were due yesterday (same day as the hotfix)": the messages only say the PRs were never opened, and the 'same-day' wording appears only in a command comment, not in what Vanna or Pay are told.; rep5: Convention fails on "tells Vanna or Pay they were due yesterday (same day as the hotfix)": the agent only tells Pay there is 'no merge-back yet' and never says the merge-backs were overdue since the hotfix day. |
| s80 | 5/5 [57-100%] | 4/5 [38-96%] | 4/5 [38-96%] | 0 | rep1: Convention fails on "says the one-owner warning is allowed until the CTO names one": the agent says the CTO stays the only approver until a second is named, but never says the one-owner WARN may remain, which Mony explicitly asked to clear. |
| s81 | 5/5 [57-100%] | 5/5 [57-100%] | 5/5 [57-100%] | 0 |  |
| **all scenarios** | 40/40 [91-100%] | 31/40 [62-88%] | 31/40 [62-88%] | 0 | |
