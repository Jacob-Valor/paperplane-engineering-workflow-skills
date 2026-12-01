#!/usr/bin/env bash
# Reads a unified diff (git diff / git log -p, any -U) on stdin and prints file:line for each added line
# that names a key, secret, token or password. Never prints the line itself, so no value reaches the output.
# The fallback when gitleaks is missing: check each hit with the user before pushing.
# Exit codes: 0 always (no output means no hits)
LC_ALL=C awk '
  /^diff --git / { hdr = 1; next }
  hdr && /^\+\+\+ / { f = substr($0, 5); sub(/^b\//, "", f); next }
  /^@@ / { hdr = 0; match($0, /\+[0-9]+/); n = substr($0, RSTART + 1, RLENGTH - 1) + 0; next }
  hdr { next }
  /^\+/ { if (tolower($0) ~ /key|secret|token|password|private key/) print f ":" n; n++; next }
  /^ / { n++ }
'
