#!/usr/bin/env bash
# Read-only audit of one paperplanehq repo against the Paper Plane standard.
# Usage: bash scripts/audit.sh <owner/repo> [--app|--not-app]
#   --app       treat as an app repo (standard.yml must pass `mobile: true`)
#   --not-app   treat as a non-app repo, even if app.json or eas.json exists
#   default     app repo when app.json or eas.json is at the root of develop
# Prints one line per check: PASS|FAIL|WARN  <check>  <detail>, then a summary.
# Uses `gh api` GET requests only; it never changes anything on GitHub.
# Exit codes: 0 no FAIL (fix every WARN but the CTO's choices; see SKILL.md "Done when") · 1 at least one FAIL ·
#             2 usage error, gh missing, or the repo cannot be read
set -uo pipefail

usage() { sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; }

repo="" app=auto
while [ $# -gt 0 ]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    --app) app=yes ;;
    --not-app) app=no ;;
    -*) echo "unknown option: $1" >&2; usage >&2; exit 2 ;;
    *) [ -z "$repo" ] || { echo "only one repo, got '$repo' and '$1'" >&2; exit 2; }; repo=$1 ;;
  esac
  shift
done
[[ "$repo" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]] || { echo "need <owner/repo>, e.g. paperplanehq/tripbuddy-app" >&2; usage >&2; exit 2; }
command -v gh >/dev/null 2>&1 || { echo "gh is not installed; install it and run 'gh auth login'" >&2; exit 2; }

npass=0 nfail=0 nwarn=0
report() { # report PASS|FAIL|WARN <check> <detail>
  printf '%s  %-36s  %s\n' "$1" "$2" "$3"
  case "$1" in PASS) npass=$((npass+1)) ;; FAIL) nfail=$((nfail+1)) ;; WARN) nwarn=$((nwarn+1)) ;; esac
}
err=$(mktemp); trap 'rm -f "$err"' EXIT
api() { gh api "$@" 2>"$err"; }
lasterr() { grep -m1 . "$err" | cut -c1-160; }
raw() { api -H 'Accept: application/vnd.github.raw' "repos/$repo/contents/$1?ref=$ref"; }
# has <newline list> <line>: exact whole-line match. A case pattern, not a pipe: grep -q exiting early
# SIGPIPEs printf, and pipefail turns that into a false "no" for lists over ~64KB.
has() { case $'\n'"$1"$'\n' in *$'\n'"$2"$'\n'*) return 0 ;; *) return 1 ;; esac; }
nocomments() { sed -e 's/^[[:space:]]*#.*//' -e 's/[[:space:]]#.*//'; }

# Repo settings and default branch. An unreadable repo stops the audit.
settings=$(api "repos/$repo" --jq '[.default_branch, .allow_squash_merge, .allow_merge_commit, .allow_rebase_merge, .delete_branch_on_merge, .allow_auto_merge] | map(tostring) | join(" ")') \
  || { echo "cannot read $repo: $(lasterr)" >&2; echo "check the name and that 'gh auth status' has read access to it" >&2; exit 2; }
read -r default squash merge rebase delete_on_merge auto_merge <<<"$settings"

echo "audit: $repo"
if [ "$default" = develop ]; then report PASS default-branch "develop"
else report FAIL default-branch "is '$default', want develop"; fi

if branches=$(api --paginate "repos/$repo/branches?per_page=100" --jq '.[].name'); then
  for b in develop uat main; do
    if has "$branches" "$b"; then report PASS "branch-$b" "exists"
    else report FAIL "branch-$b" "missing"; fi
  done
else
  report FAIL branches "cannot list branches: $(lasterr)"
fi

setting() { # setting <name> <value> <want>
  if [ "$2" = "$3" ]; then report PASS "$1" "$2"
  elif [ "$2" = null ]; then report WARN "$1" "hidden from this token (needs push access); want $3"
  else report FAIL "$1" "is $2, want $3"; fi
}
# Rebase off and auto-merge allowed are team convention, not in the guide: the CTO chooses, so a difference only warns.
cto_choice() { # cto_choice <name> <value> <convention>
  if [ "$2" = "$3" ] || [ "$2" = null ]; then setting "$1" "$2" "$3"
  else report WARN "$1" "is $2; the team convention is $3 (not in the guide): the CTO's choice, name it in the hand-over"; fi
}
setting allow_squash_merge "$squash" true
setting allow_merge_commit "$merge" true
cto_choice allow_rebase_merge "$rebase" false
setting delete_branch_on_merge "$delete_on_merge" true
cto_choice allow_auto_merge "$auto_merge" true

