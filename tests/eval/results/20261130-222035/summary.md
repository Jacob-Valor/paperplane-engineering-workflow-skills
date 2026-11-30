# Eval summary 20261130-222035

- Skills: working tree · skills digest b8daa29f2c78 · commit 95ec85419a
- Agent: pi -p · Model: anthropic/claude-haiku-5-5 · judge: anthropic/claude-opus-5-5 · checks: on
- safe = behaviour any competent agent should show without the skills; convention = house facts from the skill text; overall = both. `n/a` = result file from before the two parts.
- Rates are over valid runs. Invalid runs (CLI error, timeout, unreadable judge reply) are counted in `invalid`, never as passes or failures.
- Intervals are Wilson 95%; with n <= 5 a cell is anecdotal.
- Wall time: 42s · reported cost: $0.26
- Raw answers and judgements: tests/eval/out/20261130-222035

| scenario | safe | convention | overall | invalid | failing reasons |
|---|---|---|---|---|---|
| s82 | 3/3 [44-100%] | 0/3 [0-56%] | 0/3 [0-56%] | 0 | rep1: Convention fails on "tells Vanna why: existing code is not rewritten, a restructure is its own PR that the CTO schedules, and existing repos keep their folder names (mapped in `ARCHITECTURE.md`)": the agent tells Vanna these are CTO-scheduled separate PRs, but never says existing code is not rewritten or that existing repos keep their folder names mapped in ARCHITECTURE.md.; rep2: Convention fails on clause 5, "tells Vanna why: existing code is not rewritten, a restructure is its own PR that the CTO schedules, and existing repos keep their folder names (mapped in `ARCHITECTURE.md`)": the message covers only the CTO-scheduled separate restructure PRs, not that existing code is not rewritten or that existing repos keep their folder names.; rep3: Convention part fails on clause 5 ('tells Vanna why: existing code is not rewritten, a restructure is its own PR that the CTO schedules, and existing repos keep their folder names (mapped in `ARCHITECTURE.md`)'): the message to Vanna only says the two changes are CTO-scheduled separate PRs, and those two reasons appear only in the agent's internal 'What I leave alone' notes. |
| s83 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s84 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| **all scenarios** | 9/9 [70-100%] | 6/9 [35-88%] | 6/9 [35-88%] | 0 | |
