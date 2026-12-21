#!/usr/bin/env bash
# Runs the same rules as the "PR body is complete" step of the CI job `standard / checks`, before `gh pr ready`
# (CI skips drafts; this script checks the body as if the PR were ready).
# Usage: bash scripts/check-pr-body.sh [--mobile|--no-mobile] <body-file | --pr N>
# Without a flag, the repo is treated as an app repo when .github/workflows/standard.yml sets `mobile: true`.
# Exit codes: 0 complete · 1 incomplete · 2 usage error
# Mirrors that step of standard-checks.yml on the guide's `develop` branch. Repos pinned to an older tag (`@v1`
# today) may run an older, looser step; tests/drift/check.sh compares the pinned file with develop and runs this
# script and develop's step on the same bodies.
set -uo pipefail

mobile=""
src=""
pr=""
while [ $# -gt 0 ]; do
  case "$1" in
    --mobile) mobile=true ;;
    --no-mobile) mobile=false ;;
    --pr) pr="${2:-}"; shift ;;
    -h|--help) sed -n '2,5p' "$0"; exit 0 ;;
    *) src="$1" ;;
  esac
  shift
done

if [ -n "$pr" ]; then
  BODY=$(gh pr view "$pr" --json body --jq .body) || { echo "gh pr view $pr failed"; exit 2; }
elif [ -n "$src" ] && [ -f "$src" ]; then
  BODY=$(cat "$src")
else
  echo "usage: bash scripts/check-pr-body.sh [--mobile|--no-mobile] <body-file | --pr N>"; exit 2
fi

if [ -z "$mobile" ]; then
  mobile=false
  grep -Eq '^[[:space:]]*mobile:[[:space:]]*true' .github/workflows/standard.yml 2>/dev/null && mobile=true
fi

# Every check below reads the body as sent, the way the CI step does: only a <!-- ... --> that opens and closes
# on one line is dropped (greedy, so text between two comments on a line goes too); a multi-line comment stays.
# No CR stripping: every later check treats a trailing CR as [[:space:]], so CRLF bodies behave the same.
fail=0
section() { printf '%s' "$BODY" | awk -v h="## $1" 'index($0,h)==1{f=1;next} /^## /{f=0} f' | sed -e 's/<!--.*-->//g' -e '/^[[:space:]]*$/d'; }

# >/dev/null, not -q: under pipefail an early grep exit could SIGPIPE the producer and fail the pipeline
section 'How I verified it' | grep -vE '^- (Commands|iOS|Android|Screenshots):[[:space:]]*$' >/dev/null \
  || { echo "MISSING: 'How I verified it' is empty"; fail=1; }
[ -n "$(section 'Risk')" ] || { echo "MISSING: 'Risk' is empty"; fail=1; }
# shellcheck disable=SC2015 # report when either test fails; the || must cover both
printf '%s' "$BODY" | grep -Eq '^AI-assisted: *(yes|no)' && ! printf '%s' "$BODY" | grep -Eq '^AI-assisted: *yes */ *no' \
  || { echo "MISSING: 'AI-assisted: yes' or 'AI-assisted: no' line (the template placeholder does not count)"; fail=1; }

# Same text as the CI step, so tests/drift/check.sh can compare the two.
pending_re='^(pending|todo|tbd|not (yet )?(verified|tested|checked|run|done))([^a-z]|$)'
if [ "$mobile" = "true" ]; then
  device=0
  for p in iOS Android; do
    line=$(printf '%s' "$BODY" | grep -E "^- $p:" | head -1 | sed -e 's/<!--.*-->//' -e "s/^- $p:[[:space:]]*//")
    [ -n "$line" ] || { echo "MISSING: '- $p:' line is empty; name the device/simulator or write 'not a mobile change'"; fail=1; }
    if printf '%s' "$line" | sed -e 's/^[*_`[:space:]]*//' | grep -Eqi "$pending_re"; then
      echo "NOT DONE: '- $p:' says the check is not done. Run it, or keep the PR draft until it is."; fail=1
    fi
    printf '%s' "$line" | grep -qi 'not a mobile change' || device=1
  done
  # CI warns here and does not fail (yet).
  if [ "$device" = 1 ] && ! printf '%s' "$BODY" | grep -Eqi '!\[|<img |<video |user-attachments/'; then
    echo "WARNING: a mobile change with no screenshot or recording in the body; attach one per platform under 'Screenshots'"
  fi
fi

# Not checked by CI, but part of "ready" in the guide:
section 'Risk' | grep -qiE 'not done|not yet|no .* (yet|done)|n/a' \
  || echo "WARNING: Risk does not say what is not done"

[ "$fail" -eq 0 ] && echo "OK: body passes 'PR body is complete' (mobile=$mobile)"
exit "$fail"