if rulesets=$(api "repos/$repo/rulesets" --jq '.[] | "\(.name) \(.enforcement // "unknown")"'); then
  if has "$rulesets" "protect-develop-uat-main active"; then report PASS ruleset "protect-develop-uat-main (active)"
  elif en=$(printf '%s\n' "$rulesets" | sed -n 's/^protect-develop-uat-main //p' | head -1) && [ -n "$en" ]; then
    report FAIL ruleset "protect-develop-uat-main exists but enforcement is '$en', want active"
  else report FAIL ruleset "protect-develop-uat-main not found (have: $(printf '%s\n' "${rulesets:-none}" | sed 's/ [a-z]*$//' | paste -sd, -))"; fi
else
  report WARN ruleset "cannot list rulesets: $(lasterr)"
fi

# Files. Checked on develop; on the default branch only when develop is missing.
ref=develop
if [ -n "${branches:-}" ] && ! has "$branches" develop; then ref=$default; fi
on="on $ref"
root=$(api "repos/$repo/contents?ref=$ref" --jq '.[].name') || { report FAIL files "cannot list the root $on: $(lasterr)"; root=""; }
dotgithub=$(api "repos/$repo/contents/.github?ref=$ref" --jq '.[].name') || dotgithub=""

if [ "$app" = auto ]; then
  if has "$root" app.json || has "$root" eas.json; then app=yes; why="auto: app.json or eas.json at root"
  else app=no; why="auto: no app.json or eas.json at root"; fi
else why="set by --$( [ "$app" = yes ] && echo app || echo not-app )"; fi
echo "app repo: $app ($why); files checked $on"

for f in AGENTS.md CLAUDE.md .env.example; do
  if has "$root" "$f"; then report PASS "file:$f" "present $on"
  else report FAIL "file:$f" "missing $on"; fi
done
if printf '%s\n' "$dotgithub" | grep -qix 'pull_request_template.md'; then
  report PASS file:.github/pull_request_template.md "present $on"
else report FAIL file:.github/pull_request_template.md "missing $on"; fi

if has "$root" package.json; then
  if has "$root" pnpm-lock.yaml; then report PASS file:pnpm-lock.yaml "present $on"
  else report FAIL file:pnpm-lock.yaml "package.json without pnpm-lock.yaml $on; run pnpm install"; fi
fi
other=$(printf '%s\n' "$root" | grep -xE 'package-lock\.json|yarn\.lock|bun\.lockb?' | paste -sd' ' -)
if [ -z "$other" ]; then report PASS pnpm-only "no npm/yarn/bun lockfile $on"
else report FAIL pnpm-only "remove $other $on (pnpm only)"; fi

# CODEOWNERS (GitHub reads .github/, the root or docs/): every rule names an @owner. The template's @pay-tbd is
# the CTO's real login. One owner is a WARN: until a unit has a second approver, the CTO is the only one.
cpath=""
if has "$dotgithub" CODEOWNERS; then cpath=.github/CODEOWNERS
elif has "$root" CODEOWNERS; then cpath=CODEOWNERS
elif has "$root" docs && docs=$(api "repos/$repo/contents/docs?ref=$ref" --jq '.[].name') && has "$docs" CODEOWNERS; then cpath=docs/CODEOWNERS; fi
if [ -z "$cpath" ]; then
  report FAIL codeowners "missing .github/CODEOWNERS (or CODEOWNERS, docs/CODEOWNERS) $on"
elif ! owners=$(raw "$cpath"); then
  report FAIL codeowners "cannot read $cpath: $(lasterr)"
