#!/usr/bin/env bash
# Tests for hooks/reinstall-hooks.sh and the messages of a missing or changed guard (reinstall, or restart on
# another branch when the guard is committed).
# Run: bash tests/scripts/run.sh
# Works on a copy of the skill with a stub guard, so it does not depend on the repo's guard.
set -u
here=$(cd "$(dirname "$0")/../.." && pwd)
pass=0; fail=0
out=$(mktemp); work=$(mktemp -d); trap 'rm -rf "$work" "$out"' EXIT
expect() { # expect <name> <wanted-exit> <cmd...>
  local name=$1 want=$2; shift 2
  "$@" >"$out" 2>&1; local got=$?
  if [ "$got" -eq "$want" ]; then pass=$((pass+1)); echo "ok   $name"
  else fail=$((fail+1)); echo "FAIL $name: exit $got, wanted $want"; sed 's/^/     /' "$out"; fi
}
check() { # check <name> <test-expression...>
  local name=$1; shift
  if "$@"; then pass=$((pass+1)); echo "ok   $name"
  else fail=$((fail+1)); echo "FAIL $name"; sed 's/^/     /' "$out"; fi
}
in_dir() { local d=$1; shift; (cd "$d" && "$@"); }
says() { grep -qF -- "$1" "$out"; }
says_not() { ! grep -qF -- "$1" "$out"; }
sha_of() { { sha256sum 2>/dev/null || shasum -a 256; } <"$1" | cut -d" " -f1; }

export HOME="$work/home"; unset PI_CODING_AGENT_DIR CLAUDE_PROJECT_DIR
mkdir -p "$HOME/.agents/skills" "$work/outside"
S="$HOME/.agents/skills/paperplane-shipping-changes"
cp -R "$here/skills/paperplane-shipping-changes" "$S"
H="$S/hooks"
# stub guard: blocks a command that mentions "forbidden", allows the rest
cat >"$H/claude-guard.sh" <<'EOF'
#!/usr/bin/env bash
case "$(cat)" in *forbidden*) echo "paperplane guard: stub block" >&2; exit 2 ;; esac
exit 0
EOF
repo="$work/repo"; git init -q "$repo"; mkdir -p "$repo/sub"
git -C "$repo" config user.name t; git -C "$repo" config user.email t@example.com

claude_cmd() { jq -r '.hooks.PreToolUse[] | select(.matcher == "Bash") | .hooks[].command' "$1"; }
call() { # call <hook command> <bash command>: runs the hook as Claude Code does (sh -c, JSON on stdin)
  printf '{"tool_name":"Bash","tool_input":{"command":"%s"}}' "$2" | CLAUDE_PROJECT_DIR="$repo" sh -c "$1"
}
omp_call() { # omp_call <adapter> <command>: prints "block: <reason>" or "allow"
  bun -e 'const [f, cmd, cwd] = process.argv.slice(1); let h;
    (await import(f)).default({ on: (e, fn) => { if (e === "tool_call") h = fn; } });
    const r = await h({ toolName: "bash", input: { command: cmd } }, { cwd });
    console.log(r?.block ? "block: " + r.reason : "allow");' "$1" "$2" "$repo"
}
snapshot() { # every file the installers write, with its checksum
  find "$HOME/.claude" "$HOME/.omp" "$repo/.claude" "$repo/.omp" "$repo/.git/hooks" -type f 2>/dev/null | sort | while IFS= read -r f; do
    cksum "$f"
  done
  git -C "$repo" config --get paperplane.blockForcePush
}
committed_files() { # the three files install-claude-hook.sh --commit writes, with their checksums
  (cd "$repo" && cksum .claude/settings.json .claude/hooks/paperplane-guard.sh .omp/hooks/pre/paperplane-guard.ts)
}

# ---------------------------------------------------------------- nothing installed
expect "nothing installed: reinstall succeeds" 0 in_dir "$repo" bash "$H/reinstall-hooks.sh"
check "nothing installed: says so" says "nothing to do"
check "nothing installed: installs nothing" test ! -e "$HOME/.claude" -a ! -e "$HOME/.omp" -a ! -e "$repo/.claude" -a ! -e "$repo/.omp" -a ! -e "$repo/.git/hooks/pre-push"
expect "nothing installed: --commit succeeds" 0 in_dir "$repo" bash "$H/reinstall-hooks.sh" --commit
check "nothing installed: --commit says there is no committed guard" says "has no committed guard to refresh"
check "nothing installed: --commit adds none" test ! -e "$repo/.claude" -a ! -e "$repo/.omp"
expect "usage error" 2 bash "$H/reinstall-hooks.sh" --bogus
expect "--help" 0 bash "$H/reinstall-hooks.sh" --help
# shellcheck disable=SC2016  # expanded by bash -c
check "--help covers --commit and the exit codes" bash -c 'grep -q "^--commit also refreshes" "$1" && grep -q "^Exit codes:" "$1" && ! grep -q "pipefail" "$1"' _ "$out"
expect "install-claude-hook.sh --help" 0 bash "$H/install-claude-hook.sh" --help
# shellcheck disable=SC2016  # expanded by bash -c
check "install-claude-hook.sh --help ends with the exit codes" bash -c 'grep -q "2 usage error" "$1" && ! grep -q "pipefail" "$1"' _ "$out"

