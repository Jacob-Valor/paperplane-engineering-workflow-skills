#!/usr/bin/env bash
# Re-runs the installer of every paperplane hook already installed here, from this skill folder, after a
# skills update (pnpm dlx skills update -g) changed the guard and the pinned hash blocks every tool call.
# Usage: bash hooks/reinstall-hooks.sh [--dry-run] [--commit]
# Looks for, and re-runs the installer with the same scope, only these:
#   Claude Code --user     $HOME/.claude/settings.json holds the guard hook
#   Claude Code --project  <repo>/.claude/settings.local.json holds the guard hook
#   omp                    <omp agent dir>/hooks/pre/paperplane-guard.ts (PI_CODING_AGENT_DIR, default ~/.omp/agent)
#   git pre-push           the repo's pre-push hook is the paperplane one
# <repo> is the git repo of the current directory. Nothing that is not installed gets installed.
# A guard committed to <repo> (.claude/settings.json holds the hook, or .claude/hooks/paperplane-guard.sh exists)
# updates by pulling: this only says whether it is the same as this skill folder's guard. Hashes cannot tell
# which of the two is newer, so rewriting it could undo a teammate's update.
# --commit also refreshes that committed guard from this skill folder, after printing the old and new hash.
# --dry-run prints the same decisions and changes nothing. Restart Claude Code / omp afterwards.
# Exit codes: 0 done (or nothing installed) · 1 an installer failed · 2 usage error
set -uo pipefail

dry=0
commit=0
for arg in "$@"; do
  case "$arg" in
    --dry-run) dry=1 ;;
    --commit) commit=1 ;;
    -h|--help) sed -n '2,16p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown argument: $arg"; exit 2 ;;
  esac
done

here=$(cd "$(dirname "$0")" && pwd)
# what install-claude-hook.sh treats as its own entry
ours='paperplane-shipping-changes/hooks/claude-guard\.sh|\.claude/hooks/paperplane-guard\.sh|paperplane guard missing; refusing to run unchecked'
has_hook() { [ -f "$1" ] && grep -qE "$ours" "$1"; }
sha_of() { # sha_of <file>: its SHA-256, or nothing when no tool can compute it
  local h
  h=$({ sha256sum 2>/dev/null || shasum -a 256 2>/dev/null; } <"$1")
  printf '%s' "${h%% *}"
}

found=0
ran=0
failed=0
committed=0
redo() { # redo <what> <installer> [args...]
  local what=$1; shift
  found=1
  ran=1
  if [ "$dry" -eq 1 ]; then
    echo "would reinstall $what: bash $here/$*"
    return
  fi
  echo "reinstalling $what: bash $here/$*"
  bash "$here/$1" "${@:2}" | sed 's/^/  /'
  [ "${PIPESTATUS[0]}" -eq 0 ] || { failed=1; echo "FAILED: $what"; }
}

if [ -n "${HOME:-}" ] && has_hook "$HOME/.claude/settings.json"; then
  redo "the Claude Code hook (--user)" install-claude-hook.sh --user
fi

root=$(git rev-parse --show-toplevel 2>/dev/null) || root=
if [ -n "$root" ]; then
  cd "$root" || exit 1
  if has_hook "$root/.claude/settings.local.json"; then
    redo "the Claude Code hook in $root (--project)" install-claude-hook.sh --project
  fi
  if has_hook "$root/.claude/settings.json" || [ -f "$root/.claude/hooks/paperplane-guard.sh" ]; then
    found=1
    new=$(sha_of "$here/claude-guard.sh")
    if [ -f "$root/.claude/hooks/paperplane-guard.sh" ]; then
      old=$(sha_of "$root/.claude/hooks/paperplane-guard.sh")
      if [ -z "$old" ] || [ -z "$new" ]; then state="not compared with this skill folder's guard (needs sha256sum or shasum)"
      elif [ "$old" = "$new" ]; then state="the same as this skill folder's guard (sha256 $new)"
      else state="differs from this skill folder's guard (committed sha256 $old, skill folder $new)"; fi
    else
      old=none
      state="its file .claude/hooks/paperplane-guard.sh is missing"
    fi
    echo "$root has a committed guard: $state"
    if [ "$commit" -eq 1 ]; then
      echo "  old sha256: ${old:-unknown}"
      echo "  new sha256: ${new:-unknown}"
      redo "the committed guard in $root (--commit)" install-claude-hook.sh --commit
      committed=1
    else
      echo "  left as it is: it updates by pulling (--commit rewrites it from this skill folder)"
    fi
  elif [ "$commit" -eq 1 ]; then
    echo "$root has no committed guard to refresh; install-claude-hook.sh --commit adds one"
  fi
  hooks=$(git rev-parse --git-path hooks 2>/dev/null) || hooks=.git/hooks
  case "$hooks" in /*) ;; *) hooks="$root/$hooks" ;; esac
  if grep -qxF '# paperplane-pre-push' "$hooks/pre-push" 2>/dev/null; then
    # the hook is already in core.hooksPath, so installing there was chosen once (--global-hooks-path if shared)
    if [ -n "$(git config --get core.hooksPath)" ]; then
      redo "the git pre-push hook ($hooks/pre-push)" install-git-hook.sh --global-hooks-path
    else
      redo "the git pre-push hook ($hooks/pre-push)" install-git-hook.sh
    fi
  fi
else
  echo "not inside a git repo: only the per-machine hooks are checked (cd into a repo to refresh its hooks too)"
fi

omp_dir="${PI_CODING_AGENT_DIR:-${HOME:-}/.omp/agent}/hooks/pre"
if [ -f "$omp_dir/paperplane-guard.ts" ]; then
  redo "the omp hook ($omp_dir)" install-omp-hook.sh
fi

if [ "$found" -eq 0 ]; then
  echo "no paperplane hooks installed here; nothing to do"
elif [ "$failed" -ne 0 ]; then
  echo "some hooks were not reinstalled; fix the errors above and run this again"
  exit 1
elif [ "$dry" -eq 0 ] && [ "$ran" -eq 1 ]; then
  echo "done; restart Claude Code and omp so they load the updated hooks"
  if [ "$committed" -eq 1 ]; then
    echo "the committed guard changed tracked files in $root: commit them in a PR (they need a code owner's review)"
  fi
fi
