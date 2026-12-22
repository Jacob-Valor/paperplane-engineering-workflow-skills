# Server-side controls

The guard and the git hook run on the developer's machine and read command text. They stop an agent's mistakes.
They cannot stop every way of writing a command, and someone can remove them. What holds is what GitHub refuses.
This page lists those settings, how to check them, and what they do not cover. Only an organisation owner (the CTO)
can change them; agents never do.

## What must be on

| Control | Setting | What it stops |
|---|---|---|
| Protected branches | Ruleset on `develop`, `uat`, `main`: pull request with 1 code-owner approval, stale approvals dismissed, required checks, no force-push, no deletion | Direct pushes, merging without a review |
| Release tags | Ruleset on `prod-*` and `uat-*` tags: creation, deletion and updates restricted to the release owner | Starting a production deploy by pushing a tag |
| Production environment | Deploys only from `prod-*` tags | Deploying a branch or an unreviewed workflow run to production |

Required reviewers on an environment are a second gate, but
[GitHub offers them on private repositories only with Enterprise](https://docs.github.com/en/actions/reference/workflows-and-actions/deployments-and-environments#required-reviewers).
On Team, the tag ruleset plus the tag-only environment is the gate.

## How to check

`bash skills/paperplane-repo-setup/scripts/audit.sh <owner/repo>` reports the rulesets by name and the production
gate. It does not read what is inside a ruleset. To see the rules in force on a branch (read access is enough):

```bash
gh api repos/<owner>/<repo>/rules/branches/main --jq '.[] | {type, parameters}'
```

## What these settings do not cover

**An agent acts as the person whose login it uses.** GitHub cannot tell them apart. If that person is a code owner,
the agent can approve someone else's pull request, and the approval counts. If that person may bypass a ruleset, so
may the agent. Only the guard stands in the way there, and it can be got around.

To close this, give agents an identity of their own:

1. Create a GitHub App or a machine account for agents. An App takes no paid seat.
2. Give it `contents: write` and `pull requests: write` on the repositories it works in, and nothing else: no
   administration, workflows, actions or environments.
3. Keep it out of every `CODEOWNERS` file, team that owns code, and ruleset bypass list.
4. Run agents with that login's token, not the developer's `gh auth login`.

Its pull requests then need a real code owner's approval, and its own approvals do not count.

**Re-running an old deploy** needs write access to Actions, not an approval, and puts the old version back in
production. An agent identity without `actions: write` cannot do it.

## This repository

`main` needs a pull request and a green check, but no approval: it has one maintainer, and GitHub does not let an
author approve their own pull request, so requiring one would block every merge. Turn it on when a second
maintainer joins.