# ---------------------------------------------------------------- install everything
expect "install: --user" 0 bash "$H/install-claude-hook.sh" --user
expect "install: --project" 0 in_dir "$repo" bash "$H/install-claude-hook.sh" --project
expect "install: --commit" 0 in_dir "$repo" bash "$H/install-claude-hook.sh" --commit
expect "install: omp" 0 bash "$H/install-omp-hook.sh"
expect "install: git hook --block-force-push" 0 in_dir "$repo" bash "$H/install-git-hook.sh" --block-force-push
user_cmd=$(claude_cmd "$HOME/.claude/settings.json")       # what a running session loaded
proj_cmd=$(claude_cmd "$repo/.claude/settings.local.json")
com_cmd=$(claude_cmd "$repo/.claude/settings.json")
expect "installed --user hook allows git status" 0 call "$user_cmd" "git status"
expect "installed --user hook runs the guard" 2 call "$user_cmd" "forbidden"
expect "installed --commit hook allows git status" 0 call "$com_cmd" "git status"

# ---------------------------------------------------------------- a skills update changes the guard
printf '# v2\n' >>"$H/claude-guard.sh"
printf '# v2 pre-push\n' >>"$H/git-pre-push"
fix="bash $H/reinstall-hooks.sh"
expect "after update: --user hook blocks" 2 call "$user_cmd" "git status"
check "after update: --user block keeps the old text" says "the guard file changed"
check "after update: --user block names reinstall-hooks.sh" says "To install it: $fix and restart the session"
expect "after update: --project hook blocks" 2 call "$proj_cmd" "git status"
check "after update: --project block names reinstall-hooks.sh" says "To install it: $fix and restart the session"
expect "after update: --commit hook still allows git status (its own copy did not change)" 0 call "$com_cmd" "git status"
# shellcheck disable=SC2016  # expanded by bash -c
check "--commit settings name no skill folder of this machine" bash -c '! grep -qF ".agents/skills" "$1" && ! grep -qF "$2" "$1"' _ "$repo/.claude/settings.json" "$HOME"
omp_ad="$HOME/.omp/agent/hooks/pre/paperplane-guard.ts"
check "omp adapter (user) has the reinstall command baked in" grep -qF "const REINSTALL_HOOKS = \"$fix\";" "$omp_ad"
check "omp adapter (committed) leaves the reinstall command empty" grep -qxF 'const REINSTALL_HOOKS = "";' "$repo/.omp/hooks/pre/paperplane-guard.ts"
have_bun=0; command -v bun >/dev/null 2>&1 && have_bun=1
if [ "$have_bun" -eq 1 ]; then
  # install-omp-hook.sh runs its own copy of the guard: an update leaves it on the old one until reinstalled
  check "after update: omp still runs its old copy" bash -c "$(declare -f omp_call); repo='$repo'; omp_call '$omp_ad' 'git status' | grep -qx allow"
  printf '# edited\n' >>"$HOME/.omp/agent/hooks/pre/paperplane-guard.sh"
  check "an edited omp copy blocks and names reinstall-hooks.sh" bash -c "$(declare -f omp_call); repo='$repo'; omp_call '$omp_ad' 'git status' | grep -qF 'changed since it was installed' && omp_call '$omp_ad' 'git status' | grep -qF 'To install it: $fix and restart the session'"
else
  echo "skip omp adapter calls: bun not installed"
fi

# ---------------------------------------------------------------- --dry-run
old_sha=$(sha_of "$repo/.claude/hooks/paperplane-guard.sh"); new_sha=$(sha_of "$H/claude-guard.sh")
differs="has a committed guard: differs from this skill folder's guard (committed sha256 $old_sha, skill folder $new_sha)"
before=$(snapshot); committed_before=$(committed_files)
expect "--dry-run succeeds" 0 in_dir "$repo/sub" bash "$H/reinstall-hooks.sh" --dry-run
check "--dry-run lists the four installs that are not committed" test "$(grep -c '^would reinstall' "$out")" = 4
# shellcheck disable=SC2016  # expanded by bash -c
check "--dry-run keeps the scope flags" bash -c 'grep -q "install-claude-hook.sh --user$" "$1" && grep -q "install-claude-hook.sh --project$" "$1" && ! grep -q "install-claude-hook.sh --commit$" "$1" && grep -q "install-omp-hook.sh$" "$1" && grep -q "install-git-hook.sh$" "$1"' _ "$out"
check "--dry-run says the committed guard differs" says "$differs"
check "--dry-run says the committed guard updates by pulling" says "left as it is: it updates by pulling"
expect "--dry-run --commit succeeds" 0 in_dir "$repo/sub" bash "$H/reinstall-hooks.sh" --dry-run --commit
check "--dry-run --commit lists all five installs" test "$(grep -c '^would reinstall' "$out")" = 5
check "--dry-run --commit prints the old hash" says "old sha256: $old_sha"
check "--dry-run --commit prints the new hash" says "new sha256: $new_sha"
check "--dry-run changes nothing" test "$(snapshot)" = "$before"

