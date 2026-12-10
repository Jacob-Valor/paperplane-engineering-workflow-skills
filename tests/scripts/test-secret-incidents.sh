#!/usr/bin/env bash
# Behaviour tests for the secret-incidents skill's step 3 (find, masked view, replace, check). The commands are
# taken from the step 3 fence in SKILL.md, so the test tracks the doc, and run on FAKE secrets built at run time
# (no secret-looking literal sits in this file, so the repo's own scan stays clean). Run: bash tests/scripts/run.sh
set -u
here=$(cd "$(dirname "$0")/../.." && pwd)
SK="$here/skills/paperplane-secret-incidents/SKILL.md"
pass=0; fail=0
ok() { pass=$((pass+1)); echo "ok   $1"; }
no() { fail=$((fail+1)); echo "FAIL $1${2:+: $2}"; }
check() { # check <name> <got> <wanted>
  if [ "$2" = "$3" ]; then ok "$1"; else no "$1" "got '$2', wanted '$3'"; fi
}
for t in gitleaks jq; do command -v "$t" >/dev/null 2>&1 || { echo "$t is required by this test"; exit 1; }; done

work=$(mktemp -d "${TMPDIR:-/tmp}/pp-secret.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT

# The ```bash fence of step 3 is the one holding "# replace:"; its indent (inside the numbered list) is removed,
# as a Markdown renderer does when the person copies it.
fence=$(awk '
  /^ *```bash/ { f = 1; b = ""; ind = index($0, "`") - 1; next }
  /^ *```/ { if (f && b ~ /# replace:/) printf "%s", b; f = 0; next }
  f { b = b substr($0, ind + 1) "\n" }' "$SK")
# part <name>: the lines after "# <name>:" up to the next comment line
part() { printf '%s\n' "$fence" | awk -v k="# $1:" 'index($0, "# ") == 1 { f = (index($0, k) == 1); next } f'; }
# render <name>: the part with its placeholders filled in (numbers as typed, the file as "$T"); <code> is pasted as-is, as the person would paste it
render() {
  part "$1" | awk '
    $0 == "<code>" { print ENVIRON["CODE"]; next }
    { gsub(/<file>/, "\"$T\""); gsub(/<start>/, ENVIRON["S"]); gsub(/<end>/, ENVIRON["E"]); gsub(/<last>/, ENVIRON["L"]); print }'
}
for p in find view replace check; do
  if [ -n "$(part "$p")" ]; then ok "SKILL.md step 3 has a '# $p:' command"; else no "SKILL.md step 3 has a '# $p:' command" "not found in a \`\`\`bash fence"; fi
done
run() { (cd "$work" && bash -c "$(render "$1")"); }

# fixture: a FAKE PEM key on lines 2-8 and a FAKE Stripe-shaped key on line 9, in a path with a space and an &
mkdir -p "$work/a b"
export T="$work/a b/k&1.ts"
pk="PRIVATE KEY"; sl="sk_""live_"
fixture() {
  { echo 'const a = 1;'
    echo "const key = \`-----BEGIN RSA $pk-----"
    for i in 1 2 3 4 5; do echo "FAKEPEMBODYFAKEPEMBODYFAKEPEMBODYFAKEPEMBODYFAKEPEMBODYFAKEPEM$i"; done
    echo "-----END RSA $pk-----\`;"
    echo "const stripe = \"${sl}FAKE0000000000000000000000\";"
    echo 'const b = 2;'; } > "$T"
  chmod 755 "$T"
}
leftovers() { # every entry in the fixture dir except the fixture itself, dotfiles included
  local f out=""
  for f in "$work/a b"/* "$work/a b"/.[!.]* "$work/a b"/..?*; do
    [ -e "$f" ] || continue; f=${f##*/}; [ "$f" = 'k&1.ts' ] || out="$out$f "
  done
  printf '%s' "$out"
}

fixture
check "find: both findings with their line ranges" "$(run find | tr '\n' ',')" "2 8 private-key,9 9 stripe-access-token,"
out=$(run view)
if printf '%s\n' "$out" | grep -q FAKE; then no "view: no FAKE value shown" "$(printf '%s\n' "$out" | grep -c FAKE) lines show it"; else ok "view: no FAKE value shown"; fi
check "view: every line of the PEM block and the key is masked" "$(printf '%s\n' "$out" | grep -c ': <redacted>$')" 8
check "view: the other lines are shown" "$(printf '%s\n' "$out" | sed -n '1p;10p' | tr '\n' ',')" "1: const a = 1;,10: const b = 2;,"
printf 'const a = 1;\n' > "$T"
out=$(run view); rc=$?
if [ "$rc" -ne 0 ] && ! printf '%s\n' "$out" | grep -q 'const a'; then ok "view: no finding stops without printing the file"; else no "view: no finding stops without printing the file" "rc $rc, output: $out"; fi
check "find/view leave no file behind" "$(leftovers)" ""

# Replacement code a person may need, with every character sed, awk -v or the shell would treat specially.
c1='const stripeKey = process.env.STRIPE_SECRET_KEY && fallback() || null;'
c2='const u = a / b | 0; // s/.*/x/ and s|a|b|'
# shellcheck disable=SC2089,SC2090 # the quotes and $ are the test input, meant literally
c3=$'const h = "$HOME" + \'$(id)\' + `${x}` + "it\'s";'
c4='const re = /\n\t&\1\\/; const amp = a & b;'
c5=$'const key = readFileSync(\n  process.env.KEY_PATH ?? \')\',\n); // unbalanced ) and \' on their own lines'
n=0
for CODE in "$c1" "$c2" "$c3" "$c4" "$c5"; do
  n=$((n+1))
  # shellcheck disable=SC2090 # CODE is test input; its quotes are meant literally
  export CODE
  lines=$(printf '%s\n' "$CODE" | wc -l | tr -d ' ')
  fixture
  # bottom-up: the key on line 9 first, so the PEM range above keeps its numbers
  S=9 E=9 L=$((9 + lines - 1)); export S E L
  run replace >/dev/null 2>&1
  check "code $n: after replacing the key, find reports only the PEM block" "$(run find | tr '\n' ',')" "2 8 private-key,"
  S=2 E=8 L=$((2 + lines - 1)); export S E L
  run replace >/dev/null 2>&1
  got=$(run check)
  check "code $n: check says clean and prints exactly the replaced lines" "$got" "clean
$CODE"
  if grep -q FAKE "$T"; then no "code $n: no FAKE value left in the file"; else ok "code $n: no FAKE value left in the file"; fi
  check "code $n: the code is in place, verbatim, twice" "$(awk -v s=2 -v e=$((2 + lines - 1)) 'NR>=s&&NR<=e' "$T")|$(awk -v s=$((3 + lines - 1)) -v e=$((3 + 2*lines - 2)) 'NR>=s&&NR<=e' "$T")" "$CODE|$CODE"
  check "code $n: the lines around it are unchanged" "$(sed -n '1p;$p' "$T" | tr '\n' ',')" "const a = 1;,const b = 2;,"
  check "code $n: line count" "$(wc -l < "$T" | tr -d ' ')" $((2 + 2*lines))
  check "code $n: no .bak, .tmp or .code left" "$(leftovers)" ""
  if [ -x "$T" ]; then ok "code $n: file mode kept"; else no "code $n: file mode kept"; fi
done
check "five hostile codes ran" "$n" 5

# the prose around the commands
body=$(cat "$SK")
has() { if printf '%s\n' "$body" | grep -qiE -- "$2"; then ok "$1"; else no "$1" "SKILL.md lacks /$2/"; fi; }
lacks() { if printf '%s\n' "$body" | grep -qE -- "$2"; then no "$1" "SKILL.md has /$2/"; else ok "$1"; fi; }
lacks "no sed -i replacement (& and / traps)" 'sed -i'
has   "gitleaks missing: stop and ask the person" 'gitleaks.{0,40}(not installed|unavailable|missing).{0,80}stop and ask'
has   "whole-line replacement: run the typecheck and tests" 'typecheck'
has   "other code on the line goes to the person" 'other code.{0,120}person'
has   "posted secret: the person deletes the comment" 'delete the comment'
has   "posted secret: or deletes the revision from the edit history" 'revision.{0,40}edit history'
has   "posted secret: rotation still goes through the CTO" 'rotation.{0,60}CTO'

echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
