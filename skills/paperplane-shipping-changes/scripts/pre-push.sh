#!/usr/bin/env bash
# Checks a branch before every `git push` in a paperplanehq repo.
# Usage: bash scripts/pre-push.sh [base-ref] [commit]   (default base: origin/develop; default commit: HEAD)
#   base-ref  <remote>/<branch> is fetched from that remote first
#   commit  check that commit instead of the checked-out branch (the git pre-push hook passes each pushed ref's
#           commit, so a branch you are not on gets the same checks)
# Exit codes: 0 safe to push · 1 blocked, do not push · 2 not runnable here ·
#             3 gitleaks missing: check each printed file:line hit with the user before pushing
set -uo pipefail

base="${1:-origin/develop}"
head="${2:-HEAD}"
fail=0
block() { echo "BLOCKED: $*"; fail=1; }

git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "not a git repository"; exit 2; }

if [ "$head" = HEAD ]; then
  branch=$(git symbolic-ref --quiet --short HEAD) || { echo "BLOCKED: detached HEAD; switch to your branch"; exit 1; }
  case "$branch" in
    develop|uat|main) block "on '$branch'; work on a feature/fix/chore branch and open a PR" ;;
  esac
else
  git rev-parse --verify --quiet "$head^{commit}" >/dev/null || { echo "commit '$head' not found"; exit 2; }
  branch=$head
fi

email=$(git config --get user.email || true)
if [ -z "$email" ]; then
  block "git user.email is not set"
else
  echo "identity: $(git config --get user.name || echo '?') <$email> from $(git config --show-origin --get user.email | cut -f1)"
  echo "          confirm this is the human you work for"
fi

# Fetch only the base branch: a full fetch of every branch and tag costs seconds on each push.
# <remote>/<branch> fetches from that remote (the hook passes the remote being pushed to, not always origin).
base_remote=${base%%/*}
if [ "$base_remote" != "$base" ] && git remote | grep -qxF -- "$base_remote"; then
  git fetch --quiet "$base_remote" "${base#*/}" 2>/dev/null
else
  base_remote=origin; git fetch --quiet origin 2>/dev/null
fi || echo "warning: git fetch $base_remote failed; checking against the local $base"
git rev-parse --verify --quiet "$base" >/dev/null || { echo "base '$base' not found"; exit 2; }

# Files the branch adds or changes (a deletion is a cleanup, not a problem).
files=$(git diff --name-only --diff-filter=d "$base...$head")
[ "$(git rev-list --count "$base..$head")" -gt 0 ] || echo "no commits ahead of $base"

if git cat-file -e "$head:pnpm-lock.yaml" 2>/dev/null || git ls-files --error-unmatch pnpm-lock.yaml >/dev/null 2>&1 \
   || printf '%s\n' "$files" | grep -qx 'pnpm-lock.yaml'; then
  bad=$(printf '%s\n' "$files" | grep -E '(^|/)(package-lock\.json|yarn\.lock|bun\.lockb?)$' || true)
  [ -n "$bad" ] && block "second lockfile in this pnpm repo: $(printf '%s\n' "$bad" | tr '\n' ' ')"
fi

# Every commit counts here: a .env added and removed again is still in the pushed history. --cc lists the files a
# merge commit adds itself (plain --name-only lists none for a merge); the net diff is checked too.
envs=$({ git log --cc --name-only --diff-filter=d --format= "$base..$head"; printf '%s\n' "$files"; } | grep -E '(^|/)\.env(\..+)?$' | grep -vE '(^|/)\.env(\.(example|sample|template|dist)|\..+\.example)$' | sort -u || true)
[ -n "$envs" ] && block ".env file in the commits: $(printf '%s\n' "$envs" | tr '\n' ' ')"

# Build output only counts at the repo root or next to a package.json (src/build/ is source).
is_build() { # is_build <path>
  local -a parts; local j=0 pre=""
  IFS=/ read -r -a parts <<EOF
$1
EOF
  while [ "$j" -lt $((${#parts[@]}-1)) ]; do
    case "${parts[j]}" in
      dist|coverage|build)
        { [ -z "$pre" ] || git cat-file -e "$head:${pre}package.json" 2>/dev/null; } && return 0 ;;
    esac
    pre="$pre${parts[j]}/"; j=$((j+1))
  done
  return 1
}
built=""
while IFS= read -r f; do
  [ -n "$f" ] && is_build "$f" && built="$built $f"
done <<EOF
$files
EOF

# Conflict markers added on this branch: a merge committed with them still in (by hand or after a resolution).
# Only added lines count, so a marker-like example already on the base is not flagged.
conflicted=$(git diff --no-color -U0 "$base...$head" | awk '
  /^\+\+\+ b\// { f = substr($0, 7) }
  /^\+(<<<<<<<+|>>>>>>>+|\|\|\|\|\|\|\|+)( |\r?$)/ { print f }' | sort -u)
[ -n "$conflicted" ] && block "conflict markers in the commits: $(printf '%s\n' "$conflicted" | tr '\n' ' ')"
[ -n "$built" ] && block "build output in the commits: $(echo "$built" | cut -c1-200)"

if command -v gitleaks >/dev/null 2>&1; then
  # mktemp, not a name built from $$: a guessable path in /tmp can be pre-created as a symlink
  gl_out=$(mktemp "${TMPDIR:-/tmp}/pre-push-gitleaks.XXXXXX") || exit 1
  trap 'rm -f "$gl_out"' EXIT
  if gitleaks git --no-banner --redact --log-opts="$base..$head" . >"$gl_out" 2>&1; then
    echo "gitleaks: no leaks in $base..$head"
  elif grep -qE 'leaks found|Finding:' "$gl_out"; then
    grep -E 'leaks found|Finding|RuleID|File|Commit' "$gl_out" | head -20
    block "gitleaks found a secret; follow paperplane-secret-incidents, never repeat the value"
  else
    head -5 "$gl_out" | cut -c1-200
    block "gitleaks could not scan $base..$head (an error, not a finding); fix the error above and run it again"
  fi
else
  if [ "$fail" -eq 0 ]; then
    # The net diff (as file:line) and every pushed commit (as <sha> file:line): a secret added and removed again is
    # still in the pushed history, and --cc shows the lines a merge commit adds itself (a conflict resolution).
    # A commit's hit that the net diff already lists at the same file:line is printed once.
    sl="$(dirname "$0")/secret-lines.sh"
    net=$(git diff --no-color -U0 "$base...$head" | bash "$sl" | sort -u)
    per=$(git log -p --cc --no-color -U0 --format='commit %h' "$base..$head" | bash "$sl" | sort -u)
    hits=$({ printf '%s\n' "$net" | sed 's/^/N /'; printf '%s\n' "$per" | sed 's/^/C /'; } | awk '
      /^N ./ { seen[substr($0, 3)] = 1; print substr($0, 3); next }
      /^C ./ { r = substr($0, 3); fl = substr(r, index(r, " ") + 1); if (!(fl in seen)) print r }')
    echo "gitleaks not installed; added lines that name a key, secret, token or password (file:line only, never print them):"
    printf '%s\n' "${hits:-(none)}" | sed 's/^/  /'
    echo "check each hit with the user before pushing, or install gitleaks (brew install gitleaks) and run this again"
    exit 3
  fi
fi

[ "$fail" -eq 0 ] && echo "OK: safe to push $branch"
exit "$fail"
