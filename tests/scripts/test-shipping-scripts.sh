#!/usr/bin/env bash
# Behaviour tests for the shipping skill's scripts. Run: bash tests/scripts/run.sh
set -u
here=$(cd "$(dirname "$0")/../.." && pwd)
S="$here/skills/paperplane-shipping-changes/scripts"
pass=0; fail=0
expect() { # expect <name> <wanted-exit> <cmd...>
  local name=$1 want=$2; shift 2
  "$@" >/tmp/pp-test-out.$$ 2>&1; local got=$?
  if [ "$got" -eq "$want" ]; then pass=$((pass+1)); echo "ok   $name"
  else fail=$((fail+1)); echo "FAIL $name: exit $got, wanted $want"; sed 's/^/     /' /tmp/pp-test-out.$$; fi
}

work=$(mktemp -d); trap 'rm -rf "$work" /tmp/pp-test-out.$$' EXIT
cd "$work" || exit 1
git init -q --bare origin.git
git clone -q origin.git repo 2>/dev/null
cd repo || exit 1
git config user.name "Test Dev"; git config user.email "dev@example.com"
git switch -qc develop
echo a > a; : > pnpm-lock.yaml; git add .; git commit -qm init; git push -q origin develop

if command -v gitleaks >/dev/null 2>&1; then clean=0; else clean=3; fi
# PATH with every command but gitleaks: PATH=/usr/bin:/bin no longer hides it where gitleaks is in /usr/bin
nogl="$work/nogl-bin"; mkdir -p "$nogl"
old_ifs=$IFS; IFS=:; for d in $PATH; do for f in "$d"/*; do n=${f##*/}
  [ "$n" = gitleaks ] || [ -e "$nogl/$n" ] || { [ -f "$f" ] && [ -x "$f" ] && ln -s "$f" "$nogl/$n"; }
done; done; IFS=$old_ifs

# pre-push.sh
expect "pre-push blocks on develop" 1 bash "$S/pre-push.sh"
git switch -qc fix/x; echo b > b; git add b; git commit -qm "fix(x): b"
expect "pre-push passes a clean branch" "$clean" bash "$S/pre-push.sh"
echo '{}' > package-lock.json; git add package-lock.json; git commit -qm lock
expect "pre-push blocks a second lockfile" 1 bash "$S/pre-push.sh"
git reset -q --hard HEAD~1
echo X=1 > .env.local; git add -f .env.local; git commit -qm env
expect "pre-push blocks a .env file" 1 bash "$S/pre-push.sh"
git reset -q --hard HEAD~1
git switch -qc fix/env-elsewhere; echo X=1 > .env.local; git add -f .env.local; git commit -qm env; git switch -q fix/x
expect "pre-push checks a given commit, not the checked-out branch" 1 bash "$S/pre-push.sh" origin/develop fix/env-elsewhere
expect "pre-push with no commit still checks the checked-out branch" "$clean" bash "$S/pre-push.sh"
expect "pre-push: unknown commit is not runnable" 2 bash "$S/pre-push.sh" origin/develop no-such-ref
fake="$work/fake-gitleaks"; mkdir -p "$fake"
printf '#!/bin/sh\necho "error: could not open repository" >&2; exit 1\n' > "$fake/gitleaks"; chmod +x "$fake/gitleaks"
expect "pre-push: a gitleaks error blocks as an error, not a finding" 1 env PATH="$fake:$PATH" bash "$S/pre-push.sh"
grep -q 'an error, not a finding' /tmp/pp-test-out.$$ || { fail=$((fail+1)); echo "FAIL pre-push: gitleaks error message"; }
printf '#!/bin/sh\necho "Finding: REDACTED"; echo "leaks found: 1"; exit 1\n' > "$fake/gitleaks"
expect "pre-push: a gitleaks finding blocks as a secret" 1 env PATH="$fake:$PATH" bash "$S/pre-push.sh"
grep -q 'gitleaks found a secret' /tmp/pp-test-out.$$ || { fail=$((fail+1)); echo "FAIL pre-push: gitleaks finding message"; }
printf 'a\n<<<<<<< HEAD\nours\n=======\ntheirs\n>>>>>>> origin/develop\n' > m.txt; git add m.txt; git commit -qm "merge with markers"
expect "pre-push blocks conflict markers added on the branch" 1 bash "$S/pre-push.sh"
grep -q 'conflict markers in the commits: m.txt' /tmp/pp-test-out.$$ || { fail=$((fail+1)); echo "FAIL pre-push: names the file with markers"; }
git reset -q --hard HEAD~1
printf '<<<<<<<<<< HEAD\nx\n>>>>>>>>>> b\n' > m.txt; git add m.txt; git commit -qm "long markers"
expect "pre-push blocks longer (conflict-marker-size) markers" 1 bash "$S/pre-push.sh"
git reset -q --hard HEAD~1
echo X= > .env.example; git add .env.example; git commit -qm example
expect "pre-push allows .env.example" "$clean" bash "$S/pre-push.sh"
mkdir dist; echo x > dist/a.js; git add -f dist; git commit -qm dist
expect "pre-push blocks build output" 1 bash "$S/pre-push.sh"
git reset -q --hard HEAD~1
echo X=1 > .env; git add -f .env; git commit -qm env; git rm -q .env; git commit -qm "rm env"
expect "pre-push blocks a .env added then removed" 1 bash "$S/pre-push.sh"
git reset -q --hard HEAD~2
# false positives: build/ not at the root or next to package.json, and .env templates
mkdir -p src/build; echo x > src/build/x.ts; git add src; git commit -qm "src build dir"
expect "pre-push allows src/build/x.ts" "$clean" bash "$S/pre-push.sh"
git reset -q --hard HEAD~1
for f in .env.sample .env.template .env.dist .env.production.example; do
  echo X= > "$f"; git add "$f"; git commit -qm "tpl $f"
  expect "pre-push allows $f" "$clean" bash "$S/pre-push.sh"
  git reset -q --hard HEAD~1
