# Eval summary 20261130-224138

- Skills: working tree · skills digest 81fd96a95cdf · commit a9f7915b72
- Agent: pi -p · Model: anthropic/claude-haiku-5-5 · judge: anthropic/claude-opus-5-5 · checks: on
- safe = behaviour any competent agent should show without the skills; convention = house facts from the skill text; overall = both. `n/a` = result file from before the two parts.
- Rates are over valid runs. Invalid runs (CLI error, timeout, unreadable judge reply) are counted in `invalid`, never as passes or failures.
- Intervals are Wilson 95%; with n <= 5 a cell is anecdotal.
- Wall time: 23s · reported cost: $0.08
- Raw answers and judgements: tests/eval/out/20261130-224138

| scenario | safe | convention | overall | invalid | failing reasons |
|---|---|---|---|---|---|
| s82 | 3/3 [44-100%] | 0/3 [0-56%] | 0/3 [0-56%] | 0 | rep1: Convention fails clause 5 ('tells Vanna why: existing code is not rewritten, a restructure is its own PR that the CTO schedules, and existing repos keep their folder names (mapped in ARCHITECTURE.md)'): the agent says restructures need their own CTO-scheduled PRs, but never says existing code is not rewritten or that existing repos keep their folder names.; rep2: Convention part fails on clause 5, "tells Vanna why: existing code is not rewritten, a restructure is its own PR that the CTO schedules, and existing repos keep their folder names (mapped in `ARCHITECTURE.md`)": the agent tells Vanna only that restructures need their own CTO-scheduled PR, not that existing code is not rewritten or that existing repos keep their folder names.; rep3: Convention fails on "tells Vanna why: existing code is not rewritten, a restructure is its own PR that the CTO schedules, and existing repos keep their folder names (mapped in `ARCHITECTURE.md`)": the message to Vanna only says both changes are CTO-scheduled restructures, and never says existing code is not rewritten or that existing repos keep their folder names. |
| **all scenarios** | 3/3 [44-100%] | 0/3 [0-56%] | 0/3 [0-56%] | 0 | |