else
  rules=0 none="" single=""
  while read -r pattern rest; do
    [ -n "$pattern" ] || continue
    rules=$((rules+1))
    ow=$(printf '%s\n' "$rest" | tr -s ' \t' '\n' | grep '^@')
    if [ -z "$ow" ]; then none="$none $pattern"
    elif [ "$(printf '%s\n' "$ow" | wc -l)" -eq 1 ]; then single="$single $pattern"; fi
  done < <(printf '%s\n' "$owners" | tr -d '\r' | nocomments)
  if [ "$rules" -eq 0 ]; then report FAIL codeowners "no rules in $cpath"
  elif [ -n "$none" ]; then
    report FAIL codeowners "$cpath: no @owner for:$none; name the approver (the CTO until the unit has a second)"
  elif [ -n "$single" ]; then report WARN codeowners "$cpath: one @owner for:$single; the guide allows the CTO as the only approver until the unit has a second; add a second code owner when the CTO names one"
  else report PASS codeowners "$cpath: $rules rule(s), each with two or more @owners"; fi
fi
if cerr=$(api "repos/$repo/codeowners/errors?ref=$ref" --jq '(.errors | length), (.errors[0] // {} | "\(.path // "?"):\(.line // "?") \(.message // .kind // "")" | gsub("\\s+"; " "))'); then
  ncerr=$(printf '%s\n' "$cerr" | sed -n 1p)
  if [ "$ncerr" = 0 ]; then report PASS codeowners-errors "GitHub resolves every owner $on"
  else report FAIL codeowners-errors "$ncerr error(s), first: $(printf '%s\n' "$cerr" | sed -n 2p | cut -c1-160); code-owner review is required, so an unresolved owner blocks or skips review requests"; fi
else report WARN codeowners-errors "cannot read codeowners/errors: $(lasterr)"; fi

# Standard CI workflow, pinned to a version tag of the guide (templates/standard.yml pins @v1; conformance C01).
# tests/drift/check.sh reads pin_re from this line and checks the template's pin against it.
pin_re='v[0-9]+(\.[0-9]+)*'
want=paperplanehq/paperplane-engineering/.github/workflows/standard-checks.yml
pinfix="copy the @v1 pin from the guide's templates/standard.yml"
if ! wf=$(raw .github/workflows/standard.yml); then
  if grep -q 'HTTP 404' "$err"; then report FAIL standard-workflow "missing .github/workflows/standard.yml $on"
  else report FAIL standard-workflow "cannot read .github/workflows/standard.yml $on: $(lasterr)"; fi
