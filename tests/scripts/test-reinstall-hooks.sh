#!/usr/bin/env bash
# Tests for hooks/reinstall-hooks.sh and the "guard file changed" message that names it.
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

# ---------------------------------------------------------------- nothing installed
expect "nothing installed: reinstall succeeds" 0 in_dir "$repo" bash "$H/reinstall-hooks.sh"
check "nothing installed: says so" says "nothing to do"
check "nothing installed: installs nothing" test ! -e "$HOME/.claude" -a ! -e "$HOME/.omp" -a ! -e "$repo/.claude" -a ! -e "$repo/.omp" -a ! -e "$repo/.git/hooks/pre-push"
expect "usage error" 2 bash "$H/reinstall-hooks.sh" --bogus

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
cp "$H/claude-guard.sh" "$repo/.claude/hooks/paperplane-guard.sh"  # a pull brought the new committed guard
fix="bash $H/reinstall-hooks.sh"
expect "after update: --user hook blocks" 2 call "$user_cmd" "git status"
check "after update: --user block keeps the old text" says "the guard file changed"
check "after update: --user block names reinstall-hooks.sh" says "To install it: $fix and restart the session"
expect "after update: --project hook blocks" 2 call "$proj_cmd" "git status"
check "after update: --project block names reinstall-hooks.sh" says "To install it: $fix and restart the session"
expect "after update: --commit hook blocks" 2 call "$com_cmd" "git status"
check "after update: --commit block names reinstall-hooks.sh or a pull" says "To install it: $fix in this repo (or pull the updated .claude/settings.json) and restart the session"
# shellcheck disable=SC2016  # expanded by bash -c
check "--commit settings name the skill folder from \$HOME, not this machine's home" bash -c 'grep -qF "\$HOME/.agents/skills/paperplane-shipping-changes/hooks/reinstall-hooks.sh" "$1" && ! grep -qF "$2" "$1"' _ "$repo/.claude/settings.json" "$HOME/.agents"
omp_ad="$HOME/.omp/agent/hooks/pre/paperplane-guard.ts"
check "omp adapter (user) has the reinstall command baked in" grep -qF "const REINSTALL_HOOKS = \"$fix\";" "$omp_ad"
check "omp adapter (committed) leaves the reinstall command empty" grep -qxF 'const REINSTALL_HOOKS = "";' "$repo/.omp/hooks/pre/paperplane-guard.ts"
have_bun=0; command -v bun >/dev/null 2>&1 && have_bun=1
if [ "$have_bun" -eq 1 ]; then
  # install-omp-hook.sh runs its own copy of the guard: an update leaves it on the old one until reinstalled
  check "after update: omp still runs its old copy" bash -c "$(declare -f omp_call); repo='$repo'; omp_call '$omp_ad' 'git status' | grep -qx allow"
  printf '# edited\n' >>"$HOME/.omp/agent/hooks/pre/paperplane-guard.sh"
  check "an edited omp copy blocks and names reinstall-hooks.sh" bash -c "$(declare -f omp_call); repo='$repo'; omp_call '$omp_ad' 'git status' | grep -qF 'changed since it was installed' && omp_call '$omp_ad' 'git status' | grep -qF 'To install it: $fix and restart the session'"
  check "after update: committed omp adapter names reinstall-hooks.sh or a pull" bash -c "$(declare -f omp_call); repo='$repo'; omp_call '$repo/.omp/hooks/pre/paperplane-guard.ts' 'git status' | grep -qF 'reinstall-hooks.sh in this repo (or pull the updated .omp/hooks/pre/paperplane-guard.ts) and restart the session'"
else
  echo "skip omp adapter calls: bun not installed"
fi

# ---------------------------------------------------------------- --dry-run
before=$(snapshot)
expect "--dry-run succeeds" 0 in_dir "$repo/sub" bash "$H/reinstall-hooks.sh" --dry-run
check "--dry-run lists all five installs" test "$(grep -c '^would reinstall' "$out")" = 5
# shellcheck disable=SC2016  # expanded by bash -c
check "--dry-run keeps the scope flags" bash -c 'grep -q "install-claude-hook.sh --user$" "$1" && grep -q "install-claude-hook.sh --project$" "$1" && grep -q "install-claude-hook.sh --commit$" "$1" && grep -q "install-omp-hook.sh$" "$1" && grep -q "install-git-hook.sh$" "$1"' _ "$out"
check "--dry-run changes nothing" test "$(snapshot)" = "$before"

# ---------------------------------------------------------------- reinstall
expect "reinstall from a subdirectory" 0 in_dir "$repo/sub" bash "$H/reinstall-hooks.sh"
check "reinstall ran all five installers" test "$(grep -c '^reinstalling' "$out")" = 5
check "reinstall names the committed files to commit" says "commit them in a PR"
for f in "$HOME/.claude/settings.json" "$repo/.claude/settings.local.json" "$repo/.claude/settings.json"; do
  check "reinstall leaves one guard entry per matcher: ${f#"$work"/}" test "$(grep -c 'refusing to run unchecked' "$f")" = 2
done
expect "after reinstall: --user hook allows git status" 0 call "$(claude_cmd "$HOME/.claude/settings.json")" "git status"
expect "after reinstall: --user hook still runs the guard" 2 call "$(claude_cmd "$HOME/.claude/settings.json")" "forbidden"
expect "after reinstall: --project hook allows git status" 0 call "$(claude_cmd "$repo/.claude/settings.local.json")" "git status"
expect "after reinstall: --commit hook allows git status" 0 call "$(claude_cmd "$repo/.claude/settings.json")" "git status"
check "after reinstall: committed guard is the updated one" cmp -s "$H/claude-guard.sh" "$repo/.claude/hooks/paperplane-guard.sh"
check "after reinstall: git hook is the updated one" grep -qxF '# v2 pre-push' "$repo/.git/hooks/pre-push"
check "after reinstall: --block-force-push setting kept" test "$(git -C "$repo" config --get paperplane.blockForcePush)" = true
check "after reinstall: omp guard copy is the updated one" cmp -s "$H/claude-guard.sh" "$HOME/.omp/agent/hooks/pre/paperplane-guard.sh"
if [ "$have_bun" -eq 1 ]; then
  check "after reinstall: omp allows git status" bash -c "$(declare -f omp_call); repo='$repo'; omp_call '$omp_ad' 'git status' | grep -qx allow"
fi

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
check "the other installs are still refreshed" test "$(grep -c '^reinstalling' "$out")" = 5

echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
