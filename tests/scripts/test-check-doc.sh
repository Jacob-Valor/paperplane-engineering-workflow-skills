#!/usr/bin/env bash
# Behaviour tests for the team-templates skill's check-doc.sh. Run: bash tests/scripts/run.sh
set -u
here=$(cd "$(dirname "$0")/../.." && pwd)
S="$here/skills/paperplane-team-templates/scripts/check-doc.sh"
T="$here/skills/paperplane-team-templates/assets/templates"
out=/tmp/pp-test-out.$$; err=/tmp/pp-test-err.$$
pass=0; fail=0
# limit <seconds> <cmd...>: run with a time limit. macOS has no GNU `timeout`; perl's alarm kills the
# command (exit 142) so a hang fails the test instead of the job.
limit() {
  local s=$1; shift
  if command -v timeout >/dev/null 2>&1; then timeout "$s" "$@"
  elif command -v gtimeout >/dev/null 2>&1; then gtimeout "$s" "$@"
  else perl -e 'alarm shift; exec @ARGV or exit 127' "$s" "$@"; fi
}
expect() { # expect <name> <wanted-exit> <cmd...>   (stdout in $out, stderr in $err)
  local name=$1 want=$2; shift 2
  "$@" >"$out" 2>"$err"; local got=$?
  if [ "$got" -eq "$want" ]; then pass=$((pass+1)); echo "ok   $name"
  else fail=$((fail+1)); echo "FAIL $name: exit $got, wanted $want"; sed 's/^/     /' "$out" "$err"; fi
}
has() { # has <name> <grep -E pattern>: the last output has a matching line
  if grep -Eq -- "$2" "$out"; then pass=$((pass+1)); echo "ok   $1"
  else fail=$((fail+1)); echo "FAIL $1: no line matches '$2'"; sed 's/^/     /' "$out"; fi
}
hasnt() { # hasnt <name> <grep -E pattern>: no line of the last output matches
  if grep -Eq -- "$2" "$out"; then fail=$((fail+1)); echo "FAIL $1: a line matches '$2'"; sed 's/^/     /' "$out"
  else pass=$((pass+1)); echo "ok   $1"; fi
}

work=$(mktemp -d); trap 'rm -rf "$work" "$out" "$err"' EXIT
cd "$work" || exit 1
cd_() { bash "$S" "$@"; }

# --- the unmodified templates -----------------------------------------------------------------------------------
expect "template 1: placeholders only warn" 0 cd_ --type 1 "$T/1-scope.md"
has    "template 1: unfilled [project name]" "^WARN .*1-scope.md:1: unfilled: \[project name\]$"
has    "template 1: counts" "^0 errors, [1-9][0-9]* warnings$"
expect "template 2: states are errors" 1 cd_ --type 2 "$T/2-requirements.md"
has    "template 2: State today placeholder" "^ERROR .*2-requirements.md:14: State today '\[see below\]' must be one of"
expect "template 3: D6 state is an error" 1 cd_ --type 3 "$T/3-decisions.md"
has    "template 3: D6 state" "^ERROR .*3-decisions.md:17: State '\[Open / Decided\]' must be Open or Decided$"
hasnt  "template 3: ### D6 is allowed" "^ERROR .*:27:"
expect "template 5: requirement is an error" 1 cd_ --type 5 "$T/5-card.md"
has    "template 5: requirement" "^ERROR .*5-card.md:9: Requirement '\[R4\]'"
hasnt  "template 5: task checkboxes are not placeholders" ":3[3-7]: "
expect "template 6: placeholders only warn" 0 cd_ --type 6 "$T/6-design-note.md"
expect "template 7: placeholders only warn" 0 cd_ --type 7 "$T/7-proof.md"
hasnt  "template 7: inline code and checkboxes ignored" ":(19|20|21|22): "
expect "template 8: indented prompt is not headings" 0 cd_ --type 8 "$T/8-ai-audit.md"
hasnt  "template 8: How it works text is not a placeholder" "8-ai-audit.md:9: "
has    "template 8: result placeholders warn" "8-ai-audit.md:35: unfilled: \[name\]"
cat >"$work/audit.md" <<'EOF'
# AI audit: BP-7

## Result
**Audited commit:** 3f9c2ab    **Auditor:** Rotha    **AI tool and model:** Claude Code, Opus    **Date:** 2026-12-21

