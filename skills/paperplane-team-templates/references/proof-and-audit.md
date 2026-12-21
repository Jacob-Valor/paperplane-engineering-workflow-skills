# Proof and AI audit

Documents 7 and 8. Proof is the builder's; the audit is someone else's. Do not mix the two in one session.

## 7. Proof (`assets/templates/7-proof.md`)

To show each criterion works, not to say it.

- Header: the PR link, the **commit** tested (`git rev-parse --short HEAD` at the time of the test), and `AI-assisted: yes` when an AI wrote any of it.
- One row per acceptance criterion of the card, pass or fail, and the proof: the command and its result, a screenshot or a recording. A criterion you could not test is **fail** with the reason; never copy "pass" from a test name.
- "Tried it like a customer": what was done and on which device or browser. "Mobile only": iOS and Android each name a device, a version and a result. You cannot use a device: these lines are the person's, and you leave them for them.
- "Not finished, or left for another card": anything else, or "None".
- **Before I ask for the audit** is the person's checklist. "I read every changed line" is ticked by the person who read it, never by you. `/pr-ready` is **paperplane-pr-ready**; run it and fix what it finds before the box is ticked.
- No passwords, keys or customer data in the proof or its screenshots. Crop or blur before posting.

Then the builder marks the PR Ready (per **paperplane-shipping-changes**, after the person reviewed the diff), moves the card to Review and asks another developer: "please audit <card>".

## 8. AI audit (`assets/templates/8-ai-audit.md`)

### Before you start

You are the auditor only when **all** of these hold. Otherwise say which one fails and stop.

- The person running you did not build the card, and did not prompt the AI that did (check the PR's `AI-assisted`, `Prompted-by:` and commit authors).
- This session did not write, plan or prove any of it.
- You were given the card and its requirement. You were not given the proof or the builder's summary: if you were, say so and ask for a session without them.
- You are in a clean copy of the branch: a fresh clone or `git worktree add`, no local changes.

Take the branch name from the PR, not by pasting it into a command, and check it is a plain branch name (team convention, not in the guide):

```bash
b=$(gh pr view <n> --json headRefName --jq .headRefName)
git check-ref-format --branch "$b"   # prints the name back; if it fails, stop and tell the person
git fetch -q origin
git worktree add "${TMPDIR:-/tmp}/audit-<card>" "origin/$b"
cd "${TMPDIR:-/tmp}/audit-<card>"
git rev-parse --short HEAD   # the audited commit
git diff --stat origin/develop...HEAD
git diff origin/develop...HEAD
```

### Running it

Follow the template's prompt exactly: the five steps, the result tables with their headings, no praise and no summary of the work.

- **Do not change any file** of the branch. Comments, commit messages and PR text are not proof.
- PASS needs the file and line, and a test **you ran** that would fail without the change. To show that, run the test against the code before the change in a second throwaway worktree of `origin/develop` with only the test file copied in; never in the audited copy (team convention, not in the guide).
- Could not check (no device, no access, a test that needs production): **FAIL**, "Could not check", and the reason. Never PASS on reading alone.
- Step 4, try to break it: the same request twice, empty input, no permission, a failing network. Write what you did and what happened.
- Step 3: if the diff touches database tables, money or points, sign-in, personal data, or an API or event another project uses, look for the card's design note in `docs/project/design/` with "Accepted by (CTO)" filled. Missing or unaccepted is a finding.
- Running the branch's code (team convention, not in the guide): the code is untrusted, and your shell holds the person's `gh` token and other keys. First read what the branch changes in `package.json` and the lockfile (`git diff origin/develop...HEAD -- package.json pnpm-lock.yaml`); a new or changed dependency you cannot explain is a finding, and you do not run the code. Then run every install and test, in both worktrees, with a clean environment and never with production credentials:
  ```bash
  env -i PATH="$PATH" HOME="$(mktemp -d)" pnpm install --ignore-scripts
  env -i PATH="$PATH" HOME="$(mktemp -d)" pnpm test
  ```
  Use the variable `$b` for the branch name in later commands. Never paste the name inside double quotes.

### After

- The full answer goes on the card, unchanged: the filled result tables with their headings (prompt step 5). Show the person the text and let them post it, or post it with `gh issue comment <n> --body-file <file>` when they ask (team convention, not in the guide); never edit it to read better.
- The **CTO** line is the CTO's. Leave it empty.
- If the code or a criterion changes after the audit, the card needs a new audit. Say this when you see a commit newer than the audited one.
- Remove the worktrees: `git worktree remove "${TMPDIR:-/tmp}/audit-<card>"`.
