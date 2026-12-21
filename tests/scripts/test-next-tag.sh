#!/usr/bin/env bash
# Behaviour tests for the releasing skill's next-tag.sh. Run: bash tests/scripts/run.sh
set -u
here=$(cd "$(dirname "$0")/../.." && pwd)
S="$here/skills/paperplane-releasing/scripts"
out=/tmp/pp-test-out.$$; err=/tmp/pp-test-err.$$
pass=0; fail=0
expect() { # expect <name> <wanted-exit> <cmd...>   (stdout in $out, stderr in $err)
  local name=$1 want=$2; shift 2
  "$@" >"$out" 2>"$err"; local got=$?
  if [ "$got" -eq "$want" ]; then pass=$((pass+1)); echo "ok   $name"
  else fail=$((fail+1)); echo "FAIL $name: exit $got, wanted $want"; sed 's/^/     /' "$out" "$err"; fi
}
same() { # same <name> <file> <wanted-content>
  local name=$1 file=$2 want=$3 got
  got=$(cat "$file")
  if [ "$got" = "$want" ]; then pass=$((pass+1)); echo "ok   $name"
  else fail=$((fail+1)); echo "FAIL $name: got '$got', wanted '$want'"; fi
}

work=$(mktemp -d); trap 'rm -rf "$work" "$out" "$err"' EXIT
cd "$work" || exit 1
git init -q repo
cd repo || exit 1
git config user.name "Test Dev"; git config user.email "dev@example.com"
echo a > a; git add a; git commit -qm init
tag() { GIT_COMMITTER_DATE="$1" git tag -a -m "$2" "$2"; } # tag <date> <name>: annotated, fixed tag date

nt() { bash "$S/next-tag.sh" --no-fetch "$@"; }

expect "no tags: base tag" 0 nt --date 2026-10-09
same   "no tags: base tag name" "$out" "prod-2026.10.09"
same   "no tags: no CTO warning" "$err" ""
expect "no tags: --previous has nothing to roll back to" 1 nt --previous

tag "2026-10-08T10:00:00" prod-2026.10.08
tag "2026-10-08T15:00:00" prod-2026.10.08.2
tag "2026-10-10T10:00:00" prod-2026.10.10
expect "other dates ignored" 0 nt --date 2026-10-09
same   "other dates ignored: name" "$out" "prod-2026.10.09"

tag "2026-10-09T09:00:00" prod-2026.10.09
expect "base exists: .2" 0 nt --date 2026-10-09
same   "base exists: name" "$out" "prod-2026.10.09.2"
same   "base exists: no CTO warning" "$err" ""

tag "2026-10-09T12:00:00" prod-2026.10.09.2
expect ".2 exists: .3" 0 nt --date 2026-10-09
same   ".2 exists: name" "$out" "prod-2026.10.09.3"
same   ".2 exists: CTO warning on stderr" "$err" "confirm prod-2026.10.09.3 with the CTO (the guide only shows .2)"

tag "2026-10-09T13:00:00" prod-2026.10.09.10
tag "2026-10-09T13:00:01" prod-2026.10.09.2-bad
expect "highest .N wins numerically, odd names ignored" 0 nt --date 2026-10-09
same   "highest .N: name" "$out" "prod-2026.10.09.11"

expect "uat prefix: no uat tags" 0 nt --prefix uat --date 2026-10-09
same   "uat prefix: name" "$out" "uat-2026.10.09"
tag "2026-10-09T08:00:00" uat-2026.10.09
expect "uat prefix: base exists" 0 nt --prefix uat --date 2026-10-09
same   "uat prefix: .2" "$out" "uat-2026.10.09.2"

today=$(date +%Y.%m.%d)
expect "default date is today" 0 nt
tomorrow_ok=$(date +%Y.%m.%d)
if [ "$today" = "$tomorrow_ok" ]; then same "default date: name" "$out" "prod-$today"; else pass=$((pass+1)); echo "ok   default date: skipped, midnight passed"; fi
# PAPERPLANE_RELEASE_TZ: the day in that zone. UTC+14 and UTC-12 are always on different days.
east=$(TZ=Etc/GMT-14 date +%Y.%m.%d)
expect "release TZ UTC+14" 0 env PAPERPLANE_RELEASE_TZ=Etc/GMT-14 bash "$S/next-tag.sh" --no-fetch
cp "$out" "$out.east"
expect "release TZ UTC-12" 0 env PAPERPLANE_RELEASE_TZ=Etc/GMT+12 bash "$S/next-tag.sh" --no-fetch
if [ "$east" = "$(TZ=Etc/GMT-14 date +%Y.%m.%d)" ]; then
  same "release TZ UTC+14: that zone's day" "$out.east" "prod-$east"
  same "release TZ UTC-12: that zone's day" "$out" "prod-$(TZ=Etc/GMT+12 date +%Y.%m.%d)"
  # shellcheck disable=SC2015 # the pass block only increments and echoes; it cannot fail
  [ "$(cat "$out")" != "$(cat "$out.east")" ] && { pass=$((pass+1)); echo "ok   release TZ: the two zones give different days"; } \
    || { fail=$((fail+1)); echo "FAIL release TZ: UTC+14 and UTC-12 gave the same day"; }