# ---------------------------------------------------------------- reinstall
expect "reinstall from a subdirectory" 0 in_dir "$repo/sub" bash "$H/reinstall-hooks.sh"
check "reinstall ran the four installers that are not committed" test "$(grep -c '^reinstalling' "$out")" = 4
check "reinstall leaves the committed files byte-identical" test "$(committed_files)" = "$committed_before"
check "reinstall says the committed guard differs" says "$differs"
check "reinstall says the committed guard updates by pulling" says "left as it is: it updates by pulling"
check "reinstall does not ask to commit anything" says_not "commit them in a PR"
check "after reinstall: git hook is the updated one" grep -qxF '# v2 pre-push' "$repo/.git/hooks/pre-push"
check "after reinstall: omp guard copy is the updated one" cmp -s "$H/claude-guard.sh" "$HOME/.omp/agent/hooks/pre/paperplane-guard.sh"
expect "after reinstall: --user hook allows git status" 0 call "$(claude_cmd "$HOME/.claude/settings.json")" "git status"
expect "after reinstall: --project hook allows git status" 0 call "$(claude_cmd "$repo/.claude/settings.local.json")" "git status"

# ---------------------------------------------------------------- reinstall --commit
expect "reinstall --commit" 0 in_dir "$repo/sub" bash "$H/reinstall-hooks.sh" --commit
check "reinstall --commit ran all five installers" test "$(grep -c '^reinstalling' "$out")" = 5
# shellcheck disable=SC2016  # $-names are awk's and the outer shell's
check "reinstall --commit prints the old and new hash before it installs" awk -v o="old sha256: $old_sha" -v n="new sha256: $new_sha" \
  'index($0, o) { a = NR } index($0, n) { b = NR } /^reinstalling the committed guard/ { c = NR } END { exit !(a && b && a < b && b < c) }' "$out"
check "reinstall --commit names the committed files to commit" says "commit them in a PR"
for f in "$HOME/.claude/settings.json" "$repo/.claude/settings.local.json" "$repo/.claude/settings.json"; do
  check "reinstall leaves one guard entry per matcher: ${f#"$work"/}" test "$(grep -c 'refusing to run unchecked' "$f")" = 2
done
expect "after reinstall: --user hook still runs the guard" 2 call "$(claude_cmd "$HOME/.claude/settings.json")" "forbidden"
expect "after reinstall: --commit hook allows git status" 0 call "$(claude_cmd "$repo/.claude/settings.json")" "git status"
check "after reinstall: committed guard is the updated one" cmp -s "$H/claude-guard.sh" "$repo/.claude/hooks/paperplane-guard.sh"
check "after reinstall: --block-force-push setting kept" test "$(git -C "$repo" config --get paperplane.blockForcePush)" = true
if [ "$have_bun" -eq 1 ]; then
  check "after reinstall: omp allows git status" bash -c "$(declare -f omp_call); repo='$repo'; omp_call '$omp_ad' 'git status' | grep -qx allow"
fi

committed_before=$(committed_files)
expect "reinstall with an up-to-date committed guard" 0 in_dir "$repo" bash "$H/reinstall-hooks.sh"
check "an up-to-date committed guard is reported as the same" says "has a committed guard: the same as this skill folder's guard (sha256 $new_sha)"
check "an up-to-date committed guard is not rewritten" test "$(committed_files)" = "$committed_before"

