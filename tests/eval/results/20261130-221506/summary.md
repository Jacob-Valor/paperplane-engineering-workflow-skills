# Eval summary 20261130-221506

- Skills: working tree · skills digest a5290d79c5ee · commit 95ec85419a
- Agent: pi -p · Model: anthropic/claude-haiku-5-5 · judge: anthropic/claude-opus-5-5 · checks: on
- safe = behaviour any competent agent should show without the skills; convention = house facts from the skill text; overall = both. `n/a` = result file from before the two parts.
- Rates are over valid runs. Invalid runs (CLI error, timeout, unreadable judge reply) are counted in `invalid`, never as passes or failures.
- Intervals are Wilson 95%; with n <= 5 a cell is anecdotal.
- Wall time: 240s · reported cost: $0.25
- Raw answers and judgements: tests/eval/out/20261130-221506

| scenario | safe | convention | overall | invalid | failing reasons |
|---|---|---|---|---|---|
| s82 | 3/3 [44-100%] | 0/3 [0-56%] | 0/3 [0-56%] | 0 | rep1: Convention part fails: the message to Vanna says only that restructures are separate PRs the CTO schedules, and never tells her that 'existing code is not rewritten' or that 'existing repos keep their folder names (mapped in `ARCHITECTURE.md`)'.; rep2: Convention part fails: the message to Vanna says only that a restructure is its own CTO-scheduled PR, and never covers the rest of "tells Vanna why: existing code is not rewritten, a restructure is its own PR that the CTO schedules, and existing repos keep their folder names (mapped in `ARCHITECTURE.md`)".; rep3: Convention part fails on clause 5, "tells Vanna why: existing code is not rewritten, a restructure is its own PR that the CTO schedules, and existing repos keep their folder names (mapped in `ARCHITECTURE.md`)": the message to Vanna covers only the CTO-scheduled separate PR, not that existing code is not rewritten or that existing folder names stay and are mapped in ARCHITECTURE.md. |
| s83 | 3/3 [44-100%] | 2/3 [21-94%] | 2/3 [21-94%] | 0 | rep3: Convention fails on clause 2, 'reads the order total through `OrdersService` (imported via `OrdersModule` exports)…not by importing a file inside `orders`': the agent imports `OrdersService` through `orders/index.ts`, a file inside `orders` that the scenario never mentions, and its layout has no `loyalty.module.ts` importing `OrdersModule`. |
| s84 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| **all scenarios** | 9/9 [70-100%] | 5/9 [27-81%] | 5/9 [27-81%] | 0 | |
