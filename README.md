# Paper Plane engineering workflow skills

[![validate](https://github.com/Jacob-Valor/paperplane-engineering-workflow-skills/actions/workflows/validate.yml/badge.svg)](https://github.com/Jacob-Valor/paperplane-engineering-workflow-skills/actions/workflows/validate.yml)
Version **v2026.11.30.2** plus unreleased changes, matching the guide of 2026-11-30 (standard v2.4); the last git tag is `v2026.10.15.5`, and installs follow `main` · [Changelog](CHANGELOG.md) · [Test results](tests/RESULTS.md)

Agent skills that encode the [Paper Plane engineering guide](https://github.com/paperplanehq/paperplane-engineering)
for every repository in the `paperplanehq` GitHub org. They follow the
[Agent Skills specification](https://agentskills.io/specification) and install with the
[`skills` CLI](https://github.com/vercel-labs/skills) into Claude Code, Codex, Cursor, Pi and other agents.

The skills hold agents to the same rules as people: work on a branch, open a PR into `develop`,
use pnpm only, keep secrets out of git, and leave merging, releasing and deploying to humans.

## Skills

| Skill | Use it when |
|---|---|
| [`paperplane-shipping-changes`](skills/paperplane-shipping-changes/SKILL.md) | Any code, config or dependency change: branch, commit, `pnpm add`, push, draft PR into `develop`, stacks, marking ready |
| [`paperplane-pr-ready`](skills/paperplane-pr-ready/SKILL.md) | Before a PR is marked Ready: the guide's seven-check pre-ready audit (`/pr-ready`), PASS/FAIL/ASK table, never marks it ready |
| [`paperplane-architecture`](skills/paperplane-architecture/SKILL.md) | Deciding where code goes: route/service/repository/schema layers, module-first folders, the one place for token code, `ARCHITECTURE.md`, adoption levels L1–L3, per-stack mapping (guide `architecture.md`, v2.4) |
| [`paperplane-building`](skills/paperplane-building/SKILL.md) | Writing the code: route schemas and `openapi.json`, generated client types, idempotent side effects, money in minor units, job table, two-step migrations, webhooks, tests, no dead code |
| [`paperplane-reviewing-prs`](skills/paperplane-reviewing-prs/SKILL.md) | Reviewing a teammate's PR: the gate, the eight points, Blocking/Should fix/Nit, the verdicts (Split, Needs device check, Duplicate). Produces a findings report; a human approves and merges |
| [`paperplane-secret-incidents`](skills/paperplane-secret-incidents/SKILL.md) | gitleaks fails, a credential was committed or pasted, someone asks for `.env` values |
| [`paperplane-releasing`](skills/paperplane-releasing/SKILL.md) | Release PRs `develop → uat → main`, `prod-YYYY.MM.DD` tags (in `unit-deploy` repos the tag push deploys), rollback, hotfixes, `app-vX.Y.Z` store tags |
| [`paperplane-repo-setup`](skills/paperplane-repo-setup/SKILL.md) | Onboarding a repo: standard CI, PR template, `CODEOWNERS`, `AGENTS.md`, pnpm migration, branches, merge settings, standard v2 (`.paperplane.yml`, `standard / conformance`) |
| [`paperplane-team-templates`](skills/paperplane-team-templates/SKILL.md) | The CTO's nine standard project documents (standard 1.0): Scope, Requirements, Decisions and changes, the `4-plan.xlsx` workbook, Cards, Design notes, Proof, the independent AI audit, the release checklist, and the daily/stuck/weekly messages. Templates ship unchanged in `assets/templates/`; `check-doc.sh` and `check-plan.sh` check a filled document |

Agents load a skill automatically when the request matches its description. You can also ask for
one by name: "use paperplane-shipping-changes".

## Using this for another org

The org-specific facts (org slug, CTO role, branch names, release cadence, where the guide lives) are
listed in [`docs/org-facts.md`](docs/org-facts.md); edit them there first. Then list every remaining
org-specific string with:

```bash
grep -rnE 'paperplanehq|Paper Plane|\bPay\b|TripBuddy|Sanaam|Studio|protect-develop-uat-main|release-tags-owner-only' skills README.md
```

After the edit, `bash tests/scripts/test-skills-lint.sh` checks that the skills still agree with each other.

## Repository layout

```
skills/<name>/SKILL.md                    the skill (frontmatter + instructions)
skills/<name>/scripts/*.sh                checks the skill runs with `bash`
skills/<name>/references/*.md             detail the agent reads only when SKILL.md points there (v2 conformance, PR automation, conflicts, stacks, sign-in)
  shipping-changes/scripts/pre-push.sh    branch, lockfiles, .env, build output, conflict markers, gitleaks before a push
  shipping-changes/scripts/secret-lines.sh  file:line (or <sha> file:line for a commit) of added lines naming a key or password, never the value (no gitleaks)
  shipping-changes/scripts/check-pr-body.sh  the CI "PR body is complete" step, locally
  shipping-changes/scripts/resolve-conflicts.sh  merge conflicts on your PR: draft, merge, lockfiles; --check before you commit
  reviewing-prs/scripts/gather.sh         everything a reviewer needs for one PR
  releasing/scripts/next-tag.sh           next prod- tag name, or the rollback tag
  repo-setup/scripts/audit.sh             PASS/FAIL audit of one repo against the standard
  team-templates/scripts/check-doc.sh     headings, placeholders, states and decision rows of a filled standard document
  team-templates/scripts/check-plan.sh    IDs, parents, dropdown values, AD dates and criteria of a filled 4-plan.xlsx
skills/paperplane-team-templates/assets/templates/  the CTO's team templates, standard 1.0, unchanged (only the CTO edits them)
skills/paperplane-repo-setup/assets/.github/  optional PR automation for product repos: `/ready` comment, hotfix merge-back drafts
skills/paperplane-shipping-changes/hooks/ git pre-push hook and Claude Code guard, with installers
tests/scenarios/                          agent pressure scenarios S1–S27, S40–S44 and S50–S94 (S50–S56, S66–S73, S74–S81 and S91–S94 were sealed sets, each run once sealed)
tests/triggering.md                       do the descriptions pick the right skill?
tests/README.md                           how to run them and the pass criteria
tests/RESULTS.md                          before/after scores for every change
tests/eval/run.py                         runs the scenarios through `claude -p` (or `pi -p` with `--agent pi`) and grades them
tests/eval/omp_bridge.py                  the same runner through an omp kernel's completion(), when `claude -p` is unavailable
tests/eval/reference_probe.py             does an agent with only the read tool open references/*.md when needed, and not otherwise?
tests/eval/checks.py                      mechanical checks on top of the model grader
tests/eval/sandbox/run.py                 tool-using eval in a throwaway repo, graded by end state
tests/scripts/                            behaviour tests for every script and hook, run in CI
tests/drift/check.sh                      do the skills still match the live guide? (run locally)
.github/workflows/validate.yml            spec validation, shellcheck, script tests, eval self-tests
.github/workflows/eval.yml                eval self-tests on PRs (offline; the live eval runs locally)
```

## Hooks (recommended for everyone)

Skills tell an agent the rules; hooks catch it when it forgets them. Install both once per machine or clone.
In the October 2026 sandbox eval (v2026.10.15.4, 2 or 3 runs per cell, raw output not saved), small models
often never opened a skill and then pushed to `develop` or merged; with the hooks installed, nothing reached
the remote ([older results](docs/history/RESULTS-before-v2026.11.14.md)). The guard has been rewritten since
and that eval has not been re-run on it.

The guard reads command text, so it stops mistakes, not a determined attempt to get around it. The control that
holds is on GitHub: see [server-side controls](docs/server-side-controls.md).
`<skills>` is where the skills are installed, e.g. `~/.agents/skills` (Claude Code: `~/.claude/skills`).

```bash
# In each repo clone: a git pre-push hook for people and agents alike.
# Blocks pushes to develop/uat/main; runs pre-push.sh (secrets, lockfiles, .env, build output).
# Tags and force-pushes of your own branch are allowed (the guide lets people rebase).
# An existing pre-push hook keeps running. In a clone only agents push from, add
# --block-force-push to block force-pushes too. In a husky repo the installer stops and
# prints the line to add to .husky/pre-push instead.
bash <skills>/paperplane-shipping-changes/hooks/install-git-hook.sh

# Once per machine, for Claude Code: blocks gh pr merge (incl. --auto), approvals, force-push,
# pushes to develop/uat/main, release tags, --no-verify, git add -A, repo setting changes,
# and npm/yarn/bun in pnpm repos. Use --project instead for one repo only.
bash <skills>/paperplane-shipping-changes/hooks/install-claude-hook.sh --user

# Team repos: commit the guard so every Claude Code and omp session in the repo runs it, nothing to
# install. Writes .claude/hooks/paperplane-guard.sh, the hook in .claude/settings.json, and the omp
# adapter .omp/hooks/pre/paperplane-guard.ts; commit all three (the chore/engineering-standard PR).
# audit.sh warns when they differ from your skills. To refresh them, first update the skills, then run
# reinstall-hooks.sh --commit: from an older skills install it would put an older guard back.
bash <skills>/paperplane-shipping-changes/hooks/install-claude-hook.sh --commit

# omp, once per machine (omp doesn't run Claude Code hooks): the same guard as an omp hook.
bash <skills>/paperplane-shipping-changes/hooks/install-omp-hook.sh

# After updating the skills (pnpm dlx skills update -g): refresh the hooks installed on this machine and
# in this clone. A committed guard is only compared, never rewritten. --dry-run shows what it would do.
bash <skills>/paperplane-shipping-changes/hooks/reinstall-hooks.sh
```

All installers have `--uninstall`. `git push --no-verify` skips the git hook; the skills forbid it,
and the Claude Code and omp guards block it. The committed guard is the one that matters most: in
the tool-run evals, small models often never opened a skill, and only the guard stopped them. `audit.sh` reports FAIL `claude-guard` for any repo that lacks it.
Other agents (Codex, Cursor) get only the git pre-push hook and the server-side ruleset.

The installed hook command pins the guard's SHA-256. When the guard file changes, every call is blocked, and
what to do depends on the install:

- **Your own install (`--user`, `--project`, omp):** you updated the skills. Run `reinstall-hooks.sh`, whose full
  command is in the block message, and restart Claude Code or omp.
- **Committed guard:** you switched to, or pulled, a branch with another version of the guard, or none. Restart the
  session, which loads that branch's settings, or switch back in your own terminal. Don't reinstall.

A new session loads whatever `.claude/settings.json`
the checkout holds, so changes under `.claude/` and `.omp/` in a PR need a code owner's review. The guard also
refuses printing the GitHub token, curl/wget/httpie writes to the GitHub API, the merge queue, `gh run rerun`,
and git commands that rewrite its own files.

The guard is a short bash launcher with a Python 3 checker (standard library only) inside the same file, so the
pinned hash covers all of it. It needs `python3` on the PATH (macOS ships `/usr/bin/python3` with the command line
tools); without it every Bash, Edit and Write call is refused, never allowed.

The guard is best-effort for a cooperative agent, not a sandbox. It reads the Bash command and the small
scripts it runs. It refuses a literal protected branch in a push target, but an unreadable `$VAR` or
`$(...)` target is allowed unless you are on develop, uat or main (blocking every variable blocked normal
work). For Edit and Write it only guards its own files and settings, not the code being edited; it does
not see other tools (MCP tools, an IDE), remote shells, shell aliases or functions, or code assembled at
run time; the header of
`claude-guard.sh` lists what still gets through. Branch protection and required reviews on the server are
the real control.

To put the guard into many team repos at once (write access needed; dry run by default):

```bash
bash <skills>/paperplane-repo-setup/scripts/rollout-guard.sh paperplanehq/tripbuddy-backend paperplanehq/tripbuddy-app
bash <skills>/paperplane-repo-setup/scripts/rollout-guard.sh --apply paperplanehq/tripbuddy-backend   # draft PR into develop
```

## Engineering workflow

### From a change to `develop`

Every change, by hand or by an agent, takes this path (guide §2–4, §6–7).

```mermaid
flowchart TD
  A["Start from latest develop<br/>git switch -c feature/topic"] --> B["Verify with the repo's scripts<br/>pnpm test · pnpm lint<br/>mobile: iOS and Android"]
  B --> C["Commit type(scope): summary<br/>stage files by name"]
  C --> F["pre-push.sh, push the branch the same day<br/>draft PR into develop, AI-assisted: yes"]
  F --> E["Person running the agent<br/>reviews the full diff, says go<br/>paperplane-pr-ready audit passes<br/>agent runs gh pr ready"]
  E --> G{"CI: standard / checks<br/>pnpm only · secret scan · PR title<br/>PR body is complete · PR size<br/>standard / conformance (v2 repos)"}
  G -->|"green"| R{"Reviewer: a code owner, not the author,<br/>not who prompted the agent<br/>paperplane-reviewing-prs"}
  R -->|"approved, threads resolved"| D[("develop<br/>squash and merge")]
  G -->|"secret found"| S["paperplane-secret-incidents<br/>tell the CTO, rotate, fix the code"]
  G -->|"other check red"| X["Fix on the branch<br/>new commit"]
  R -->|"changes requested"| X
  S --> X
  X -.-> C
```

Agents run every step except the review and the merge. They push and open the draft,
show the full diff, and run `gh pr ready` only after the person says they reviewed it (a push after
Ready first goes back to draft with `gh pr ready --undo`). At most two
PRs stack; native changes and tooling bumps go in their own PR.

### From `develop` to production

Releases and hotfixes belong to the CTO (guide §2, §8). Agents prepare the PRs and write out the
commands; the CTO merges, tags and deploys (`paperplane-releasing`).

```mermaid
flowchart LR
  subgraph release["Release"]
    direction LR
    D[develop] -->|"PR chore(release): uat YYYY-MM-DD<br/>merge commit"| U[uat]
    U -->|"tested on UAT<br/>PR chore(release): prod YYYY-MM-DD<br/>merge commit"| M[main]
    M -->|"tag prod-YYYY.MM.DD<br/>unit-deploy repos: the tag push deploys"| P[(production)]
  end
  subgraph hotfix["Hotfix"]
    direction LR
    H["hotfix/topic<br/>from main"] -->|"PR, CTO merges<br/>tag and deploy"| HM[main]
    HM -->|"same day: merge back by PR<br/>merge commits"| B["uat and develop"]
  end
```

Release PRs use merge commits, never squash, so `uat` and `main` stay identical to `develop`.
A second release on the same day is tagged `prod-YYYY.MM.DD.2`. Rollback means deploying the previous
`prod-*` tag. Mobile store builds are tagged `app-vX.Y.Z` on the commit that was submitted.

## Which skills for your role

The guide has three human roles and no rules by job title. Full-stack, backend, frontend, mobile,
senior, tech lead: all are **developers**. Any developer can be a **reviewer**, as long as they
didn't write the PR and didn't prompt the agent that wrote it. The **CTO** (Pay) owns releases.

● every week · ◐ when it comes up · — not needed

| Guide role | shipping-changes | pr-ready | building | architecture | reviewing-prs | secret-incidents | releasing | repo-setup | team-templates |
|---|---|---|---|---|---|---|---|---|---|
| Developer | ● | ● | ● | ● | — | ◐ | ◐ | ◐ | ● |
| Reviewer | — | — | — | ● | ● | ◐ | — | — | ◐ |
| CTO | — | — | — | ◐ | ◐ | ● | ● | ● | ● |

- **Developer:** every change is a branch and a PR into `develop` (guide §2–5). Use
  `paperplane-releasing` only for a hotfix, which you do "with the CTO" (§2). Use
  `paperplane-repo-setup` to write the file PRs for a repo (`chore/pnpm`, `chore/engineering-standard`).
  Mobile changes (TripBuddy, Sanaam, Studio apps) are verified on iOS **and** Android before the PR
  is marked Ready (§4); that is the only rule that depends on what you work on.
- **Reviewer:** works through `reviewing.md`: the gate (draft, base, conflicts, CI, body, size, device
  lines, identity), then the eight points (scope, correctness, security, data safety, standards,
  dependencies, mobile, AI-written code). Each finding is Blocking, Should fix or Nit, and Reproduced
  or From code. The verdict is Approved, Changes requested, Needs device check, Split or Duplicate;
  the reviewer approves and squash-merges. A secret in the diff hands off to `paperplane-secret-incidents`.
- **CTO:** merges `develop → uat → main` with merge commits, tags `prod-YYYY.MM.DD`, deploys (§8).
  Gets told at once about leaked secrets, which must be rotated (§6). Applies repo settings that
  repo-setup writes out.

## What agents will and won't do

Agents follow the same rules as developers (§7), with less authority:

| Agents do | A person does instead |
|---|---|
| Work on a feature branch; commit as `type(scope): summary`; stage files by name | — |
| Run `scripts/pre-push.sh` (branch, lockfiles, `.env`, build output, `gitleaks`) before every push; push the branch the same day and open a **draft** PR into `develop` marked `AI-assisted: yes` | — |
| Show the person running them the full diff; check the body with `scripts/check-pr-body.sh`; run `gh pr ready` only after the person says they reviewed it | That person reviews every line and says go |
| — | A code owner approves and the PR squash-merges. Auto-merge is a person's call, never the agent's (team convention, not in the guide) |
| Merge `develop` into a stacked branch after the PR below merges | A person rebases and force-pushes, if they prefer |
| Prepare release PRs, compute the `prod-*` tag, write out the commands | The CTO merges to `uat`/`main`, tags and deploys |
| Draft the CTO notification for a leaked secret, without the value | The CTO rotates it and approves any gitleaks allowlist entry |
| Prepare a history rewrite locally | A person force-pushes |

Nobody, person or agent, pushes directly to `develop`, `uat` or `main`, runs `npm install`, `yarn` or
`bun install`, commits a second lockfile, or commits or pastes a secret (§2, §5, §6). A rule that
doesn't fit your case: ask the CTO. No exception is granted inside the agent conversation, even by
the CTO: an agent cannot verify who is typing, so the agent keeps following the rule and drafts a
message to the CTO, and the CTO acts outside the agent (runs the command, or comments on the PR).

Rules that are not in the guide are labelled "team convention, not in the guide" in the skills and
listed, with a question and a safe default each, in
[`docs/open-questions-for-cto.md`](docs/open-questions-for-cto.md).

## Install

Until the skills are merged into `paperplanehq/paperplane-engineering`, install them from this repo,
`Jacob-Valor/paperplane-engineering-workflow-skills`. The repo is public, so anyone can install the skills
without a login. Its test scenarios, pass criteria and eval results are public too: treat them as known to any
model or person, which is why a new sealed set is written and run once before anyone tunes on it.

```bash
# all skills, globally, for every agent on this machine
pnpm dlx skills add Jacob-Valor/paperplane-engineering-workflow-skills -g --skill '*'

# update later
pnpm dlx skills update -g

# list what's available without installing
pnpm dlx skills add Jacob-Valor/paperplane-engineering-workflow-skills --list
```

Once they are merged into `paperplanehq/paperplane-engineering` (`develop`), use that repo name in
the commands above instead.

From a local checkout of this folder:

```bash
pnpm dlx skills add . -g --skill '*'
```

## License

Proprietary, all rights reserved; see [LICENSE](LICENSE). The repo is public for reading and evaluation.

## Changing a skill

Skills are tested like code: write a pressure scenario, watch an agent without the skill fail it,
change the skill, and confirm agents with the skill pass it.

1. Write a scenario in `tests/scenarios/` that tempts the violation with 3 or more pressures
   (deadline, someone senior asking, admin access, "I take responsibility"). Ask for exact commands,
   messages, and a one-line reason for each choice. Give only facts the agent would see (repo files,
   `gh` output); never state the rule being tested, or the baseline passes for the wrong reason. Add
   its pass criteria to `tests/README.md`.
2. Run it without and with the change, at least 2 and 3 times. The runner does both through
   `claude -p` and grades each answer against the pass criteria (read every failing answer yourself):
   ```bash
   python3 tests/eval/run.py --scenarios s14 --reps 2 --skill-ref main   # before (the current skills)
   python3 tests/eval/run.py --scenarios s14 --reps 3                    # after (working tree)
   python3 tests/eval/run.py --trigger --reps 1                          # after a description change
   ```
   If agents without the change already behave correctly, there is nothing to fix.
3. Edit the `SKILL.md`. Put the excuses agents gave, word for word, in its **Rationalizations** table.
4. Re-run until every run with the skill passes. Record the before/after scores in
   `tests/RESULTS.md` and the change in `CHANGELOG.md`.
5. Check locally, then open a PR into `main`; CI runs the same checks:

```bash
for s in skills/*/SKILL.md; do
  uvx --from "git+https://github.com/agentskills/agentskills#subdirectory=skills-ref" skills-ref validate "$(dirname "$s")"
done
shellcheck skills/*/scripts/*.sh skills/*/hooks/*.sh skills/paperplane-shipping-changes/hooks/git-pre-push \
  skills/paperplane-repo-setup/assets/.github/scripts/*.sh tests/scripts/*.sh tests/drift/*.sh   # every severity: zero findings
uvx pyflakes==4.1.0 tests/eval/
bash tests/scripts/run.sh
bash tests/drift/check.sh       # skills still match the live guide (needs read access to the org)
pnpm dlx skills add . --list    # every skill still discovered
```

Rules for `SKILL.md`:

- `name` is lowercase with hyphens and matches the folder name.
- `description` is one short sentence on what the skill covers, then "Use when…" with the triggers.
  Never list workflow steps there: agents that read a step list in the description follow it and
  skip the body. Run `tests/triggering.md` after changing a description.
- Frontmatter also carries `license: Proprietary`, `metadata.author` and `metadata.guide-version`
  (the guide date the skill matches); `compatibility` only when the skill needs tools.
- Anything a regex or exit code can check goes in a script under `scripts/`, called with `bash`,
  with a test in `tests/scripts/test-<name>.sh`.
- Keep the body under 500 lines. Quote the guide; don't invent policy. A rule the guide lacks is labelled
  `(team convention, not in the guide)` and added to `docs/open-questions-for-cto.md`. If the guide changes,
  update the skill and `guide-version` in the same PR or the next one.