| Criterion | PASS / FAIL | Proof: file and line, test run, result |
|---|---|---|
| 1 | PASS | src/points/award.ts:41, `pnpm test award` passes, fails on develop |
| 2 | FAIL | Could not check: needs the event bus, no access |

| Other question | Answer |
|---|---|
| Work that no criterion asks for | None |
| "Ask first" work without an accepted design note | None |
| Ways it can break | The same event twice gives points once (tested) |

**CTO:**     **Date:**
EOF
expect "audit comment with only ## Result passes" 0 cd_ --type 8 "$work/audit.md"
sed 's/^## Result$/## Results/' "$work/audit.md" >"$work/audit-renamed.md"
expect "audit comment with a renamed Result heading fails" 1 cd_ --type 8 "$work/audit-renamed.md"
expect "template 9: blank answers are errors" 1 cd_ --type 9 "$T/9-release-checklist.md"
has    "template 9: row 13 blank" "^ERROR .*:38: row 13: the answer must start with Yes, No or Not needed"
for n in 1 2 3 5 6 7 8 9; do
  expect "template $n: no heading or empty-part errors" "$( [ "$n" = 2 ] || [ "$n" = 3 ] || [ "$n" = 5 ] || [ "$n" = 9 ] && echo 1 || echo 0)" \
    cd_ --type "$n" "$(ls "$T/$n"-*.md)"
  hasnt "template $n: headings match" "heading|a part has nothing|title line"
done

# --- filled documents -------------------------------------------------------------------------------------------
cat > 1-scope.md <<'EOF'
# Scope: Review points

| State | Version | Written by | Date |
|---|---|---|---|
| Draft | 1 | Noy | 2026-12-01 |

**What it is for:** what we build, for whom, and what we do not build.

## 1. Goal
Shop customers earn points for a review. They see the points at once.