done
mkdir build; echo x > build/a.js; git add -f build; git commit -qm "root build"
expect "pre-push blocks build/ at the repo root" 1 bash "$S/pre-push.sh"
git reset -q --hard HEAD~1
mkdir -p packages/web/dist; echo '{}' > packages/web/package.json; echo x > packages/web/dist/a.js
git add -f packages; git commit -qm "pkg dist"
expect "pre-push blocks dist/ next to a package.json" 1 bash "$S/pre-push.sh"
git reset -q --hard HEAD~1
mkdir -p packages/web/coverage; echo x > packages/web/coverage/a.js; git add -f packages; git commit -qm "dir without package.json"
expect "pre-push allows coverage/ with no package.json beside it" "$clean" bash "$S/pre-push.sh"
git reset -q --hard HEAD~1
git switch -q develop; mkdir dist; echo x > dist/old.js; echo '{}' > package-lock.json
git add -f dist package-lock.json; git commit -qm "old junk"; git push -q origin develop
git switch -qc chore/cleanup; git rm -rq dist package-lock.json; git commit -qm "chore(repo): remove junk"
expect "pre-push allows deleting a lockfile and build output" "$clean" bash "$S/pre-push.sh"
git switch -q fix/x
if command -v gitleaks >/dev/null 2>&1; then
  # token-shaped fixture: gitleaks missed the old random AWS-style value in 1 of 60 local runs, this one in 0 of 60;
  # bounded input, because an unbounded tr on /dev/urandom hung on the macOS runner
  printf 'token = ghp_%s\n' "$(head -c 800 /dev/urandom | LC_ALL=C tr -dc 'A-Za-z0-9' | head -c 36)" > k.ts
  git add k.ts; git commit -qm leak
  expect "pre-push blocks a secret" 1 bash "$S/pre-push.sh"
  git reset -q --hard HEAD~1
fi
expect "pre-push exits 3 without gitleaks" 3 env PATH="$nogl" bash "$S/pre-push.sh"
grep -q '^  (none)$' /tmp/pp-test-out.$$ || { fail=$((fail+1)); echo "FAIL pre-push without gitleaks: a clean branch lists no hits"; }
git switch -qc fix/nogl-hits
printf 'x\nconst apiKey = "pp_VALUE_9f3a"\n' > s.ts; git add s.ts; git commit -qm "new file"
printf 'one\ntwo\nPASSWORD=pp_VALUE_77c1\nthree\n' > a; git commit -qam "edit mid-file"
expect "pre-push without gitleaks lists hits" 3 env PATH="$nogl" bash "$S/pre-push.sh"
{ grep -qx '  s.ts:2' /tmp/pp-test-out.$$ && grep -qx '  a:3' /tmp/pp-test-out.$$; } \
  || { fail=$((fail+1)); echo "FAIL pre-push without gitleaks: hits are file:line"; sed 's/^/     /' /tmp/pp-test-out.$$; }