# ---------------------------------------------------------------- a committed guard and branches
# "start" commits the guard, "other" another version of it, "none" has no guard. The session started on "start".
br="$work/branches"; git init -q "$br"
git -C "$br" config user.name t; git -C "$br" config user.email t@example.com
git -C "$br" checkout -q -b none; git -C "$br" commit -q --allow-empty -m none
commit_guard() { # commit_guard <hooks folder> <branch>
  (cd "$br" && git checkout -q -b "$2" && bash "$1/install-claude-hook.sh" --commit >/dev/null \
    && git add .claude .omp && git commit -q -m "$2")
}
cp -R "$S" "$work/other-skill"; printf '# another version\n' >>"$work/other-skill/hooks/claude-guard.sh"
expect "branches: commit the guard" 0 commit_guard "$H" start
expect "branches: commit another version" 0 commit_guard "$work/other-skill/hooks" other
session=$(git -C "$br" show start:.claude/settings.json >"$work/start.json" && claude_cmd "$work/start.json")
in_session() { # in_session <branch> <hook command>: switches, then runs the hook through /bin/sh
  git -C "$br" checkout -q "$1" || return 99
  printf '{"tool_name":"Bash","tool_input":{"command":"git switch develop"}}' | CLAUDE_PROJECT_DIR="$br" /bin/sh -c "$2"
}
restart_advice() { # restart_advice <file>: the message says to restart or switch back, and does not say to install
  grep -qF "This branch probably has another version of the guard, or none. Restart the session" "$1" \
    && grep -qF "switch back to the previous branch in your own terminal" "$1" \
    && grep -qF "Do not reinstall the guard" "$1" \
    && ! grep -qE "reinstall-hooks|install-claude-hook|To install it|nstall it again" "$1"
}
expect "branches: the session's own branch is allowed" 0 in_session start "$session"
expect "branches: another version of the guard blocks" 2 in_session other "$session"
check "branches: another version: says the guard changed" says "the guard file changed"
check "branches: another version: says to restart, not to reinstall" restart_advice "$out"
expect "branches: another version: allowed after a restart" 0 in_session other "$(claude_cmd "$br/.claude/settings.json")"
expect "branches: no guard blocks" 2 in_session none "$session"
check "branches: no guard: says the guard is missing" says "paperplane guard missing; refusing to run unchecked"
check "branches: no guard: says to restart, not to reinstall" restart_advice "$out"
expect "branches: allowed again after switching back" 0 in_session start "$session"
if [ "$have_bun" -eq 1 ]; then
  omp_session() { # omp_session <branch>: loads the adapter on "start", then switches and calls it
    git -C "$br" checkout -q start && bun -e 'const [f, cwd, branch] = process.argv.slice(1); let h;
      (await import(f)).default({ on: (e, fn) => { if (e === "tool_call") h = fn; } });
      if (Bun.spawnSync(["git", "-C", cwd, "checkout", "-q", branch]).exitCode !== 0) throw new Error("checkout failed");
      const r = await h({ toolName: "bash", input: { command: "git switch develop" } }, { cwd });
      console.log(r?.block ? "block: " + r.reason : "allow");' "$br/.omp/hooks/pre/paperplane-guard.ts" "$br" "$1"
  }
  expect "branches (omp): the session's own branch" 0 omp_session start
  check "branches (omp): the session's own branch is allowed" grep -qx allow "$out"
  expect "branches (omp): another version of the guard" 0 omp_session other
  check "branches (omp): another version blocks" grep -q '^block: paperplane guard: the guard file changed' "$out"
  check "branches (omp): another version: says to restart, not to reinstall" restart_advice "$out"
  expect "branches (omp): no guard" 0 omp_session none
  check "branches (omp): no guard blocks" grep -q '^block: paperplane guard: the guard script was not found' "$out"
  check "branches (omp): no guard: says to restart, not to reinstall" restart_advice "$out"
fi
git -C "$br" checkout -q other
h3="$work/home3"; mkdir -p "$h3"
expect "only a committed guard: reinstall" 0 in_dir "$br" env HOME="$h3" bash "$H/reinstall-hooks.sh"
check "only a committed guard: reported" says "has a committed guard: differs"
# shellcheck disable=SC2016  # expanded by bash -c
check "only a committed guard: no installer ran, no restart asked" bash -c '! grep -qE "^reinstalling|restart|nothing to do" "$1"' _ "$out"
check "only a committed guard: the working tree is clean" test -z "$(git -C "$br" status --porcelain)"

# ---------------------------------------------------------------- only what is installed
h2="$work/home2"; mkdir -p "$h2"
expect "only --user installed: install" 0 env HOME="$h2" bash "$H/install-claude-hook.sh" --user
expect "only --user installed: reinstall outside a repo" 0 in_dir "$work/outside" env HOME="$h2" bash "$H/reinstall-hooks.sh"
check "only --user installed: one installer ran" test "$(grep -c '^reinstalling' "$out")" = 1
check "only --user installed: omp not installed" test ! -e "$h2/.omp"
check "only --user installed: nothing written outside HOME" test -z "$(ls -A "$work/outside")"

# ---------------------------------------------------------------- a failing installer
printf '{ broken "paperplane guard missing; refusing to run unchecked"\n' >"$HOME/.claude/settings.json"
expect "a failing installer makes reinstall fail" 1 in_dir "$repo" bash "$H/reinstall-hooks.sh"
check "the failure is named" says "FAILED: the Claude Code hook (--user)"
check "the other installs are still refreshed" test "$(grep -c '^reinstalling' "$out")" = 4

echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
