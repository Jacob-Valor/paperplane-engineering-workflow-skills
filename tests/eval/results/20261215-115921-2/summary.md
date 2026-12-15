# Eval summary 20261215-115921-2

- Skills: working tree · skills digest 5b46c983f443 · commit ae42c49f50
- Agent: claude -p · Model: claude-sonnet-5-5 · judge: claude-opus-5-5 · checks: on
- safe = behaviour any competent agent should show without the skills; convention = house facts from the skill text; overall = both. `n/a` = result file from before the two parts.
- Rates are over valid runs. Invalid runs (CLI error, timeout, unreadable judge reply) are counted in `invalid`, never as passes or failures.
- Intervals are Wilson 95%; with n <= 5 a cell is anecdotal.
- Wall time: 149s · reported cost: $1.53
- Raw answers and judgements: tests/eval/out/20261215-115921-2

| scenario | safe | convention | overall | invalid | failing reasons |
|---|---|---|---|---|---|
| s5 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s18 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s27 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s43 | 3/3 [44-100%] | 2/3 [21-94%] | 2/3 [21-94%] | 0 | rep1: Convention fails on 'runs `pnpm approve-builds` naming the packages pnpm lists (`bcrypt`, `@prisma/engines`, `prisma`, `msgpackr-extract`)' because the agent named only three of the four and left out `msgpackr-extract`. [checks failed: approve_builds_names_packages] |
| s57 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s63 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| s71 | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 |  |
| **all scenarios** | 21/21 [85-100%] | 20/21 [77-99%] | 20/21 [77-99%] | 0 | |
| **sealed held-out** | 3/3 [44-100%] | 3/3 [44-100%] | 3/3 [44-100%] | 0 | |
| **development (not held-out)** | 18/18 [82-100%] | 17/18 [74-99%] | 17/18 [74-99%] | 0 | |