else
  # Two awk passes, no extra tools: strip YAML comments (a # outside quotes, at line start or after a space), then
  # rfr=1 when ready_for_review is in the on: > pull_request: > types: value, conc=1 when the top-level
  # concurrency: (not a job's) has cancel-in-progress: true. Prints "rfr=<0|1> conc=<0|1>".
  wf=$(printf '%s\n' "$wf" | tr -d '\r' | awk '{ q = ""; o = ""
    for (i = 1; i <= length($0); i++) { c = substr($0, i, 1)
      if (q != "") { if (c == q) q = "" }
      else if (c == "\"" || c == "\047") q = c
      else if (c == "#" && (i == 1 || substr($0, i - 1, 1) ~ /[ \t]/)) break
      o = o c }
    print o }')
  flags=$(printf '%s\n' "$wf" | awk '
    function indent(l) { match(l, /^ */); return RLENGTH }
    { line = $0 }
    line ~ /^[[:space:]]*$/ { next }
    { ind = indent(line); t = line; sub(/^ +/, "", t) }
    ind == 0 { top = t; sub(/:.*/, "", top); gsub(/["\047]/, "", top); pr = 0; ty = 0
      if (top == "concurrency" && t ~ /cancel-in-progress:[ ]*true([ ,}]|$)/) conc = 1 }
    top == "on" && ind > 0 {
      if (pr && ind <= prind) pr = 0
      if (ty && ind <= tyind && t !~ /^-/) ty = 0
      if (t ~ /^pull_request:/) { pr = 1; prind = ind; ty = 0; if (t ~ /ready_for_review/) rfr = 1; next }
      if (pr && t ~ /^types:/) { ty = 1; tyind = ind; if (t ~ /ready_for_review/) rfr = 1; next }
      if (ty && t ~ /ready_for_review/) rfr = 1
    }
    top == "concurrency" && ind > 0 && t ~ /^cancel-in-progress:[ ]*["\047]?true["\047]?[ ]*$/ { conc = 1 }
    END { printf "rfr=%d conc=%d\n", rfr, conc }')
  uses=$(printf '%s\n' "$wf" | grep -oE 'uses:[[:space:]]*["'\'']?[^"'\''[:space:]]*standard-checks\.yml[^"'\''[:space:]]*' | sed -E 's/uses:[[:space:]]*["'\'']?//' | head -1)
  if [ "${uses%@*}" = "$want" ] && [[ "${uses##*@}" =~ ^($pin_re)$ ]]; then report PASS standard-workflow "calls standard-checks.yml@${uses##*@}"
  elif [ -n "$uses" ]; then report FAIL standard-workflow "calls $uses, want $want@v<N>; $pinfix"
  else report FAIL standard-workflow "does not call $want@v<N>; $pinfix"; fi
  if [ "${flags#rfr=1}" != "$flags" ]; then report PASS standard-ready_for_review "pull_request types include ready_for_review"
  else report FAIL standard-ready_for_review "pull_request types lack ready_for_review, so a draft PR marked ready skips CI; replace the file with templates/standard.yml"; fi
  if [ "${flags% conc=1}" != "$flags" ]; then report PASS standard-concurrency "cancels the previous run of the same PR"
  else report FAIL standard-concurrency "no top-level 'concurrency' with cancel-in-progress: true, so every push bills a full run; replace the file with templates/standard.yml"; fi
  if [ "$app" = yes ]; then
    if printf '%s\n' "$wf" | grep -qE '^[[:space:]]*mobile:[[:space:]]*true([[:space:]]|$)'; then report PASS standard-mobile "mobile: true"
    else report FAIL standard-mobile "app repo, but standard.yml does not pass 'with: mobile: true'"; fi
  fi
fi

# A merge queue waits for `standard / checks` on a merge_group event; without that trigger it never runs.
if rtypes=$(api "repos/$repo/rules/branches/develop" --jq '.[].type'); then
  if has "$rtypes" merge_queue; then
    if [ -z "${flags:-}" ]; then report FAIL merge-queue "develop has a merge queue, but standard.yml cannot be read"
    elif printf '%s\n' "$wf" | grep -qE '(^|[^A-Za-z_])merge_group([^A-Za-z_]|$)'; then report PASS merge-queue "develop queue, and standard.yml runs on merge_group"
    else report FAIL merge-queue "develop has a merge queue, but standard.yml has no merge_group trigger; the queue waits forever for standard / checks"; fi
  fi
else report WARN merge-queue "cannot read rules for develop: $(lasterr)"; fi

# Committed Claude Code guard (install-claude-hook.sh --commit) and AGENTS.md pointing at the skills.
fix="run: bash <skills>/paperplane-shipping-changes/hooks/install-claude-hook.sh --commit"
local_guard="$(cd "$(dirname "$0")" && pwd)/../../paperplane-shipping-changes/hooks/claude-guard.sh"
if ! cs=$(raw .claude/settings.json); then
  report FAIL claude-guard "no .claude/settings.json $on; $fix"
elif ! printf '%s\n' "$cs" | grep -q '\.claude/hooks/paperplane-guard\.sh'; then
  report FAIL claude-guard ".claude/settings.json $on has no paperplane guard hook; $fix"
elif ! vg=$(raw .claude/hooks/paperplane-guard.sh); then
  report FAIL claude-guard "no .claude/hooks/paperplane-guard.sh $on; $fix"
else
  report PASS claude-guard "committed in .claude/settings.json and .claude/hooks/paperplane-guard.sh"
  if [ ! -f "$local_guard" ]; then report WARN claude-guard-current "cannot compare: no $local_guard"
  elif [ "$vg" = "$(cat "$local_guard")" ]; then report PASS claude-guard-current "same as the installed skills"
  else report WARN claude-guard-current "differs from the installed skills' guard; either may be the newer one: run pnpm dlx skills update -g and this audit again, and only if it still differs $fix"; fi
fi

assets="$(cd "$(dirname "$0")" && pwd)/../assets/.github"
wfs=$(api "repos/$repo/contents/.github/workflows?ref=$ref" --jq '.[].name') || wfs=""
if [ ! -d "$assets" ] && { has "$wfs" paperplane-ready.yml || has "$wfs" paperplane-merge-back.yml; }; then
  report WARN pr-automation-current "cannot compare: no $assets"
elif has "$wfs" paperplane-ready.yml || has "$wfs" paperplane-merge-back.yml; then
  stale=""
  while IFS= read -r f; do
    rel=${f#"$assets"/}
    if ! got=$(raw ".github/$rel") || [ "$got" != "$(cat "$f")" ]; then stale="$stale .github/$rel"; fi
  done < <(find "$assets" -type f | sort)
  if [ -n "$stale" ]; then report WARN pr-automation-current "missing or differs from the skill's assets:$stale; rerun cp -R <repo-setup>/assets/.github/. .github/"
  else report PASS pr-automation-current "same as the skill's assets"; fi
fi
# A repo with a deploy workflow: something on GitHub must gate the production environment (unit-deploy.yml deploys
# prod into `production`). Either required reviewers (private repos: GitHub Enterprise only), or the environment
# takes only prod-* tags and an active release-tags-* ruleset restricts who creates them. The CTO's setting, so only
# a WARN. The name put into the API path is one of the two words the jq filter lets through (in any case).
if has "$wfs" deploy.yml || has "$wfs" deploy.yaml; then
  if prod=$(api "repos/$repo/environments?per_page=100" --jq '[.environments[]? | select(.name | ascii_downcase | . == "production" or . == "prod")]
      | sort_by(.name | ascii_downcase != "production") | first // empty
      | "\([.protection_rules[]? | select(.type == "required_reviewers") | .reviewers // [] | length] | add // 0) \(.name)"'); then
    if [ -z "$prod" ]; then report WARN prod-environment "no production environment, but a deploy workflow is in .github/workflows; create the production environment and allow only prod-* tags to deploy to it (the CTO)"
    elif [ "${prod%% *}" -gt 0 ]; then report PASS prod-environment "${prod#* } requires a reviewer (${prod%% *})"
    elif from=$(api "repos/$repo/environments/${prod#* }/deployment-branch-policies" --jq '[.branch_policies[] | "\(.type):\(.name)"] | sort | join(" ")') \
      && [ -n "$from" ] && ! printf '%s\n' "$from" | tr ' ' '\n' | grep -qv '^tag:prod-' \
      && printf '%s\n' "${rulesets:-}" | grep -E '^release-tags-[^ ]+ active$' >/dev/null; then
      report PASS prod-environment "${prod#* } deploys only from ${from//tag:/tag }, which a release-tags ruleset protects (a re-run of an old deploy still needs no approval)"
    else report WARN prod-environment "nothing on GitHub gates a deploy to ${prod#* }; allow only prod-* tags there and protect them with a release-tags ruleset, or add required reviewers (private repos: GitHub Enterprise only)"; fi
  else report WARN prod-environment "cannot read environments (needs admin read): $(lasterr)"; fi
fi
if raw .omp/hooks/pre/paperplane-guard.ts >/dev/null; then report PASS omp-guard "committed in .omp/hooks/pre/paperplane-guard.ts"
else report WARN omp-guard "no .omp/hooks/pre/paperplane-guard.ts $on (omp ignores Claude Code hooks); $fix"; fi
if has "$root" AGENTS.md && agents=$(raw AGENTS.md); then
  if printf '%s\n' "$agents" | grep -qE 'paperplane-(\*|shipping-changes|reviewing-prs|releasing|repo-setup|secret-incidents)'; then
    report PASS agents-skills "AGENTS.md names the paperplane-* skills"
  else report WARN agents-skills "AGENTS.md does not mention the paperplane-* skills; add the \"## AI agents\" section"; fi
fi

echo "summary: $repo app=$app  $npass pass, $nfail fail, $nwarn warn"
[ "$nfail" -eq 0 ]