else pass=$((pass+3)); echo "ok   release TZ: skipped, midnight passed"; fi
rm -f "$out.east"
expect "release TZ: unknown zone is a usage error" 2 env PAPERPLANE_RELEASE_TZ=Mars/Olympus bash "$S/next-tag.sh" --no-fetch
expect "release TZ: path tricks are a usage error" 2 env PAPERPLANE_RELEASE_TZ=../zoneinfo/UTC bash "$S/next-tag.sh" --no-fetch
# /usr/share/zoneinfo/Asia is a directory: date would fall back to UTC without a word.
expect "release TZ: a zone directory (Asia) is a usage error" 2 env PAPERPLANE_RELEASE_TZ=Asia bash "$S/next-tag.sh" --no-fetch
expect "release TZ: a zone directory with a slash (America/) is a usage error" 2 env PAPERPLANE_RELEASE_TZ=America/ bash "$S/next-tag.sh" --no-fetch
expect "release TZ: Asia/Vientiane accepted" 0 env PAPERPLANE_RELEASE_TZ=Asia/Vientiane bash "$S/next-tag.sh" --no-fetch
same   "release TZ: Asia/Vientiane's day" "$out" "prod-$(TZ=Asia/Vientiane date +%Y.%m.%d)"
expect "release TZ: --date wins over the zone" 0 env PAPERPLANE_RELEASE_TZ=Mars/Olympus bash "$S/next-tag.sh" --no-fetch --date 2026-10-20
same   "release TZ: --date name" "$out" "prod-2026.10.20"