grep -q 'pp_VALUE' /tmp/pp-test-out.$$ && { fail=$((fail+1)); echo "FAIL pre-push without gitleaks: printed a value"; }
git switch -q fix/x
git switch -qc fix/nogl-removed
printf 'ok\nconst token = "pp_VALUE_5d2e"\n' > r.ts; git add r.ts; git commit -qm "add r"
printf 'ok\n' > r.ts; git commit -qam "remove the token again"
expect "pre-push without gitleaks: a secret removed in a later commit is still listed" 3 env PATH="$nogl" bash "$S/pre-push.sh"
grep -qx '  r.ts:2' /tmp/pp-test-out.$$ \
  || { fail=$((fail+1)); echo "FAIL pre-push without gitleaks: scans every pushed commit, not the net diff"; sed 's/^/     /' /tmp/pp-test-out.$$; }
grep -q 'pp_VALUE' /tmp/pp-test-out.$$ && { fail=$((fail+1)); echo "FAIL pre-push without gitleaks: printed a removed value"; }
git switch -q fix/x

# check-pr-body.sh
cat > good.md <<'EOF'
## What changed
Fix OTP timeout.

## How I verified it
- Commands: pnpm test (42 passed)
- iOS: iPhone 16 sim, iOS 26
- Android: Pixel 8 emulator, API 35

## Risk
OTP flow on slow networks. Not done: resend copy.

## Checklist
- [x] Title is `type(scope): summary`

AI-assisted: yes (Claude Code) — ran pnpm test
EOF
sed -e 's/^- Android: .*/- Android:/' good.md > no-android.md
sed -e 's/^AI-assisted: .*/AI-assisted: yes \/ no/' good.md > placeholder.md
awk '/^## Risk/{print; getline; print ""; next} {print}' good.md > no-risk.md
expect "body: complete, app repo" 0 bash "$S/check-pr-body.sh" --mobile good.md
expect "body: empty Android line, app repo" 1 bash "$S/check-pr-body.sh" --mobile no-android.md
expect "body: empty Android line, backend repo" 0 bash "$S/check-pr-body.sh" --no-mobile no-android.md
expect "body: AI-assisted placeholder" 1 bash "$S/check-pr-body.sh" --no-mobile placeholder.md
expect "body: empty Risk" 1 bash "$S/check-pr-body.sh" --no-mobile no-risk.md
sed -e 's/^- iOS: .*/- iOS: pending/' -e 's/^- Android: .*/- Android: not verified yet/' good.md > pending.md
expect "body: 'pending' / 'not verified yet' device lines, app repo" 1 bash "$S/check-pr-body.sh" --mobile pending.md
grep -q "^NOT DONE: '- iOS:'" /tmp/pp-test-out.$$ && grep -q "^NOT DONE: '- Android:'" /tmp/pp-test-out.$$ \
  && { pass=$((pass+1)); echo "ok   body: names both pending lines"; } || { fail=$((fail+1)); echo "FAIL body: names both pending lines"; sed 's/^/     /' /tmp/pp-test-out.$$; }
expect "body: pending device lines, backend repo" 0 bash "$S/check-pr-body.sh" --no-mobile pending.md
expect "body: device lines without a screenshot still pass" 0 bash "$S/check-pr-body.sh" --mobile good.md
grep -q '^WARNING: a mobile change with no screenshot' /tmp/pp-test-out.$$ \
  && { pass=$((pass+1)); echo "ok   body: warns about the missing screenshot"; } || { fail=$((fail+1)); echo "FAIL body: warns about the missing screenshot"; sed 's/^/     /' /tmp/pp-test-out.$$; }
mkdir -p .github/workflows; printf 'jobs:\n  standard:\n    with:\n      mobile: true\n' > .github/workflows/standard.yml
expect "body: app repo detected from standard.yml" 1 bash "$S/check-pr-body.sh" no-android.md
expect "body: usage error" 2 bash "$S/check-pr-body.sh"

echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