## 2. In scope
- Points for a written review. See [the board](https://example.com/board).

## 3. Out of scope
- Points for photos.

## 4. How we measure success
| Measure | Today | Target | Measured when |
|---|---|---|---|
| Reviews per week | 40 | 120 | March 2027 |

## 5. Where the code is
| Part | Repository, branch or PR | In paperplanehq? | Merged into develop? |
|---|---|---|---|
| API | paperplanehq/points `feature/review` | yes | no |

## 6. What we need from others
None

## 7. Milestones
| Milestone | What works when we reach it | Target date | How sure |
|---|---|---|---|
| M1 | Points for a review | [UNKNOWN: Somchai] | a guess |

## 8. Biggest risks
| Risk | What we do about it now |
|---|---|
| Fake reviews | One review per order [PROPOSAL] |

## 9. Supporting documents
None

## 10. Agreement
| Version | Proposed by the CTO on | Name | Answer: I agree / I have a concern, because | Date |
|---|---|---|---|---|
| 1 | | Noy | | |
EOF
expect "filled scope: no errors" 0 cd_ 1-scope.md
has    "filled scope: 0 errors, 0 warnings" "^0 errors, 0 warnings$"
has    "filled scope: UNKNOWN listed with who" "^INFO 1-scope.md:34: UNKNOWN Somchai$"
has    "filled scope: PROPOSAL listed" "^INFO 1-scope.md:39: PROPOSAL \| Fake reviews"

mkdir -p a/design a/releases a/cards
v() { sed "$1" 1-scope.md > a/1-scope.md; }  # v <sed script>: a changed copy of the filled scope
v '/^## 6\./,/^None$/d';            expect "missing heading" 1 cd_ a/1-scope.md
has    "missing heading: names it" "^ERROR a/1-scope.md:29: missing heading '## 6. What we need from others'"
v 's/^## 3\. Out of scope/## 3. Not in scope/'; expect "renamed heading" 1 cd_ a/1-scope.md
has    "renamed heading: names the expected one" "^ERROR a/1-scope.md:15: heading '## 3. Not in scope' should be '## 3. Out of scope'"
v 's/^## 9\. Supporting documents/## 9. Supporting documents\
None\
\
## 9b. Notes/'; expect "extra heading" 1 cd_ a/1-scope.md
has    "extra heading: named" "^ERROR a/1-scope.md:44: extra heading '## 9b. Notes'"
sed -e '/^## 2\./,/^$/d' 1-scope.md > a/1-scope.md; printf '\n## 2. In scope\n- Points.\n' >> a/1-scope.md
expect "reordered heading" 1 cd_ a/1-scope.md
has    "reordered heading: out of order" "out of order"
v 's/^- Points for photos\.$/### Detail\nText/'; expect "### in type 1 is extra" 1 cd_ a/1-scope.md
has    "### extra: named" "extra heading '### Detail'"
# shellcheck disable=SC2016 # literal backticks: a fenced code block in the document
v 's/^- Points for photos\.$/```\n## Not a heading\n[not a placeholder]\n```/'; expect "headings and brackets in code are ignored" 0 cd_ a/1-scope.md
has    "code: no warnings" "^0 errors, 0 warnings$"
v '1s/^# /Scope: /'; expect "title line required" 1 cd_ a/1-scope.md
has    "title: error at line 1" "^ERROR a/1-scope.md:1: the document must start with a '# ' title line"
v '/^## 9\./{n;d;}';                expect "empty part" 1 cd_ a/1-scope.md
has    "empty part: write None" "^ERROR a/1-scope.md:41: '## 9. Supporting documents' is empty; if a part has nothing, write None$"
# shellcheck disable=SC2016 # sed's $ (last line), not a shell variable
v '/^## 10\./,$d'; printf '## 10. Agreement\n' >> a/1-scope.md
expect "empty last part" 1 cd_ a/1-scope.md
has    "empty last part: write None" "'## 10. Agreement' is empty"
v 's/^None$/[Link, or "None"]/';    expect "placeholder left: warn only" 0 cd_ a/1-scope.md
has    "placeholder left: unfilled" "^WARN a/1-scope.md:29: unfilled: \[Link, or \"None\"\]$"
v 's/\[UNKNOWN: Somchai\]/[UNKNOWN]/'; expect "UNKNOWN without who: warn" 0 cd_ a/1-scope.md
has    "UNKNOWN without who: say who" "^WARN a/1-scope.md:34: .*say who can answer"
has    "UNKNOWN without who: still listed" "^INFO a/1-scope.md:34: UNKNOWN UNKNOWN$"

# --- secrets ----------------------------------------------------------------------------------------------------
key="ghp_$(printf 'A%.0s' $(seq 36))"
v "s/^- Points for photos\.\$/- Use $key for the API./"; expect "secret: key prefix" 1 cd_ a/1-scope.md
has    "secret: error at the line" "^ERROR a/1-scope.md:16: .*may hold a key.*not shown"
hasnt  "secret: value never printed" "ghp_|AAAAAAAA"
v 's/^- Points for photos\.$/- api_key = s3cr3tvalue99 [UNKNOWN: Noy]/'; expect "secret: api_key = value" 1 cd_ a/1-scope.md
hasnt  "secret: api_key value never printed" "s3cr3tvalue99"
v 's/^- Points for photos\.$/    password: hunter2hunter2/'; expect "secret: inside code too" 1 cd_ a/1-scope.md
hasnt  "secret: code value never printed" "hunter2"
v 's/^- Points for photos\.$/- Settings and secrets for production are in place. The token: [UNKNOWN: Noy]/'
expect "secret: plain words are not keys" 0 cd_ a/1-scope.md
# Every key below holds the marker Zq9; on a [PROPOSAL] line the old script printed the whole line.
for k in "gho_Zq9AAAAAAAAAAAAAAAAAAAAAA" "ghs_Zq9AAAAAAAAAAAAAAAAAAAAAA" "ghu_Zq9AAAAAAAAAAAAAAAAAAAAAA" \
         "ghr_Zq9AAAAAAAAAAAAAAAAAAAAAA" "sk-ant-api03-Zq9AAAAAAAAAAAA" "sk-proj-Zq9AAAAAAAAAAAAAAAAAA" \
         "sk-Zq9AAAAAAAAAAAAAAAAAAAAAA" "rk_live""_Zq9AAAAAAAAAAAAAAAA" "glpat-Zq9AAAAAAAAAAAAAAAAAA" \
         "xoxe-Zq9-1234567890" "eyJZq9AAAAAAAA.eyJBBBBBBBBBB.CCCCCCCC" "Bearer Zq9AAAAAAAAAAAAAAAAAAAAAA" \
         "Authorization: Basic Zq9AAAA" "https://bot:Zq9pass@example.com/repo.git"; do
  v "s|^- Points for photos\.\$|- Use $k here [PROPOSAL]|"; expect "secret: ${k%%Zq9*}... is flagged" 1 cd_ a/1-scope.md
  has    "secret: ${k%%Zq9*}... error at the line" "^ERROR a/1-scope.md:16: .*may hold a key.*not shown"
  hasnt  "secret: ${k%%Zq9*}... value never printed" "Zq9"
done
v 's/^## 9\. Supporting documents/## 9. Supporting documents\
None\
\
## token=Zq9abcd#/'; expect "secret: flagged heading line" 1 cd_ a/1-scope.md
has    "secret: heading line flagged" "^ERROR a/1-scope.md:44: this line may hold a key"
hasnt  "secret: heading text of a flagged line never printed" "Zq9"

# --- 2 requirements ---------------------------------------------------------------------------------------------
cat > 2-requirements.md <<'EOF'
# Requirements: Review points

| State | Version | Written by | Date |
|---|---|---|---|
| Draft | 1 | Noy | 2026-12-01 |

## 1. What the product must do
| No. | What must be true | Asked by | Priority | Milestone | State today | How we know | Cards |
|---|---|---|---|---|---|---|---|
| R1 | A review gives 10 points | Somchai | Must | M1 | Built | PR #42 merged into develop | C1 |
| R2 | Points show at once | [PROPOSAL] | Should | M1 | Partly built | https://github.com/paperplanehq/points/pull/43 | |
| R3 | Photos give points | Noy | Later | M2 | Not checked | | |

## 2. How well it must work
| No. | Topic | What must be true |
|---|---|---|
| R4 | Speed | The screen opens in under 1 second |

## 3. Rules and numbers
None

## Check before you send it
- Every "Must" has a card.
EOF
expect "filled requirements: no errors" 0 cd_ 2-requirements.md
has    "filled requirements: 0 errors" "^0 errors, 0 warnings$"
r() { sed "$1" 2-requirements.md > a/2-requirements.md; expect "$2" 1 cd_ a/2-requirements.md; has "$2: message" "$3"; }
r 's/^| R2 /| R1 /'                          "duplicate R number" "^ERROR a/2-requirements.md:11: R1 is used twice"
r 's/^| R2 /| 2 /'                           "R number form"      "^ERROR a/2-requirements.md:11: requirement number '2' must be R"
r 's/| Not checked |/| Done |/'              "unknown state"      "^ERROR a/2-requirements.md:12: State today 'Done' must be one of"
r 's/| Partly built | https[^|]*|/| Partly built | |/' "state needs How we know" "^ERROR a/2-requirements.md:11: State today 'Partly built' needs a link"
r 's/| PR #42 merged into develop |/| merged into develop |/' "Built needs proof" "^ERROR a/2-requirements.md:10: Built needs proof: merged into develop"
r 's/| Should |/| High |/'                   "priority"           "^ERROR a/2-requirements.md:11: Priority 'High' must be Must, Should or Later"
r 's/| Somchai |/| |/'                       "asked by empty"     "^ERROR a/2-requirements.md:10: 'Asked by' is empty"
sed 's/| PR #42 merged into develop |/| commit 3f9c2ab |/' 2-requirements.md > a/2-requirements.md
expect "Built with a commit sha is proof" 0 cd_ a/2-requirements.md
r 's/| Not checked | |/| Not started | |/'   "Not started needs How we know" "^ERROR a/2-requirements.md:12: State today 'Not started' needs a link"
sed 's/| Not checked | |/| Not started | No code found |/' 2-requirements.md > a/2-requirements.md
expect "Not started as EXAMPLE.md R5 writes it passes" 0 cd_ a/2-requirements.md

# --- 3 decisions ------------------------------------------------------------------------------------------------
cat > 3-decisions.md <<'EOF'
# Decisions and changes: Review points

## 1. List
| No. | Question | Who decides | By when | Cards waiting | State | Answer and reason | Decided by, date |
|---|---|---|---|---|---|---|---|
| D1 | Who owns this project, and who gives the final yes? | CTO | 2026-12-05 | | Decided | Noy owns it; the CTO says yes | CTO, 2026-12-04 |
| D2 | What is in the first release, and on which date? | CTO | 2026-12-05 | | Open | | |
| D3 | Which other projects does it wait for, and who agreed the events or APIs? | Noy | 2026-12-05 | | Open | | |
| D4 | Does it touch money, sign-in or personal data? | CTO | 2026-12-05 | | Open | | |
| D5 | Where does it run, and which business unit pays? | CTO | 2026-12-05 | | Open | | |
| D6 | How many points for a review? | Somchai | 2026-12-10 | C1 | Open | | |
| D7 | Change: move M1 to 2027-01-15 | CTO | 2026-12-12 | | Open | | |

## 2. Background
### D6: How many points for a review?
**Asked by:** Noy    **Why it matters:** cost.

**I recommend:** A because it is simple.

### D7: Change: move M1
None
EOF
expect "filled decisions: no errors" 0 cd_ 3-decisions.md
has    "filled decisions: 0 errors" "^0 errors, 0 warnings$"
d() { sed "$1" 3-decisions.md > a/3-decisions.md; expect "$2" 1 cd_ a/3-decisions.md; has "$2: message" "$3"; }
d 's/Does it touch money, sign-in or personal data?/Does it touch money?/' "D4 reworded" "^ERROR a/3-decisions.md:9: D4's question was changed.*never deleted"
d '/^| D2 /d'                                      "D2 deleted"    "^ERROR a/3-decisions.md:6: D2 is missing.*never deleted"
d 's/^| D7 /| D6 /'                                "D number twice" "^ERROR a/3-decisions.md:12: D6 is used twice"
d 's/^| D6 /| D8 /'                                "D numbers must go up" "^ERROR a/3-decisions.md:12: D7 comes after D8"
d 's/| Open | | |$/| Closed | | |/'                 "state Open or Decided" "State 'Closed' must be Open or Decided"
d 's/| Decided | Noy owns it; the CTO says yes |/| Decided | |/' "Decided needs answer" "^ERROR a/3-decisions.md:6: Decided needs 'Answer and reason'$"
d 's/| CTO, 2026-12-04 |/| |/'                      "Decided needs who and date" "^ERROR a/3-decisions.md:6: Decided needs 'Decided by, date'$"
d 's/^### D7: Change: move M1/### Notes/'           "### other than D<n> in Background" "extra heading '### Notes'; only '### D<n>: <question>'"
d 's/^## 2\. Background/### D8: Early\
None\
\
## 2. Background/'                                  "### D<n> outside Background" "^ERROR a/3-decisions.md:14: extra heading '### D8: Early'"

# --- 5 card -----------------------------------------------------------------------------------------------------
cat > card.md <<'EOF'
# Give points for a review

| Project | Milestone | Requirement | Owner | Target date | Size | Priority | Who can do it |
|---|---|---|---|---|---|---|---|
| Review points | M1 | R1 | Noy | 2026-12-15 | 2 days | P1 | Either |

## Goal
As a shop customer, I want points for a review, so that I write more reviews.

## Acceptance criteria
| No. | Given | When | Then | How we check | Evidence |
|---|---|---|---|---|---|
| 1 | A customer with an order | they post a review | they get 10 points | automated test | test run link |
| 2 | The same review | it is sent twice | points are given once, in under 2 seconds and fast | automated test | test run link |

## Depends on
None

## Not included
Points for photos.

## Ask first?
No

## Ready to start
- [x] It has a requirement number
- [ ] Every criterion is pass or fail
EOF
expect "filled card: no errors" 0 cd_ --type 5 card.md
has    "filled card: 0 errors, 0 warnings (vague word with a number is fine)" "^0 errors, 0 warnings$"
sed 's/| M1 | R1 |/| M1 | |/' card.md > a/card.md
expect "card without requirement" 1 cd_ --type 5 a/card.md
has    "card without requirement: message" "^ERROR a/card.md:5: .*every card names its requirement"
sed 's/| 2 days |/| 5 days |/' card.md > a/card.md
expect "card too big: warn only" 0 cd_ --type 5 a/card.md
has    "card too big: fits in two days" "^WARN a/card.md:5: Size '5 days': a card fits in two days"
sed 's/| they get 10 points |/| it works well |/' card.md > a/card.md
expect "vague Then: warn only" 0 cd_ --type 5 a/card.md
has    "vague Then: works well" "^WARN a/card.md:13: 'Then' says 'works well' without a number"

# --- 9 release checklist ----------------------------------------------------------------------------------------
{
  printf '# Release checklist: Review points, 2026-12-20\n\nOne "No" is enough to wait.\n'
  n=1
  for s in "1. It works:3" "2. It is safe:3" "3. We can go back:3" "4. People are ready:4"; do
    printf '\n## %s\n| No. | Check | Yes / No / Not needed, and why | Proof |\n|---|---|---|---|\n' "${s%:*}"
    k=0
    while [ "$k" -lt "${s##*:}" ]; do
      if [ "$n" -eq 7 ]; then printf '| 7 | The database change was tried on a copy | Not needed: no database change | none |\n'
      else printf '| %d | Check %d | Yes | https://example.com/%d |\n' "$n" "$n" "$n"; fi
      n=$((n+1)); k=$((k+1))
    done
  done
  printf '\n## 5. Decision\n**Known problems we accept:** None\n'
} > rel.md
mkdir -p a/releases && cp rel.md a/releases/2026-12-20.md
expect "filled release checklist (detected from releases/)" 0 cd_ a/releases/2026-12-20.md
has    "filled release: 0 errors" "^0 errors, 0 warnings$"
k() { sed "$1" rel.md > a/releases/x.md; expect "$2" "$3" cd_ a/releases/x.md; has "$2: message" "$4"; }
k 's/^| 5 | Check 5 | Yes |/| 5 | Check 5 | |/'         "blank answer"           1 "^ERROR a/releases/x.md:[0-9]+: row 5: the answer must start with Yes, No or Not needed"
k 's/^| 5 | Check 5 | Yes |/| 5 | Check 5 | Maybe |/'    "other answer"           1 "row 5: .*got 'Maybe'"
k 's/Not needed: no database change/Not needed/'         "Not needed without reason" 1 "row 7: 'Not needed' needs a reason"
k 's/^| 5 | Check 5 | Yes |/| 5 | Check 5 | No, test users left |/' "No is info" 0 "^INFO a/releases/x.md:[0-9]+: row 5 is No. One No is enough to wait$"
k '/^| 12 /d'                                             "row missing"            1 "release checklist row 12 is missing"
k 's/^| 5 | Check 5 | Yes |/| 5 | Check 5 | [UNKNOWN: Pay] |/' "unknown answer: warn, not error" 0 "^WARN a/releases/x.md:[0-9]+: row 5 is not answered yet"
k 's/^| 5 | Check 5 | Yes |/| 5 | Check 5 | Probably |/'  "made-up answer"         1 "^ERROR a/releases/x.md:[0-9]+: row 5: the answer must start with Yes, No or Not needed"
k 's/^| 5 | Check 5 | Yes | https:\/\/example.com\/5 |/| 5 | Check 5 | Maybe Zq9 | password=Zq9hunter22 |/' \
  "flagged row: no cell echoed" 1 "^ERROR a/releases/x.md:[0-9]+: row 5: .*got '\(not shown"
hasnt  "flagged row: the answer cell is not printed" "Zq9"

# --- slow input finishes ----------------------------------------------------------------------------------------
printf '# a%5000sb\n' '' > spaces.md
expect "5000 spaces in a heading: finishes" 1 limit 20 bash "$S" --type 1 spaces.md
has    "5000 spaces in a heading: checked" "^[0-9]+ errors, [0-9]+ warnings$"
yes '## x' | head -n 60000 > many.md
expect "60,000 headings: finishes" 1 limit 20 bash "$S" --type 1 many.md
has    "60,000 headings: checked" "^[0-9]+ errors, [0-9]+ warnings$"

# --- type detection and usage -----------------------------------------------------------------------------------
cp 1-scope.md a/cards/1-scope.md
expect "detect: 1-scope.md in any folder" 0 cd_ a/cards/1-scope.md
cp card.md a/design/review-points.md
expect "detect: design/ is a design note (a card is not)" 1 cd_ a/design/review-points.md
has    "detect: design note headings expected" "heading '## Goal' should be '## 1. What we need to solve'"
cp card.md a/5-give-points.md
expect "detect: <N>- prefix" 0 cd_ a/5-give-points.md
cp card.md a/7-proof.md
expect "detect: 7- is checked as a proof" 1 cd_ a/7-proof.md
expect "--type wins over the name" 0 cd_ --type 5 a/7-proof.md
expect "unknown name needs --type" 2 cd_ card.md
has    "unknown name: asks for --type" "give --type"
touch a/4-plan.md
expect "4- name is the plan: usage" 2 cd_ a/4-plan.md
expect "--type 4: usage" 2 cd_ --type 4 card.md
has    "--type 4: hint" "4-plan.xlsx"
expect "--type 0: usage" 2 cd_ --type 0 card.md
expect "--type without a value" 2 cd_ --type
expect "no document" 2 cd_
expect "two documents" 2 cd_ card.md rel.md
expect "missing file" 2 cd_ --type 5 nope.md
expect "unknown flag" 2 cd_ --strict card.md
expect "help" 0 cd_ --help
has    "help: exit codes" "^# Exit codes: 0 no errors"

echo; echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