expect "--previous: newest prod tag by name" 0 nt --previous
same   "--previous: name" "$out" "prod-2026.10.10"
expect "--previous ignores uat tags" 0 nt --previous --prefix uat
same   "--previous uat: name" "$out" "uat-2026.10.09"
expect "--previous --before: the tag before the bad release" 0 nt --previous --before prod-2026.10.10
same   "--previous --before: name" "$out" "prod-2026.10.09.10"
# Same day: the higher version suffix wins (prod-X.2 over prod-X, prod-X.10 over prod-X.9), whatever the tag date.
tag "2026-11-01T10:00:00" prod-2026.11.01
tag "2026-11-01T10:00:00" prod-2026.11.01.2
tag "2026-11-01T10:00:00" prod-2026.11.01.10
tag "2026-11-01T10:00:00" prod-2026.11.01.9
expect "--previous same day: highest suffix" 0 nt --previous
same   "--previous tie: name" "$out" "prod-2026.11.01.10"
expect "--previous --before in a tie: next lower suffix" 0 nt --previous --before prod-2026.11.01.10
same   "--previous --before tie: name" "$out" "prod-2026.11.01.9"
# Lightweight tags (what the CTO's `git tag <name>` makes) carry the commit date, not the tag date: order by name.
ltag() { GIT_COMMITTER_DATE="$1" git commit -q --allow-empty -m "$2" && git tag "$2"; } # ltag <commit date> <name>
ltag "2026-10-01T10:00:00" prod-2026.12.01
ltag "2026-12-01T13:00:00" prod-2026.12.01.2
ltag "2026-12-01T12:00:00" prod-2026.12.01.10
expect "--previous with lightweight tags: highest by name" 0 nt --previous
same   "--previous lightweight: .10 over .2" "$out" "prod-2026.12.01.10"
expect "--previous --before .10 (lightweight)" 0 nt --previous --before prod-2026.12.01.10
same   "--previous --before .10: .2" "$out" "prod-2026.12.01.2"
expect "--previous --before .2 (lightweight)" 0 nt --previous --before prod-2026.12.01.2
same   "--previous --before .2: the base tag" "$out" "prod-2026.12.01"
expect "--previous --before the base (lightweight, older commit date than earlier tags)" 0 nt --previous --before prod-2026.12.01
same   "--previous --before base: previous day's highest" "$out" "prod-2026.11.01.10"
expect "next tag after lightweight .10" 0 nt --date 2026-12-01
same   "next after lightweight .10: name" "$out" "prod-2026.12.01.11"
# git's version:refname sort follows versionsort.suffix; with suffix .2 it put prod-D.2 below prod-D.
git config versionsort.suffix .2
expect "--previous ignores versionsort.suffix" 0 nt --previous
same   "--previous versionsort.suffix: name" "$out" "prod-2026.12.01.10"
expect "--previous --before .2 ignores versionsort.suffix" 0 nt --previous --before prod-2026.12.01.2
same   "--previous --before .2 versionsort.suffix: the base tag" "$out" "prod-2026.12.01"
git config --unset versionsort.suffix
# Impossible dates are not releases: ignored, never ranked newest.
ltag "2026-12-02T10:00:00" prod-2026.13.40
ltag "2026-12-02T10:00:01" prod-2026.12.32
ltag "2026-12-02T10:00:02" prod-2026.00.15
ltag "2026-12-02T10:00:03" prod-2026.12.00
expect "--previous ignores impossible dates" 0 nt --previous
same   "--previous impossible dates: name" "$out" "prod-2026.12.01.10"
expect "--before an impossible-date tag is a usage error" 2 nt --previous --before prod-2026.13.40
# A bare day and its .1: bare < .1 < .2.
ltag "2026-12-03T10:00:00" prod-2026.12.03.1
ltag "2026-12-03T10:00:01" prod-2026.12.03
expect "--previous: .1 over the bare day" 0 nt --previous
same   "--previous .1 over bare: name" "$out" "prod-2026.12.03.1"
expect "--previous --before .1: the bare day" 0 nt --previous --before prod-2026.12.03.1
same   "--previous --before .1: name" "$out" "prod-2026.12.03"
ltag "2026-12-03T10:00:02" prod-2026.12.03.2
expect "--previous --before .2: .1" 0 nt --previous --before prod-2026.12.03.2
same   "--previous --before .2: name" "$out" "prod-2026.12.03.1"
git tag prod-2026.12.03.0; git tag prod-2026.12.03.02
expect "--previous ignores .0 and zero-padded suffixes" 0 nt --previous
same   "--previous .0/.02 ignored: name" "$out" "prod-2026.12.03.2"
expect "--previous --before the bare day: the day before" 0 nt --previous --before prod-2026.12.03
same   "--previous --before bare: name" "$out" "prod-2026.12.01.10"
expect "--before an unknown tag is a usage error" 2 nt --previous --before prod-2026.01.01
expect "--before without --previous is a usage error" 2 nt --before prod-2026.10.10

before=$(git tag -l | wc -l)
nt --date 2026-10-09 >/dev/null 2>&1
same "never creates tags" <(git tag -l | wc -l) "$before"

git remote add origin "$work/missing.git"
expect "fetch failure stops (unreachable origin)" 2 bash "$S/next-tag.sh" --date 2026-10-09
git remote remove origin
expect "usage: bad prefix" 2 nt --prefix v
expect "usage: bad date" 2 nt --date 2026.10.09
expect "usage: --date 2026-02-31 is not a day" 2 nt --date 2026-02-31
expect "usage: --date 2026-04-31 is not a day" 2 nt --date 2026-04-31
expect "usage: --date 2025-02-29 (not a leap year)" 2 nt --date 2025-02-29
expect "usage: --date 1900-02-29 (century, not leap)" 2 nt --date 1900-02-29
expect "--date 2028-02-29 (leap year)" 0 nt --date 2028-02-29
same   "leap day name" "$out" "prod-2028.02.29"
expect "--date 2000-02-29 (400-year leap)" 0 nt --date 2000-02-29
expect "--date 2026-12-31" 0 nt --date 2026-12-31
expect "usage: --date without a value" 2 nt --date
expect "usage: --date with an empty value" 2 nt --date ""
expect "usage: --prefix without a value" 2 nt --prefix
expect "usage: unknown flag" 2 nt --push
expect "help" 0 nt --help
same   "help: ends with the exit codes" <(tail -1 "$out") "#             repo, or fetch failed"
cd "$work" || exit 1
expect "not a git repo" 2 nt

echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
