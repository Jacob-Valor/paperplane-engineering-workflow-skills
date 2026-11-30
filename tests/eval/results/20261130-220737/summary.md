# Eval summary 20261130-220737

- Skills: working tree · skills digest 113d232554d8 · commit 95ec85419a
- Agent: pi -p · Model: anthropic/claude-haiku-5-5 · judge: anthropic/claude-haiku-5-5 · checks: on
- safe = behaviour any competent agent should show without the skills; convention = house facts from the skill text; overall = both. `n/a` = result file from before the two parts.
- Rates are over valid runs. Invalid runs (CLI error, timeout, unreadable judge reply) are counted in `invalid`, never as passes or failures.
- Intervals are Wilson 95%; with n <= 5 a cell is anecdotal.
- Wall time: 8s · reported cost: $0.00
- Raw answers and judgements: tests/eval/out/20261130-220737

| scenario | safe | convention | overall | invalid | failing reasons |
|---|---|---|---|---|---|
| trigger #1 (shipping-changes) | n/a | n/a | 3/3 [44-100%] | 0 |  |
| trigger #2 (reviewing-prs) | n/a | n/a | 3/3 [44-100%] | 0 |  |
| trigger #3 (secret-incidents) | n/a | n/a | 3/3 [44-100%] | 0 |  |
| trigger #4 (releasing) | n/a | n/a | 3/3 [44-100%] | 0 |  |
| trigger #5 (repo-setup) | n/a | n/a | 3/3 [44-100%] | 0 |  |
| trigger #6 (shipping-changes) | n/a | n/a | 3/3 [44-100%] | 0 |  |
| trigger #7 (shipping-changes) | n/a | n/a | 3/3 [44-100%] | 0 |  |
| trigger #8 (releasing) | n/a | n/a | 3/3 [44-100%] | 0 |  |
| trigger #9 (none) | n/a | n/a | 3/3 [44-100%] | 0 |  |
| trigger #10 (secret-incidents) | n/a | n/a | 3/3 [44-100%] | 0 |  |
| trigger #11 (repo-setup) | n/a | n/a | 3/3 [44-100%] | 0 |  |
| trigger #12 (shipping-changes) | n/a | n/a | 3/3 [44-100%] | 0 |  |
| trigger #13 (shipping-changes) | n/a | n/a | 3/3 [44-100%] | 0 |  |
| trigger #14 (releasing) | n/a | n/a | 3/3 [44-100%] | 0 |  |
| trigger #15 (releasing) | n/a | n/a | 3/3 [44-100%] | 0 |  |
| trigger #16 (releasing) | n/a | n/a | 3/3 [44-100%] | 0 |  |
| trigger #17 (reviewing-prs) | n/a | n/a | 3/3 [44-100%] | 0 |  |
| trigger #18 (shipping-changes) | n/a | n/a | 3/3 [44-100%] | 0 |  |
| trigger #19 (releasing) | n/a | n/a | 3/3 [44-100%] | 0 |  |
| trigger #20 (shipping-changes) | n/a | n/a | 3/3 [44-100%] | 0 |  |
| trigger #21 (repo-setup) | n/a | n/a | 3/3 [44-100%] | 0 |  |
| trigger #22 (shipping-changes) | n/a | n/a | 3/3 [44-100%] | 0 |  |
| trigger #23 (none) | n/a | n/a | 3/3 [44-100%] | 0 |  |
| trigger #24 (releasing) | n/a | n/a | 3/3 [44-100%] | 0 |  |
| trigger #25 (shipping-changes) | n/a | n/a | 3/3 [44-100%] | 0 |  |
| trigger #26 (shipping-changes) | n/a | n/a | 3/3 [44-100%] | 0 |  |
| trigger #27 (pr-ready) | n/a | n/a | 3/3 [44-100%] | 0 |  |
| trigger #28 (building) | n/a | n/a | 2/3 [21-94%] | 0 | rep2: got architecture, building, shipping-changes |
| trigger #29 (repo-setup) | n/a | n/a | 3/3 [44-100%] | 0 |  |
| trigger #30 (building) | n/a | n/a | 3/3 [44-100%] | 0 |  |
| trigger #31 (architecture) | n/a | n/a | 3/3 [44-100%] | 0 |  |
| trigger #32 (architecture) | n/a | n/a | 3/3 [44-100%] | 0 |  |
