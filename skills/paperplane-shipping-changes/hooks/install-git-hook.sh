#!/usr/bin/env bash
# Installs (or removes) the paperplane git pre-push hook in the current repo.
# Usage: bash hooks/install-git-hook.sh [--block-force-push] [--global-hooks-path] [--uninstall]
# Respects core.hooksPath. An existing pre-push hook that is not ours moves to
# pre-push.local and keeps running first. Running it again updates the hook.
# --block-force-push also blocks non-fast-forward pushes in this clone (for clones only
#   agents push from; people may rebase and force-push their own branches).
# --uninstall removes our hook (and then unsets that option) and puts pre-push.local back.
# --global-hooks-path allows a core.hooksPath outside this repo (a folder other repos
#   share, so the hook then runs for all of them); without it the install refuses.
# Exit codes: 0 done · 1 could not install · 2 usage error or not in a git repo
set -uo pipefail

usage() { sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'; }
uninstall=0
block_force=0
global_ok=0
for arg in "$@"; do
  case "$arg" in
    --uninstall) uninstall=1 ;;
    --block-force-push) block_force=1 ;;
    --global-hooks-path) global_ok=1 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "unknown argument: $arg"; usage; exit 2 ;;
  esac
done

marker='# paperplane-pre-push'
skill_dir=$(cd "$(dirname "$0")/.." && pwd)
src="$skill_dir/hooks/git-pre-push"

top=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "not inside a git work tree; cd into the repo first"; exit 2; }
cd "$top" || exit 2
hooks=$(git rev-parse --git-path hooks) || exit 2
case "$hooks" in /*) ;; *) hooks="$top/$hooks" ;; esac
hook="$hooks/pre-push"
chained="$hooks/pre-push.local"

ours() { [ -f "$1" ] && grep -qxF "$marker" "$1"; }

if [ "$uninstall" -eq 1 ]; then
  if ours "$hook"; then
    rm -f "$hook" && echo "removed $hook"
    git config --unset paperplane.blockForcePush 2>/dev/null || true
  elif [ -e "$hook" ]; then
    echo "$hook is not the paperplane hook; left it alone"
  else
    echo "no pre-push hook in $hooks"
  fi
  if [ -e "$chained" ] && [ ! -e "$hook" ]; then
    mv "$chained" "$hook" && echo "restored your previous hook to $hook"
  fi
  exit 0
fi

case "$(git config --get core.hooksPath)" in
  *.husky*)
    echo "this repo uses husky (core.hooksPath=$(git config --get core.hooksPath)); husky would skip or overwrite our hook."
    echo "add this line to .husky/pre-push instead: bash $(printf '%q' "$src") \"\$@\""
    exit 1 ;;
esac
real() { # real <path>: absolute, symlinks resolved for the part that exists
  local p=$1 rest=""
  while [ ! -d "$p" ]; do rest="/${p##*/}$rest"; p=${p%/*}; [ -n "$p" ] || p=/; done
  printf '%s%s\n' "$(cd -P "$p" && pwd)" "$rest"
}
if [ -n "$(git config --get core.hooksPath)" ] && [ "$global_ok" -eq 0 ]; then
  common=$(git rev-parse --git-common-dir) || exit 2
  case "$common" in /*) ;; *) common="$top/$common" ;; esac
  h=$(real "$hooks"); t=$(real "$top"); c=$(real "$common")
  case "$h/" in
    "$t/"*|"$c/"*) ;;
    *) echo "core.hooksPath ($hooks) is outside this repo; a hook there runs for every repo that uses that folder."
       echo "rerun with --global-hooks-path if that is what you want, or install it from .husky/ or the repo's own hooks folder"
       exit 1 ;;
  esac
fi
[ -f "$src" ] || { echo "missing $src; reinstall the skill"; exit 1; }
mkdir -p "$hooks" || { echo "cannot create $hooks"; exit 1; }

if [ -e "$hook" ] && ! ours "$hook"; then
  if [ -e "$chained" ]; then
    echo "both $hook and $chained exist and neither is ours; merge them by hand, then rerun"
    exit 1
  fi
  mv "$hook" "$chained" || { echo "cannot move $hook to $chained"; exit 1; }
  echo "moved your existing hook to $chained; it runs first on every push"
fi

tmp="$hook.tmp.$$"
written=0
while IFS= read -r line || [ -n "$line" ]; do
  printf '%s\n' "$line"
  if [ "$written" -eq 0 ] && [ "$line" = "set -uo pipefail" ]; then
    printf 'PAPERPLANE_SKILL_DIR=%q  # written by install-git-hook.sh\n' "$skill_dir"
    written=1
  fi
done <"$src" >"$tmp" || { rm -f "$tmp"; echo "cannot write $hook"; exit 1; }
# shellcheck disable=SC2015 # clean up and fail when either chmod or mv fails
chmod +x "$tmp" && mv "$tmp" "$hook" || { rm -f "$tmp"; echo "cannot write $hook"; exit 1; }
echo "installed $hook (skill: $skill_dir)"
if [ "$block_force" -eq 1 ]; then
  git config paperplane.blockForcePush true && echo "force-pushes are blocked in this clone"
fi
