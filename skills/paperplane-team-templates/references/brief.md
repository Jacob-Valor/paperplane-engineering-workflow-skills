# Brief: Scope, Requirements, Decisions and changes

Documents 1, 2 and 3. Together they are what the team agrees to: the CTO's agreement round (Scope part 10)
covers the scope, the requirements and the milestone dates. When the board is online these move to the
project's Scope page; the parts keep their names, so they are copied, not rewritten.

## 1. Scope (`assets/templates/1-scope.md`)

Two pages at most. Parts 1 to 4 have the same names as the board's Scope page.

| Part | What a good answer looks like | Common mistake |
|---|---|---|
| 1. Goal | Who it is for, and what they can do when it is finished. Two sentences | A feature list |
| 2. In scope | Short lines; detail goes in Requirements | Acceptance criteria in the scope |
| 3. Out of scope | What people may expect but will not get now | "None" when the customer asked for more than you will build |
| 4. How we measure success | A number today, a target, and when it is measured | "Better", "faster", a target with no today value (write `[UNKNOWN: who has the data]`) |
| 5. Where the code is | One row per repo, branch or PR; "In paperplanehq?" and "Merged into develop?" each yes or no | Calling code on a personal fork or a branch "the code" |
| 6. What we need from others | One named person, a date, what stops without it, and whether they agreed | A team name ("Core") instead of a person; "Agreed? yes" that nobody confirmed |
| 7. Milestones | What works at each milestone, a date, and "sure" or "a guess" | A guessed date marked "sure" |
| 8. Biggest risks | The risk and what is done about it now | "Monitor it" |
| 9. Supporting documents | Links to `docs/support/`, one line each, or "None" | Facts that live only there |
| 10. Agreement | Left for people: the CTO proposes a version, each person answers | Filled by an agent |

## 2. Requirements (`assets/templates/2-requirements.md`)

- One row, one thing that must be true, one sentence. Split "and".
- **Asked by** is a person, or `PROPOSAL` when the idea is yours or another AI's (EXAMPLE R6).
- **Priority** is Must, Should or Later. **Milestone** is one from the Scope.
- **State today**, and the proof in **How we know**:

  | State | You may write it when | How we know |
  |---|---|---|
  | Not checked | Nobody looked | may be empty |
  | Not started | You looked and found no code | what you searched, as `EXAMPLE.md` R5 does: "No code found" |
  | Partly built | Some code exists, or it is not merged into `develop` | the open PR or branch |
  | Built | Merged into `develop` in paperplanehq, with proof | the merged PR and the test or screen |

- **Cards** stays empty until the plan exists.
- Part 2 "How well it must work" takes the next R numbers. Each topic gets a number or "Not needed: reason". Personal data says what is kept, why and for how long; money or points says what may never happen.
- Part 3 "Rules and numbers": a value someone decided (points per review) names who decided and the D row. A value nobody decided is `[UNKNOWN: who decides]` with a new D row, never a guess.
- Before handing it over: every Must has at least one card after planning, every card has a requirement, and nothing your AI added is left without a person in "Asked by".

## 3. Decisions and changes (`assets/templates/3-decisions.md`)

Never finished. New rows go at the bottom; old rows are never deleted. The template has no state for a
withdrawn or refused row: its decider writes the outcome in the answer (team convention, not in the guide).

- D1 to D5 come first in every project, with the template's questions unchanged. Your own questions start at D6.
- A question is one sentence, has one person in "Who decides", a date, and the cards waiting on it.
- **You write questions and background; never the answer, the "Decided by, date" or the State Decided.** When someone answers in chat or a meeting, tell the person you work for that the decider has to write it in the row.
- Part 2 "Background" is copied once for each question with more than one good answer: options with good, bad and extra time or cost, "I recommend" with a reason, and what you work on until the answer comes. Your recommendation is a recommendation, not a decision.
- **A change** to scope, a requirement, a milestone date or the cost is a new row whose question starts with `Change:`, with "what moves out, or which date moves" in its background. The work waits for the yes. After the yes, the next version of the affected document is agreed the normal way.
- A slipping date is also a DATE CHANGE message on the day you see it (`references/release-and-messages.md`).
