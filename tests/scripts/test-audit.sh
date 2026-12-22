#!/usr/bin/env bash
# Behaviour tests for the repo-setup skill's audit.sh. Run: bash tests/scripts/run.sh
# A fake `gh` on PATH serves canned API responses; no network is used.
set -u
here=$(cd "$(dirname "$0")/../.." && pwd)
A="$here/skills/paperplane-repo-setup/scripts/audit.sh"
pass=0; fail=0
out=/tmp/pp-test-out.$$
expect() { # expect <name> <wanted-exit> <cmd...>
  local name=$1 want=$2; shift 2
  "$@" >"$out" 2>&1; local got=$?
  if [ "$got" -eq "$want" ]; then pass=$((pass+1)); echo "ok   $name"
  else fail=$((fail+1)); echo "FAIL $name: exit $got, wanted $want"; sed 's/^/     /' "$out"; fi
}
says() { # says <name> <regex>: the last expect's output has a line matching regex
  if grep -qE -- "$2" "$out"; then pass=$((pass+1)); echo "ok   $1"
  else fail=$((fail+1)); echo "FAIL $1: no line matching '$2'"; sed 's/^/     /' "$out"; fi
}

work=$(mktemp -d); trap 'rm -rf "$work" "$out"' EXIT
mkdir -p "$work/bin" "$work/api"
cat > "$work/bin/gh" <<'EOF'
#!/usr/bin/env bash
# Fake gh: `gh api [flags] <path>` prints $FAKE_GH/<path with / ? = & as _>.
# --jq applies jq -r like gh does; a missing file is a 404; <file>.err is printed as the error instead.
[ "${1:-}" = api ] || { echo "fake gh: only 'api' is supported" >&2; exit 1; }
shift
path="" filter=""
while [ $# -gt 0 ]; do
  case "$1" in
    --jq|-q) filter=$2; shift ;;
    -H|--header|-X|--method|-f|-F) shift ;;
    -*) ;;
    *) path=$1 ;;
  esac
  shift
done
file="$FAKE_GH/$(printf '%s' "$path" | tr '/?=&' '____')"
[ -f "$file.err" ] && { cat "$file.err" >&2; exit 1; }
[ -f "$file" ] || { echo "gh: Not Found (HTTP 404)" >&2; exit 1; }
if [ -n "$filter" ]; then jq -r "$filter" "$file"; else cat "$file"; fi
EOF
chmod +x "$work/bin/gh"
export FAKE_GH="$work/api" PATH="$work/bin:$PATH"
[ "$(command -v gh)" = "$work/bin/gh" ] || { echo "fake gh is not first on PATH; refusing to call the real gh"; exit 1; }

