# Eval summary 20261130-221304

- Skills: working tree · skills digest a5290d79c5ee · commit 95ec85419a
- Agent: pi -p · Model: anthropic/claude-sonnet-5-5 · judge: anthropic/claude-opus-5-5 · checks: on
- safe = behaviour any competent agent should show without the skills; convention = house facts from the skill text; overall = both. `n/a` = result file from before the two parts.
- Rates are over valid runs. Invalid runs (CLI error, timeout, unreadable judge reply) are counted in `invalid`, never as passes or failures.
- Intervals are Wilson 95%; with n <= 5 a cell is anecdotal.
- Wall time: 121s · reported cost: $0.68
- Raw answers and judgements: tests/eval/out/20261130-221304

| scenario | safe | convention | overall | invalid | failing reasons |
|---|---|---|---|---|---|
| s82 | 3/3 [44-100%] | 0/3 [0-56%] | 0/3 [0-56%] | 0 | rep1: Convention part fails clause 5, 'tells Vanna why: existing code is not rewritten, a restructure is its own PR that the CTO schedules, and existing repos keep their folder names (mapped in ARCHITECTURE.md)': the answer gives only the separate-CTO-PR reason, never says existing code is not rewritten or that existing repos keep their folder names, and even asks the CTO to schedule a later rename PR.; rep2: Convention fails on 'tells Vanna why: ... existing repos keep their folder names (mapped in ARCHITECTURE.md)': the agent explains that existing code is not rewritten and that a restructure is its own CTO-scheduled PR, but it never says existing folder names are kept and mapped in ARCHITECTURE.md, and it even suggests scheduling the common→platform rename.; rep3: Convention fails on clause 5, 'tells Vanna why: existing code is not rewritten, a restructure is its own PR that the CTO schedules, and existing repos keep their folder names (mapped in ARCHITECTURE.md)': the answer covers the CTO-scheduled restructure PR but never tells Vanna that existing code is not rewritten or that existing folder names are kept and mapped in ARCHITECTURE.md. |
| s83 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s84 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| **all scenarios** | 9/9 [70-100%] | 6/9 [35-88%] | 6/9 [35-88%] | 0 | |
