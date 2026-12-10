#!/usr/bin/env bash
# Reads a unified diff (git diff / git log -p, any -U; combined --cc diffs of merge commits too) on stdin and prints
# file:line for each added line that names a key, secret, token or password. Never prints the line itself, so no value
# reaches the output. Input from `git log --format='commit %h'` gets `<sha> file:line`, naming the commit that added it.
# The fallback when gitleaks is missing: check each hit with the user before pushing.
# Exit codes: 0 always (no output means no hits)
LC_ALL=C awk '
  /^commit [0-9a-f]+$/ { c = $2 " "; next }
  /^diff --(git|cc|combined) / { hdr = 1; next }
  hdr && /^\+\+\+ / { f = substr($0, 5); sub(/^b\//, "", f); next }
  /^@@+ / { hdr = 0; match($0, /^@+/); nc = RLENGTH - 1; match($0, /\+[0-9]+/); n = substr($0, RSTART + 1, RLENGTH - 1) + 0; next }
  hdr { next }
  # one prefix column per parent: + in every column is a line new in this commit, any - is a line not in the result
  { p = substr($0, 1, nc) }
  p ~ /^[+ ]+$/ {
    if (p !~ / / && tolower(substr($0, nc + 1)) ~ /key|secret|token|password|private key/) print c f ":" n
    n++ }
'
