# The pre-push check and the first draft body

Workflow step 5. Run from the repo root.

## `pre-push.sh` exit codes

- **0**: safe to push. Push.
- **1**: blocked. Don't push. Fix what it printed (a second lockfile, a `.env`, build output, conflict markers, a protected branch). A secret → **paperplane-secret-incidents**; never repeat the value.
- **2**: not runnable here (not a git repo, no base branch, unknown commit). Fix that and run it again; don't push unchecked.
- **3**: `gitleaks` is not installed. The script printed, as `file:line`, each line any pushed commit adds that names a key, secret, token or password, never the value; a line a later commit removed still counts, because it is in the pushed history. Stop and ask the user to install `gitleaks` and rerun, or go through each hit with the user before pushing. Never open or print those lines yourself.

## The first draft body

Body = the repo's `.github/pull_request_template.md`, every heading kept, `- Commands:`/`- iOS:`/`- Android:` lines kept (CI reads them). The first draft already has:

- `AI-assisted: yes (<tool>) — <what you ran>`. You are the AI, so it is never `no`; the `yes / no` placeholder fails CI.
- A Risk that says what could break and what is not done, in real words, e.g. `Risk: the camera permission prompt could fail on Android 14. Not done: dev-client build, Android device test.` If nothing is built yet (often for a native change), "Not done" names that build and the PR stays draft. Never `Not done: none`, never a bracketed placeholder.
- Standard v2 repos only (the repo has a `.paperplane.yml`; guide §4, "From standard v2"): an `Agent: <tool>` line and a `Prompted-by: @<login>` line naming the human who prompted you. Without `.paperplane.yml` the repo is still on v1: keep the template as it is.
