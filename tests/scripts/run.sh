#!/usr/bin/env bash
# Runs every tests/scripts/test-*.sh in parallel and prints the total. Each test file exits non-zero on failure.
# Run: bash tests/scripts/run.sh
set -u
dir=$(cd "$(dirname "$0")" && pwd)
logs=$(mktemp -d "${TMPDIR:-/tmp}/pp-run.XXXXXX") || exit 1
trap 'rm -rf "$logs"' EXIT
names=(); pids=()
for t in "$dir"/test-*.sh; do
  n=$(basename "$t")
  bash "$t" >"$logs/$n.log" 2>&1 &
  names+=("$n"); pids+=($!)
done
failed=()
total=0
i=0
while [ "$i" -lt "${#names[@]}" ]; do
  n=${names[i]}
  wait "${pids[i]}" || failed+=("$n")
  echo "== $n"
  cat "$logs/$n.log"
  c=$(sed -n 's/^\([0-9][0-9]*\) passed, [0-9][0-9]* failed$/\1/p' "$logs/$n.log" | tail -1)
  total=$((total + ${c:-0})); i=$((i + 1))
done
echo "total: $total passed in ${#names[@]} files"
if [ ${#failed[@]} -gt 0 ]; then
  echo "FAILED: ${failed[*]}"
  exit 1
fi
echo "all script tests passed"