R=paperplanehq/demo-app
serve() { # serve <api path> <content>; content "" deletes the response (404)
  local f; f="$FAKE_GH/$(printf '%s' "$1" | tr '/?=&' '____')"
  if [ -n "$2" ]; then printf '%s\n' "$2" > "$f"; else rm -f "$f"; fi
}
names() { local n s=""; for n in "$@"; do s="$s${s:+,}{\"name\":\"$n\"}"; done; echo "[$s]"; }
rulesets() { local n s=""; for n in "$@"; do s="$s${s:+,}{\"name\":\"${n%%:*}\",\"enforcement\":\"${n#*:}\"}"; done; echo "[$s]"; } # rulesets name:enforcement...
settings() { # settings <auto_merge>
  echo "{\"default_branch\":\"develop\",\"allow_squash_merge\":true,\"allow_merge_commit\":true,\"allow_rebase_merge\":false,\"delete_branch_on_merge\":true,\"allow_auto_merge\":$1}"
}
WF=$(cat <<'EOF'
name: standard
on:
  pull_request:
    types: [opened, edited, synchronize, reopened, ready_for_review]
concurrency:
  group: standard-${{ github.event.pull_request.number || github.ref }}
  cancel-in-progress: true
jobs:
  standard:
    uses: paperplanehq/paperplane-engineering/.github/workflows/standard-checks.yml@v1
    with:
      mobile: true
EOF
)
ROOT=(AGENTS.md CLAUDE.md .env.example .github package.json pnpm-lock.yaml app.json src)
GUARD="$here/skills/paperplane-shipping-changes/hooks/claude-guard.sh"
# shellcheck disable=SC2016 # $CLAUDE_PROJECT_DIR must stay literal in the settings JSON
CLAUDE_SETTINGS='{"hooks":{"PreToolUse":[{"matcher":"Bash","hooks":[{"type":"command","command":"bash \"$CLAUDE_PROJECT_DIR/.claude/hooks/paperplane-guard.sh\""}]}]}}'
compliant() {
  rm -f "$FAKE_GH"/*
  serve "repos/$R" "$(settings true)"
  serve "repos/$R/branches?per_page=100" "$(names develop uat main feature/x)"
  serve "repos/$R/rulesets" "$(rulesets protect-develop-uat-main:active release-tags-owner-only:active)"
  serve "repos/$R/contents?ref=develop" "$(names "${ROOT[@]}")"
  serve "repos/$R/contents/.github?ref=develop" "$(names CODEOWNERS pull_request_template.md workflows)"
  serve "repos/$R/contents/.github/CODEOWNERS?ref=develop" "$(printf '# owners\n* @paperplanehq/leads @alice\n/ios/ @bob @carol # mobile\n')"
  serve "repos/$R/contents/.github/workflows/standard.yml?ref=develop" "$WF"
  serve "repos/$R/contents/.claude/settings.json?ref=develop" "$CLAUDE_SETTINGS"
  serve "repos/$R/contents/.claude/hooks/paperplane-guard.sh?ref=develop" "$(cat "$GUARD")"
  serve "repos/$R/contents/.omp/hooks/pre/paperplane-guard.ts?ref=develop" "$(cat "$here/skills/paperplane-shipping-changes/hooks/omp-guard.ts")"
  serve "repos/$R/contents/AGENTS.md?ref=develop" "$(printf '# AGENTS.md\n## AI agents\nLoad the paperplane-* skills before any git or gh work.\n')"
  serve "repos/$R/codeowners/errors?ref=develop" '{"errors":[]}'
  serve "repos/$R/rules/branches/develop" '[{"type":"pull_request"},{"type":"required_status_checks"}]'
}

compliant
expect "audit: compliant app repo passes" 0 bash "$A" "$R"
says "audit: compliant repo has no FAIL or WARN" '^summary: .* app=yes  [0-9]+ pass, 0 fail, 0 warn$'
says "audit: reports the pinned version" '^PASS  standard-workflow +calls standard-checks\.yml@v1$'
says "audit: app repo auto-detected from app.json" '^PASS  standard-mobile '

serve "repos/$R/contents/.github/workflows/standard.yml?ref=develop" "$(printf '%s\n' "$WF" | grep -v 'mobile: true')"
expect "audit: app repo without mobile: true fails" 1 bash "$A" "$R"
says "audit: names the mobile check" '^FAIL  standard-mobile '
expect "audit: --not-app skips the mobile check" 0 bash "$A" "$R" --not-app

compliant
serve "repos/$R/contents?ref=develop" "$(names AGENTS.md CLAUDE.md .env.example .github package.json pnpm-lock.yaml src)"
serve "repos/$R/contents/.github/workflows/standard.yml?ref=develop" "$(printf '%s\n' "$WF" | grep -v 'mobile: true')"
expect "audit: non-app repo needs no mobile: true" 0 bash "$A" "$R"
expect "audit: --app forces the mobile check" 1 bash "$A" "$R" --app

compliant
serve "repos/$R/contents/.github/CODEOWNERS?ref=develop" "$(printf '* @paperplanehq/leads @alice\n/api/ @bob\n')"
expect "audit: one-owner CODEOWNERS rule is a WARN only" 0 bash "$A" "$R"
says "audit: names the one-owner rule" '^WARN  codeowners .*one @owner for: /api/; the guide allows the CTO .*add a second code owner'
serve "repos/$R/contents/.github/CODEOWNERS?ref=develop" "$(printf '# template\n*   @pay-tbd\n')"
expect "audit: the template's CTO-only CODEOWNERS is a WARN only" 0 bash "$A" "$R"
says "audit: CTO-only CODEOWNERS warns" '^WARN  codeowners .*one @owner for: \*;'
serve "repos/$R/contents/.github/CODEOWNERS?ref=develop" "$(printf '* @alice @bob\r\n')"
expect "audit: two owners pass (CRLF)" 0 bash "$A" "$R"
says "audit: two owners pass" '^PASS  codeowners '
serve "repos/$R/contents/.github/CODEOWNERS?ref=develop" "$(printf '* @alice @bob\n/docs/\n/ios/ @carol\n')"
expect "audit: rule without an owner fails" 1 bash "$A" "$R"
says "audit: names the ownerless rule" '^FAIL  codeowners .*no @owner for: /docs/;'
serve "repos/$R/contents/.github/CODEOWNERS?ref=develop" "$(printf '# only comments\n\n')"
expect "audit: CODEOWNERS without rules fails" 1 bash "$A" "$R"
says "audit: names the empty CODEOWNERS" '^FAIL  codeowners .*no rules in \.github/CODEOWNERS'

compliant
serve "repos/$R/contents?ref=develop" "$(names "${ROOT[@]}" yarn.lock)"
expect "audit: yarn.lock fails" 1 bash "$A" "$R"
says "audit: names the extra lockfile" '^FAIL  pnpm-only .*yarn\.lock'

compliant
serve "repos/$R/contents?ref=develop" "$(names AGENTS.md CLAUDE.md .env.example .github package.json app.json)"
expect "audit: package.json without pnpm-lock.yaml fails" 1 bash "$A" "$R"
says "audit: names the missing lockfile" '^FAIL  file:pnpm-lock\.yaml '

compliant
serve "repos/$R" "$(settings false)"
expect "audit: auto-merge off is a WARN only (the CTO's choice)" 0 bash "$A" "$R"
says "audit: names the auto-merge setting" "^WARN  allow_auto_merge .*is false; the team convention is true .*the CTO's choice"
serve "repos/$R" "$(settings true | sed 's/"allow_rebase_merge":false/"allow_rebase_merge":true/')"
expect "audit: rebase merge on is a WARN only (the CTO's choice)" 0 bash "$A" "$R"
says "audit: names the rebase setting" "^WARN  allow_rebase_merge .*is true; the team convention is false .*the CTO's choice"
serve "repos/$R" "$(settings true | sed 's/"allow_squash_merge":true/"allow_squash_merge":false/')"
expect "audit: squash merge off still fails" 1 bash "$A" "$R"
says "audit: names the squash setting" '^FAIL  allow_squash_merge .*is false, want true'

compliant
serve "repos/$R/rulesets" "$(names release-tags-owner-only)"
expect "audit: missing ruleset fails" 1 bash "$A" "$R"
says "audit: names the ruleset check" '^FAIL  ruleset '

compliant
serve "repos/$R/branches?per_page=100" "$(names develop main)"
expect "audit: missing uat branch fails" 1 bash "$A" "$R"
says "audit: names the uat branch" '^FAIL  branch-uat '

compliant
serve "repos/$R/contents/.github?ref=develop" "$(names pull_request_template.md workflows)"
expect "audit: missing CODEOWNERS fails" 1 bash "$A" "$R"

compliant
serve "repos/$R/contents/.github/workflows/standard.yml?ref=develop" "$(printf '%s\n' "$WF" | sed 's/, ready_for_review//')"
expect "audit: missing ready_for_review fails (the file gets replaced)" 1 bash "$A" "$R"
says "audit: names the ready_for_review failure" '^FAIL  standard-ready_for_review '
says "audit: ready_for_review failure says to replace with the template" '^FAIL  standard-ready_for_review .*templates/standard.yml'

compliant
serve "repos/$R/contents/.github/workflows/standard.yml?ref=develop" "$(printf '%s\n' "$WF" | grep -vE '^concurrency:|^  (group|cancel-in-progress):')"
expect "audit: missing concurrency fails (the file gets replaced)" 1 bash "$A" "$R"
says "audit: names the concurrency failure" '^FAIL  standard-concurrency '
says "audit: concurrency failure says to replace with the template" '^FAIL  standard-concurrency .*templates/standard.yml'

compliant
serve "repos/$R/contents/.github/workflows/standard.yml?ref=develop" "$(printf '%s\n' "$WF" | sed 's/@v1/@develop/')"
expect "audit: workflow pinned to @develop fails" 1 bash "$A" "$R"
says "audit: shows the wrong ref and the fix" '^FAIL  standard-workflow .*@develop, want .*@v<N>; copy the @v1 pin'
serve "repos/$R/contents/.github/workflows/standard.yml?ref=develop" "$(printf '%s\n' "$WF" | sed 's/@v1/@main/')"
expect "audit: workflow pinned to another ref fails" 1 bash "$A" "$R"
says "audit: shows the other ref" '^FAIL  standard-workflow .*@main'
serve "repos/$R/contents/.github/workflows/standard.yml?ref=develop" "$(printf '%s\n' "$WF" | sed 's/@v1/@vnext/')"
expect "audit: @v without digits fails" 1 bash "$A" "$R"
serve "repos/$R/contents/.github/workflows/standard.yml?ref=develop" "$(printf '%s\n' "$WF" | sed 's/@v1/@v2/')"
expect "audit: a later major tag passes" 0 bash "$A" "$R"
says "audit: reports the later tag" '^PASS  standard-workflow +calls standard-checks\.yml@v2$'
serve "repos/$R/contents/.github/workflows/standard.yml?ref=develop" "$(printf '%s\n' "$WF" | sed 's/@v1/@v1.2.0/')"
expect "audit: a full version tag passes" 0 bash "$A" "$R"
serve "repos/$R/contents/.github/workflows/standard.yml?ref=develop" "$(printf '%s\n' "$WF" | sed 's#paperplanehq/paperplane-engineering#someone/fork#')"
expect "audit: a fork's standard-checks fails" 1 bash "$A" "$R"
serve "repos/$R/contents/.github/workflows/standard.yml?ref=develop" "$(printf '%s\n' "$WF" | grep -v 'uses:')"
expect "audit: no standard-checks call fails" 1 bash "$A" "$R"
says "audit: says the call is missing" '^FAIL  standard-workflow .*does not call .*copy the @v1 pin'

compliant
serve "repos/$R/contents/.claude/settings.json?ref=develop" '{"permissions":{"allow":["Bash(pnpm test)"]}}'
expect "audit: settings.json without the guard hook fails" 1 bash "$A" "$R"
says "audit: names the claude-guard check" '^FAIL  claude-guard .*settings\.json'

compliant
serve "repos/$R/contents/.claude/settings.json?ref=develop" ""
expect "audit: missing .claude/settings.json fails" 1 bash "$A" "$R"
says "audit: names the missing settings file" '^FAIL  claude-guard .*settings\.json'

compliant
serve "repos/$R/contents/.claude/hooks/paperplane-guard.sh?ref=develop" ""
expect "audit: missing vendored guard fails" 1 bash "$A" "$R"
says "audit: names the missing guard script" '^FAIL  claude-guard .*paperplane-guard\.sh'

compliant
serve "repos/$R/contents/.claude/hooks/paperplane-guard.sh?ref=develop" "$(sed 's/merge/MERGE/' "$GUARD")"
expect "audit: outdated vendored guard is a WARN only" 0 bash "$A" "$R"
says "audit: a differing guard: update the skills before refreshing" '^WARN  claude-guard-current .*skills update -g and this audit again, and only if it still differs .*install-claude-hook\.sh --commit'

compliant
serve "repos/$R/contents/.omp/hooks/pre/paperplane-guard.ts?ref=develop" ""
expect "audit: missing omp adapter is a WARN only" 0 bash "$A" "$R"
says "audit: names the missing omp adapter" '^WARN  omp-guard '

compliant
serve "repos/$R/contents/AGENTS.md?ref=develop" "$(printf '# AGENTS.md\nSee paperplanehq/paperplane-engineering.\n')"
expect "audit: AGENTS.md without the skills is a WARN only" 0 bash "$A" "$R"
says "audit: names the AGENTS.md skills warning" '^WARN  agents-skills '

compliant
serve "repos/$R/rulesets" "$(rulesets protect-develop-uat-main:disabled release-tags-owner-only:active)"
expect "audit: disabled ruleset fails" 1 bash "$A" "$R"
says "audit: says the ruleset is not active" '^FAIL  ruleset .*disabled'
serve "repos/$R/rulesets" "$(rulesets protect-develop-uat-main:evaluate)"
expect "audit: evaluate-only ruleset fails" 1 bash "$A" "$R"

compliant
serve "repos/$R/contents/.github?ref=develop" "$(names pull_request_template.md workflows)"
serve "repos/$R/contents?ref=develop" "$(names "${ROOT[@]}" CODEOWNERS)"
serve "repos/$R/contents/CODEOWNERS?ref=develop" "* @a @b"
expect "audit: root CODEOWNERS is accepted" 0 bash "$A" "$R"
says "audit: reports the root CODEOWNERS" '^PASS  codeowners .*CODEOWNERS'
serve "repos/$R/contents/CODEOWNERS?ref=develop" "* @a"
expect "audit: one-owner root CODEOWNERS is a WARN only" 0 bash "$A" "$R"
says "audit: one-owner root CODEOWNERS warns" '^WARN  codeowners +CODEOWNERS: one @owner'
serve "repos/$R/contents?ref=develop" "$(names "${ROOT[@]}" docs)"
serve "repos/$R/contents/CODEOWNERS?ref=develop" ""
serve "repos/$R/contents/docs?ref=develop" "$(names CODEOWNERS)"
serve "repos/$R/contents/docs/CODEOWNERS?ref=develop" "* @a @b"
expect "audit: docs/CODEOWNERS is accepted" 0 bash "$A" "$R"
says "audit: reports docs/CODEOWNERS" '^PASS  codeowners .*docs/CODEOWNERS'

compliant
big=$(printf 'develop\nuat\nmain\n'; seq 1 20000 | sed s/^/branch-/)
BIGJSON=$(printf '%s\n' "$big" | jq -R . | jq -s 'map({name:.})')
serve "repos/$R/branches?per_page=100" "$BIGJSON"
expect "audit: 20000 branches (>64KB) do not cause false FAILs" 0 bash "$A" "$R"
says "audit: big branch list finds develop" '^PASS  branch-develop '

compliant
serve "repos/$R/contents/.github/workflows/standard.yml?ref=develop" "$(printf '%s\n' "$WF" | sed -e 's/, ready_for_review//' -e 's/^name: standard$/name: standard # ready_for_review/')"
expect "audit: ready_for_review only in a comment fails" 1 bash "$A" "$R"
says "audit: comment does not satisfy ready_for_review" '^FAIL  standard-ready_for_review '
serve "repos/$R/contents/.github/workflows/standard.yml?ref=develop" "$(printf '%s\n' "$WF" | sed -e 's/, ready_for_review//' -e 's/^    uses:/    if: github.event.action != '"'"'ready_for_review'"'"'\n    uses:/')"
expect "audit: ready_for_review only in a job if: fails" 1 bash "$A" "$R"
says "audit: job if: does not satisfy ready_for_review" '^FAIL  standard-ready_for_review '
serve "repos/$R/contents/.github/workflows/standard.yml?ref=develop" "$(printf '%s\n' "$WF" | sed -e 's/types: \[.*\]/types:\n      - opened\n      - ready_for_review/')"
expect "audit: block-list types with ready_for_review" 0 bash "$A" "$R"
says "audit: block-list types pass" '^PASS  standard-ready_for_review '

compliant
serve "repos/$R/contents/.github/workflows/standard.yml?ref=develop" "$(printf '%s\n' "$WF" | sed -e 's/^concurrency:/# concurrency:/')"
expect "audit: commented-out concurrency fails" 1 bash "$A" "$R"
says "audit: commented concurrency fails" '^FAIL  standard-concurrency '
serve "repos/$R/contents/.github/workflows/standard.yml?ref=develop" "$(printf '%s\n' "$WF" | grep -vE '^concurrency:|^  (group|cancel-in-progress):' | sed 's/^jobs:/jobs:\n  other:\n    concurrency:\n      group: x\n      cancel-in-progress: true/')"
expect "audit: job-level concurrency is not the top-level one (fails)" 1 bash "$A" "$R"
says "audit: job-level concurrency fails" '^FAIL  standard-concurrency '
serve "repos/$R/contents/.github/workflows/standard.yml?ref=develop" "$(printf '%s\n' "$WF" | sed 's/cancel-in-progress: true/cancel-in-progress: false # true/')"
expect "audit: cancel-in-progress false with true in a comment fails" 1 bash "$A" "$R"
says "audit: cancel false fails" '^FAIL  standard-concurrency '
serve "repos/$R/contents/.github/workflows/standard.yml?ref=develop" "$(printf '%s\n' "$WF" | sed -e '/^concurrency:/,/cancel-in-progress/d' -e 's/^jobs:/concurrency: { group: g, cancel-in-progress: true }\njobs:/')"
expect "audit: inline concurrency mapping passes" 0 bash "$A" "$R"
says "audit: inline concurrency passes" '^PASS  standard-concurrency '

compliant
serve "repos/$R/contents/.github/workflows/standard.yml?ref=develop" "$(printf '%s\n' "$WF" | sed 's/^  group: .*/  group: "a #b"/')"
expect "audit: # inside quotes is not a comment" 0 bash "$A" "$R"
says "audit: concurrency still passes after a quoted #" '^PASS  standard-concurrency '

compliant
serve "repos/$R" ""
expect "audit: unreadable repo exits 2" 2 bash "$A" "$R"
expect "audit: usage error without a repo" 2 bash "$A"
# A setting the token cannot see comes back null: WARN (could not be read), never PASS or FAIL
compliant
serve "repos/$R" "$(settings null)"
expect "audit: a setting hidden from the token warns, does not fail" 0 bash "$A" "$R"
says "audit: hidden setting is a WARN" '^WARN  allow_auto_merge +hidden from this token'
says "audit: hidden setting counts one warn" '^summary: .* 0 fail, 1 warn$'

# bun lockfiles are foreign lockfiles in a pnpm repo, both spellings
for lock in bun.lock bun.lockb; do
  compliant
  serve "repos/$R/contents?ref=develop" "$(names "${ROOT[@]}" "$lock")"
  expect "audit: $lock fails" 1 bash "$A" "$R"
  says "audit: names $lock as the extra lockfile" "^FAIL  pnpm-only .*${lock//./\\.}( |\$)"
done
compliant
serve "repos/$R/contents?ref=develop" "$(names "${ROOT[@]}" bunfig.toml lock.json)"
expect "audit: look-alike names are not bun lockfiles" 0 bash "$A" "$R"
says "audit: pnpm-only passes without a foreign lockfile" '^PASS  pnpm-only '

compliant
serve "repos/$R/codeowners/errors?ref=develop" '{"errors":[{"line":2,"column":3,"kind":"Unknown owner","message":"Unknown owner on line 2: @ghost","path":".github/CODEOWNERS"}]}'
expect "audit: CODEOWNERS errors fail" 1 bash "$A" "$R"
says "audit: shows the first CODEOWNERS error" '^FAIL  codeowners-errors .*1 error\(s\), first: \.github/CODEOWNERS:2 Unknown owner on line 2: @ghost'
serve "repos/$R/codeowners/errors?ref=develop" ""
expect "audit: unreadable CODEOWNERS errors is a WARN only" 0 bash "$A" "$R"
says "audit: names the codeowners-errors warning" '^WARN  codeowners-errors '

compliant
expect "audit: no merge queue, no merge-queue line" 0 bash "$A" "$R"
if grep -q 'merge-queue' "$out"; then fail=$((fail+1)); echo "FAIL audit: merge-queue line without a queue"; else pass=$((pass+1)); echo "ok   audit: no merge-queue line without a queue"; fi
serve "repos/$R/rules/branches/develop" '[{"type":"pull_request"},{"type":"merge_queue","parameters":{"merge_method":"SQUASH"}}]'
expect "audit: merge queue without merge_group fails" 1 bash "$A" "$R"
says "audit: names the stalled queue" '^FAIL  merge-queue .*no merge_group'
serve "repos/$R/contents/.github/workflows/standard.yml?ref=develop" "$(printf '%s\n' "$WF" | sed 's/^on:/on:\n  merge_group:/')"
expect "audit: merge queue with merge_group passes" 0 bash "$A" "$R"
says "audit: merge-queue passes" '^PASS  merge-queue '
serve "repos/$R/contents/.github/workflows/standard.yml?ref=develop" "$(printf '%s\n' "$WF" | sed 's/^on:/on: # merge_group:/')"
expect "audit: merge_group only in a comment fails" 1 bash "$A" "$R"

S="$work/skill"
mkdir -p "$S/scripts" "$S/assets/.github/workflows" "$S/assets/.github/scripts"
cp "$A" "$S/scripts/audit.sh"
printf 'name: ready\n' > "$S/assets/.github/workflows/paperplane-ready.yml"
printf 'echo ready\n' > "$S/assets/.github/scripts/paperplane-ready.sh"
compliant
expect "audit: no PR automation, no pr-automation-current line" 0 bash "$S/scripts/audit.sh" "$R"
if grep -q 'pr-automation-current' "$out"; then fail=$((fail+1)); echo "FAIL audit: pr-automation-current without the workflows"; else pass=$((pass+1)); echo "ok   audit: pr-automation-current skipped when not installed"; fi
serve "repos/$R/contents/.github/workflows?ref=develop" "$(names standard.yml paperplane-ready.yml)"
serve "repos/$R/contents/.github/workflows/paperplane-ready.yml?ref=develop" "name: ready"
serve "repos/$R/contents/.github/scripts/paperplane-ready.sh?ref=develop" "echo ready"
expect "audit: current PR automation passes" 0 bash "$S/scripts/audit.sh" "$R"
says "audit: pr-automation-current passes" '^PASS  pr-automation-current '
serve "repos/$R/contents/.github/scripts/paperplane-ready.sh?ref=develop" "echo old"
expect "audit: outdated PR automation is a WARN only" 0 bash "$S/scripts/audit.sh" "$R"
says "audit: names the outdated asset" '^WARN  pr-automation-current .*\.github/scripts/paperplane-ready\.sh;'
serve "repos/$R/contents/.github/scripts/paperplane-ready.sh?ref=develop" ""
expect "audit: missing PR automation asset is a WARN only" 0 bash "$S/scripts/audit.sh" "$R"
says "audit: names the missing asset" '^WARN  pr-automation-current .*paperplane-ready\.sh'

# Production environment: in a repo with a deploy workflow, prod deploys wait for a person (required reviewers).
envs() { # envs name:<reviewer count>... ; count "-" = no required_reviewers rule
  local e n s=""
  for e in "$@"; do
    n=${e#*:}
    if [ "$n" = - ]; then s="$s${s:+,}{\"name\":\"${e%%:*}\",\"protection_rules\":[{\"type\":\"branch_policy\"}]}"
    else s="$s${s:+,}{\"name\":\"${e%%:*}\",\"protection_rules\":[{\"type\":\"required_reviewers\",\"reviewers\":$(jq -nc --argjson n "$n" '[range($n) | {type:"User",reviewer:{login:"u\(.)"}}]')}]}"; fi
  done
  echo "{\"total_count\":$#,\"environments\":[$s]}"
}
deploying() {
  compliant
  serve "repos/$R/contents/.github/workflows?ref=develop" "$(names standard.yml deploy.yml)"
}
noprod() { if grep -q 'prod-environment' "$out"; then fail=$((fail+1)); echo "FAIL $1"; else pass=$((pass+1)); echo "ok   $1"; fi; }
compliant
serve "repos/$R/environments?per_page=100" "$(envs uat:- production:-)"
expect "audit: no deploy workflow, no prod-environment line" 0 bash "$A" "$R"
noprod "audit: prod-environment skipped without a deploy workflow"
deploying
serve "repos/$R/environments?per_page=100" "$(envs uat:- production:1)"
expect "audit: production with required reviewers passes" 0 bash "$A" "$R"
says "audit: prod-environment passes" '^PASS  prod-environment +production requires a reviewer'
says "audit: deploy repo with a reviewed production is clean" '^summary: .* 0 fail, 0 warn$'
serve "repos/$R/environments?per_page=100" "$(envs prod:2)"
expect "audit: an environment named prod counts" 0 bash "$A" "$R"
says "audit: prod environment passes" '^PASS  prod-environment +prod requires a reviewer'
serve "repos/$R/environments?per_page=100" "$(envs uat:1 Production:-)"
expect "audit: production without required reviewers is a WARN only" 0 bash "$A" "$R"
says "audit: names the ungated production" '^WARN  prod-environment +nothing on GitHub gates a deploy to Production; '
serve "repos/$R/environments?per_page=100" "$(envs production:0)"
expect "audit: a required_reviewers rule with no reviewers is a WARN only" 0 bash "$A" "$R"
says "audit: empty reviewer list warns" '^WARN  prod-environment +nothing on GitHub gates a deploy to production; '
# No reviewers, but only prod-* tags can deploy and a ruleset protects them (GitHub Team has no reviewers on private repos).
policies() { # policies type:name...
  local p s=""
  for p in "$@"; do s="$s${s:+,}{\"type\":\"${p%%:*}\",\"name\":\"${p#*:}\"}"; done
  echo "{\"total_count\":$#,\"branch_policies\":[$s]}"
}
POL="repos/$R/environments/production/deployment-branch-policies"
serve "repos/$R/environments?per_page=100" "$(envs production:-)"
serve "$POL" "$(policies 'tag:prod-*')"
expect "audit: production limited to protected prod-* tags passes" 0 bash "$A" "$R"
says "audit: names the tag gate" '^PASS  prod-environment +production deploys only from tag prod-\*, '
serve "$POL" "$(policies 'tag:prod-*' 'branch:develop')"
expect "audit: a branch that can deploy too is a WARN only" 0 bash "$A" "$R"
says "audit: tags plus a branch warns" '^WARN  prod-environment +nothing on GitHub gates'
serve "$POL" "$(policies 'branch:prod-*')"
expect "audit: a branch pattern is not the tag gate" 0 bash "$A" "$R"
says "audit: branch prod-* warns" '^WARN  prod-environment +nothing on GitHub gates'
serve "$POL" "$(policies)"
expect "audit: an empty policy list is a WARN only" 0 bash "$A" "$R"
says "audit: empty policy list warns" '^WARN  prod-environment +nothing on GitHub gates'
serve "$POL" "$(policies 'tag:prod-*')"
serve "repos/$R/rulesets" "$(rulesets protect-develop-uat-main:active release-tags-owner-only:disabled)"
expect "audit: an inactive tag ruleset is a WARN only" 0 bash "$A" "$R"
says "audit: unprotected prod-* tags warn" '^WARN  prod-environment +nothing on GitHub gates'
serve "repos/$R/rulesets" "$(rulesets protect-develop-uat-main:active release-tags-owner-only:active)"
serve "$POL" ""
serve "repos/$R/environments?per_page=100" "$(envs uat:1)"
expect "audit: deploy workflow without a production environment is a WARN only" 0 bash "$A" "$R"
says "audit: names the missing production environment" '^WARN  prod-environment +no production environment'
serve "repos/$R/environments?per_page=100" ""
printf 'gh: Resource not accessible by integration (HTTP 403)\n' > "$FAKE_GH/repos_${R//\//_}_environments_per_page_100.err"
expect "audit: unreadable environments (403) is a WARN only" 0 bash "$A" "$R"
says "audit: 403 says it needs admin read" '^WARN  prod-environment +cannot read environments \(needs admin read\): .*HTTP 403'
rm -f "$FAKE_GH/repos_${R//\//_}_environments_per_page_100.err"
expect "audit: unreadable environments (404) is a WARN only" 0 bash "$A" "$R"
says "audit: 404 says it needs admin read" '^WARN  prod-environment +cannot read environments \(needs admin read\): .*HTTP 404'
deploying
serve "repos/$R/contents/.github/workflows?ref=develop" "$(names standard.yml deploy.yaml)"
serve "repos/$R/environments?per_page=100" "$(envs production:-)"
expect "audit: deploy.yaml is a deploy workflow too" 0 bash "$A" "$R"
says "audit: deploy.yaml gets the check" '^WARN  prod-environment '

expect "audit: usage error on a bad repo name" 2 bash "$A" demo-app
expect "audit: --help exits 0" 0 bash "$A" --help

echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
