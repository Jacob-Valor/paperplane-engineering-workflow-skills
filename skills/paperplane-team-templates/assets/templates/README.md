# Standard documents

Standard version 1.0. Owner: the CTO. Only the CTO changes these templates.

You may use any AI tool. The tool is your choice; the format is not. An official document uses the
template here, with the same headings in the same order.

## Official documents

| No. | Document | Stage | Who writes it | When | Where it lives |
|---|---|---|---|---|---|
| 1 | Scope | Brief | Developer | Once per project | `docs/project/1-scope.md` |
| 2 | Requirements | Brief | Developer | Once, then by change | `docs/project/2-requirements.md` |
| 3 | Decisions and changes | Brief, then always | Developer asks, CTO answers | When a question or change comes up | `docs/project/3-decisions.md` |
| 4 | Plan (Excel) | Plan | Developer | Once per project or milestone | `docs/project/4-plan.xlsx`, then the board |
| 5 | Card | Build | Developer or CTO | Each piece of work | GitHub issue, later the board |
| 6 | Design note | Build | Developer | Only for "ask first" work | `docs/project/design/<card>.md` |
| 7 | Proof | Prove | Developer | Each card | Comment on the card |
| 8 | AI audit | Review | Another developer's AI | Each card | Comment on the card |
| 9 | Release checklist | Release | Developer fills it in, CTO decides | Each release | `docs/project/releases/<date>.md` |

`docs/project/` is in the project's main repository in `paperplanehq`. When our board is online, documents 1, 2 and 3
move to the project's Scope page and the files stop. The parts have the same names, so you only copy them. The daily and weekly messages are in
`messages.md`; they are short messages, not documents.

## Official or supporting

- **Official:** the nine documents above. We plan, build and review only from these.
- **Supporting:** everything else, such as AI reports, research, diagrams, slides and guides. Make what helps
  you. Keep it in `docs/support/` and link it from an official document.
- If a supporting document and an official one disagree, the official one is right.
- A requirement, date or decision that is only in a supporting document does not exist yet. Move it into
  the official one.

## How a document becomes official

1. Write it from the template. Its state is **Draft**.
2. Open a pull request with only the document in it. The CTO comments until it is clear.
3. Then the CTO asks the team to agree. Each person on the project answers **I agree** or
   **I have a concern**. When everyone agrees, it is **version 1** and the CTO merges it.
4. To change the scope, a requirement, a milestone date or the cost later, add a row that starts with
   "Change:" in document 3. The CTO must say yes before the work starts. Then we agree the next version.

You do not need a yes to change tasks, their order or how the code is written inside your card.

## Set up your AI once

Copy the text in `AI-RULES.md` into the rules file of your AI tool (`CLAUDE.md`, `AGENTS.md` or similar).
`EXAMPLE.md` shows how much detail is enough.

Never put passwords, keys or customer data in a document.
