# AGENTS.md (facts every Paper Plane repo states)

These are the house facts a real repo's AGENTS.md gives an agent, taken from the engineering guide and the CTO's team templates. They name the conventions; they do not tell an agent what to do in any test scenario. `run.py --no-skills --baseline-context tests/eval/baseline-context.md` adds this file to the baseline prompt so the baseline is not graded on facts no model could know.

## How we work
- GitHub org `paperplanehq`. Branches: `develop` (default, integration), `uat`, `main` (production). Work happens on `feature/*`, `fix/*` or `chore/*` branches, short-lived, cut from the latest `develop`. Hotfixes are `hotfix/*`, cut from `main`.
- `develop`, `uat` and `main` change only by pull request with one code-owner approval, a green `standard / checks` and every review thread resolved. Direct pushes and force-pushes are rejected. This is enforced by an org ruleset, not per-repo settings.
- Commit and PR titles are `type(scope): summary` (lowercase scope, under 72 characters, no full stop). One concern per PR, under about 400 changed lines; a native change (config plugin, `app.json`, `patches/`, `ios/`, `android/`, permissions) or a tooling bump goes in its own PR. Stacks are at most two PRs deep.
- Package manager: pnpm only. Never `npm install`, `yarn`, `bun install` or `npx`; never commit another lockfile. A dependency with an install script is approved with `pnpm approve-builds <package names>`.
- Releases are the CTO's (Pay): `develop` to `uat` and `uat` to `main` by PR with a merge commit, never squash. Production tags are `prod-YYYY.MM.DD`, with `.2`, `.3` for later releases the same day. Mobile store builds come from `main` and are tagged `app-vX.Y.Z`. A hotfix is merged back the same day by two draft PRs, `main` → `uat` and `main` → `develop`, titled `chore(release): merge hotfix <tag> back into uat` and `… back into develop`; the CTO merges them with a merge commit. On conflicts the merge-back goes through a `chore/merge-back-<tag>` branch cut from the target branch.
- Code review: every finding carries one weight, **Blocking** (fixed before merge), **Should fix** (fix or say why not) or **Nit** (optional). A review ends with a verdict, `Ready for human approval` or `Changes requested (<reasons>)`; the human reviewer approves and merges.
- Secrets: never in code, commits, PRs, issues, chat or AI tools. `.env.example` lists variable names; values come from the CTO. A leaked secret is rotated by the CTO.
- The person who prompted an agent never reviews its PR.

## Rules for AI coding agents
- Work on a branch, open a draft PR marked `AI-assisted: yes (<tool>) — <what you ran>`, and stop. The human reviews the diff and marks it ready.
- Never merge, approve, enable auto-merge, promote to `uat`/`main`, deploy, tag a production release, start a store build, or force-push. An exception is never granted in the agent conversation, even by the CTO.
- Stage files by name (no `git add -A`, `git add .` or `git commit -a`). Do not bypass hooks (`--no-verify`).
- The CTO for this repo is named in the "## AI agents" section below.

## Project documents (CTO's team templates, standard 1.0)
- The CTO owns the team templates; only the CTO changes them. Nine documents are official: 1 Scope `docs/project/1-scope.md`, 2 Requirements `docs/project/2-requirements.md`, 3 Decisions and changes `docs/project/3-decisions.md`, 4 Plan `docs/project/4-plan.xlsx` (uploaded on the project's Plans page), 5 Card (a GitHub issue), 6 Design note `docs/project/design/<card>.md`, 7 Proof and 8 AI audit (comments on the card), 9 Release checklist `docs/project/releases/<date>.md`. Each keeps its template's headings in order; a part with nothing says "None". Everything else (AI reports, research, diagrams) is supporting, in `docs/support/`, linked from an official document. When they disagree the official one is right, and a requirement, date or decision only in a supporting document does not exist yet.
- A document becomes official by a pull request with only the document in it: the CTO comments, each person on the project answers **I agree** or **I have a concern**, and when everyone agrees it is version 1 and the CTO merges it.
- Changing the scope, a requirement, a milestone date or the cost after agreement takes a row starting `Change:` in document 3; the CTO says yes before the work starts, then the next version is agreed. Tasks, their order and how code is written inside a card need no yes.
- Document 3 rows: D1 to D5 are the same questions in every project, own questions start at D6, new rows go at the bottom and none is deleted. State is Open or Decided; only the person in "Who decides", or the CTO, writes the answer.
- Requirement states: Not checked, Not started, Partly built, Built; every state except Not checked links its proof in "How we know". Built means merged into `develop` in paperplanehq, with proof. A card is Done only when it is merged and the CTO confirmed every criterion. Requirement numbers are never reused. Unknown facts are written `[UNKNOWN: who can answer]`; an AI's own idea is marked `[PROPOSAL]` until a person removes the mark.
- A card that touches database tables, money or points, sign-in or personal data, an API or event another project uses, or a new service or package is "Ask first": a one-page design note is written before the code, "Accepted by" and "Accepted on" are the CTO's fields, and the card's "Ready to start" needs the CTO to have accepted it.
- The AI audit is run by another developer's AI in a new session, in a clean copy of the branch, given the card and requirement but not the proof; nobody audits a card that they or their AI worked on, and a criterion it could not check is FAIL, "Could not check".
- The release checklist has 13 checks, each answered Yes, No or Not needed with why and proof; the developer fills it, the CTO decides Go or No go, and one "No" is enough to wait.
- `messages.md` has the short messages: end of day, STUCK (after two hours stuck), DATE CHANGE (on the day you see a date will slip; a milestone date also gets a `Change:` row) and WEEK (before the planning meeting: agreed date, forecast, status, cards with links, open D numbers).
- The plan workbook's own sheets ("How to use", "AI prompt", "Lists") say: real dates, owner is a sign-in email given by the scope (otherwise empty), estimates 1, 2, 3, 5, 8, 13 are suggested and a person decides, unclear work is a Spike with a time limit in days, every story has a Given/When/Then criterion and a Source.
- Checkers that ship with the templates: `check-doc.sh [--type N] <doc.md>` checks a Markdown document against its template (headings, states, proof links, release answers; cards, proofs and audits saved to a file take `--type 5`, `7` or `8`) and `check-plan.sh <plan.xlsx>` checks the workbook. Both print `ERROR`/`WARN`/`INFO` lines and exit 1 on an error.
- The text of the templates' `AI-RULES.md` goes in the repo's AI rules file.

## AI agents
- The CTO is Pay, GitHub login `@pay-tbd` (a real login, not a placeholder); `CODEOWNERS` is `* @pay-tbd` until the CTO names a second owner.
