# Example: how much detail is enough

This is a made-up example. The names, numbers and dates are not real decisions.

## From document 1, Scope
**Goal:** Travellers who write a review get points. They can see the points in the app.

| Measure | Today | Target | Measured when |
|---|---|---|---|
| Reviews each week | 20 | 60 | 4 weeks after release |

| We need | From | By when | What stops without it | Agreed? |
|---|---|---|---|---|
| A "review created" event | Core: Pay | 12 January | All of M1 | yes |

## From document 2, Requirements
| No. | What must be true | Asked by | Priority | Milestone | State today | How we know | Cards |
|---|---|---|---|---|---|---|---|
| R4 | A user gets points once for each published review | Pay | Must | M1 | Partly built | PR 21, not merged | BP-7 |
| R5 | A user sees every point in the history | Pay | Must | M1 | Not started | No code found | |
| R6 | The history opens in under 1 second | [PROPOSAL] | Should | M1 | Not checked | | |

R6 came from the AI, so it stays a proposal until a person asks for it.

## From document 3, Decisions and changes
| No. | Question | Who decides | By when | Cards waiting | State | Answer and reason | Decided by, date |
|---|---|---|---|---|---|---|---|
| D6 | Do we take the points back when a review is deleted? | Pay | 8 January | BP-7 | Open | | |

**I recommend** A, take them back, because it is fair for everyone: nobody can write and delete reviews only to collect points.

## From document 5, Card
| No. | Given | When | Then | How we check | Evidence |
|---|---|---|---|---|---|
| 1 | A signed-in user with 0 points | They publish a review | Their balance is 10 | Automated test | Test result |
| 2 | That review already gave points | The same event arrives again | Their balance is still 10 | Automated test | Test result |

## Good and not good
| Not good | Good |
|---|---|
| "Reviews are done" | "R4: Partly built. PR 21 is open, criteria 1 and 2 pass" |
| "The page should be fast" | "The page opens in under 1 second on 4G" |
| "Needs backend" | "Needs the 'review created' event from Pay by 12 January" |
