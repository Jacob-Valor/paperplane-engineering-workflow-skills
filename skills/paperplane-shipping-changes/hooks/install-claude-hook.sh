#!/usr/bin/env bash
# Adds (or removes) the paperplane guard as Claude Code PreToolUse hooks on Bash and on the file tools
# (Edit|Write|MultiEdit|NotebookEdit, so the guard's own files cannot be rewritten that way).
# Usage: bash hooks/install-claude-hook.sh [--project|--user|--commit] [--uninstall]
#   --project (default) <repo root>/.claude/settings.local.json, this clone only
#   --user              $HOME/.claude/settings.json, every repo on this machine
#   --commit            team repo: copies the guard to <repo root>/.claude/hooks/
#                       paperplane-guard.sh, adds it to <repo root>/.claude/settings.json, and adds
#                       the omp adapter .omp/hooks/pre/paperplane-guard.ts (omp ignores Claude Code
#                       hooks); commit all three files. Run it again to refresh the copies.
#                       A session keeps the hook it started with: on a branch with another version of the
#                       guard, or none, every call is refused until the session restarts.
# Keeps every other setting. Running it again does not add a second entry.
# The installed command fails closed: if the guard script is missing or moved, its SHA-256 is not the one
# pinned in the command at install time (a checkout, pull or edit changed it), or it exits with anything
# but 0 (allow) or 2 (block), it exits 2 (block). After a reviewed guard update (pnpm dlx skills update -g),
# run hooks/reinstall-hooks.sh (or, for --commit, pull the updated files) and restart.
# --uninstall removes only the paperplane guard entries (and the --commit copy).
# Exit codes: 0 done · 1 settings file unreadable or not writable ·
#             2 usage error, not in a git repo, neither jq nor python3, or neither sha256sum nor shasum
set -uo pipefail

usage() { sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//'; }
scope=project
uninstall=0
for arg in "$@"; do
  case "$arg" in
    --project) scope=project ;;
    --user) scope=user ;;
    --commit) scope=commit ;;
    --uninstall) uninstall=1 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "unknown argument: $arg"; usage; exit 2 ;;
  esac
done

guard="$(cd "$(dirname "$0")" && pwd)/claude-guard.sh"
# The hook command pins the guard's SHA-256. The guard file is read on every call, and a checkout, pull or
# edit (git switch, gh pr checkout of a branch that changes it) could swap in other code; Claude Code loads
# hook commands once per session, so the pin in the command is the one from install time.
sha=$({ sha256sum 2>/dev/null || shasum -a 256 2>/dev/null; } <"$guard")
sha=${sha%% *}
[ "${#sha}" -eq 64 ] || { echo "needs sha256sum or shasum to pin the guard's hash"; exit 2; }
# Claude Code treats "command not found" (127) and any exit but 2 as non-blocking, so a moved or crashing
# guard would switch every check off. The command checks the file itself and turns any other exit into 2.
# It reads the file once, hashes what it read and runs that same text (bash -c, $0 = the file), so the file
# cannot change between the check and the run. Plain POSIX sh: Claude Code may run it with dash.
# The messages sit inside the hook's echo "...", so \ " $ ` are escaped; the advice texts have no apostrophe, so
# the command can also be quoted with '...'. The installers recognise their entries by missing_msg.
missing_msg='paperplane guard missing; refusing to run unchecked'
changed_msg='paperplane guard: the guard file changed since it was installed (a checkout, pull or edit replaced it); refusing to run unchecked'
hook_command() { # hook_command <guard path as shell text> <advice when missing> <advice when changed>
  # shellcheck disable=SC2016  # expanded by the shell that runs the hook
  printf '%s' "f=$1; p=$sha; "'[ -f "$f" ] || { echo "'"$missing_msg"': $f. '"$2"'" >&2; exit 2; }; g=$(cat -- "$f"; echo x); g=${g%x}; h=$(printf %s "$g" | { sha256sum 2>/dev/null || shasum -a 256 2>/dev/null; }); [ "${h%% *}" = "$p" ] || { echo "'"$changed_msg"': $f. '"$3"'" >&2; exit 2; }; bash -c "$g" "$f" || { s=$?; [ "$s" -eq 2 ] || echo "paperplane guard failed (exit $s); refusing to run the call unchecked" >&2; exit 2; }'
}

if [ "$scope" = user ]; then
  [ -n "${HOME:-}" ] || { echo "HOME is not set"; exit 2; }
  file="$HOME/.claude/settings.json"
else
  root=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "not inside a git repo; cd into the repo or use --user"; exit 2; }
  file="$root/.claude/settings.local.json"
fi
if [ "$scope" = commit ]; then
  file="$root/.claude/settings.json"
  vendored="$root/.claude/hooks/paperplane-guard.sh"
  omp_hook="$root/.omp/hooks/pre/paperplane-guard.ts"
  # The session keeps the hash of the branch it started on, so another branch's guard does not match. Installing
  # would rewrite that branch's committed files, perhaps with an older guard; a restart loads the right hash.
  # omp-guard.ts has the same text.
  advice='This branch probably has another version of the guard, or none. Restart the session, which loads the settings of this branch, or switch back to the previous branch in your own terminal. Do not reinstall the guard: that would change the committed files of this branch'
  # shellcheck disable=SC2016  # Claude Code expands $CLAUDE_PROJECT_DIR when it runs the hook
  command=$(hook_command '"$CLAUDE_PROJECT_DIR/.claude/hooks/paperplane-guard.sh"' "$advice" "$advice")
else
  # The changed-guard message ends with the command that reinstalls every hook from this skill folder;
  # printf %q keeps the path one shell word.
  fix=$(printf 'bash %q' "$(dirname "$guard")/reinstall-hooks.sh" | sed 's/[\\"$`]/\\&/g')
  command=$(hook_command "$(printf '%q' "$guard")" 'Re-run install-claude-hook.sh' \
    "If it is a reviewed guard update, reinstall the hooks. To install it: $fix and restart the session")
fi

if [ -s "$file" ]; then
  current=$(cat "$file") || { echo "cannot read $file"; exit 1; }
else
  [ "$uninstall" -eq 1 ] && { echo "no $file; nothing to remove"; exit 0; }
  current='{}'
fi

# An entry is ours when its command runs paperplane-shipping-changes/hooks/claude-guard.sh or the
# --commit copy .claude/hooks/paperplane-guard.sh, or carries the missing-guard message (a guard installed
# from another folder): a stale entry with an old pinned hash would otherwise block every call.
# shellcheck disable=SC2016 # jq program; $-names are jq variables
jq_prog='
def ours: (.command? // "") | type == "string" and test("paperplane-shipping-changes/hooks/claude-guard\\.sh|\\.claude/hooks/paperplane-guard\\.sh|paperplane guard missing; refusing to run unchecked");
def strip:
  if (.hooks.PreToolUse | type) == "array" then
    .hooks.PreToolUse |= map(
      if (.hooks | type) == "array" and any(.hooks[]; ours)
      then (.hooks |= map(select(ours | not))) | select(.hooks | length > 0)
      else . end)
    | if .hooks.PreToolUse == [] then del(.hooks.PreToolUse) else . end
    | if .hooks == {} then del(.hooks) else . end
  else . end;
if $uninstall == "1" then strip
else strip | .hooks.PreToolUse += [
  {"matcher": "Bash", "hooks": [{"type": "command", "command": $cmd}]},
  {"matcher": "Edit|Write|MultiEdit|NotebookEdit", "hooks": [{"type": "command", "command": $cmd}]}]
end'

py_prog='
import json, re, sys
cmd, uninstall = sys.argv[1], sys.argv[2] == "1"
d = json.loads(sys.stdin.read())
if not isinstance(d, dict):
    raise SystemExit("settings file is not a JSON object")
def ours(h):
    c = h.get("command") if isinstance(h, dict) else None
    return isinstance(c, str) and re.search(r"paperplane-shipping-changes/hooks/claude-guard\.sh|\.claude/hooks/paperplane-guard\.sh|paperplane guard missing; refusing to run unchecked", c) is not None
hooks = d.get("hooks")
if isinstance(hooks, dict) and isinstance(hooks.get("PreToolUse"), list):
    kept = []
    for e in hooks["PreToolUse"]:
        if isinstance(e, dict) and isinstance(e.get("hooks"), list) and any(ours(h) for h in e["hooks"]):
            e["hooks"] = [h for h in e["hooks"] if not ours(h)]
            if not e["hooks"]:
                continue
        kept.append(e)
    hooks["PreToolUse"] = kept
    if not kept:
        del hooks["PreToolUse"]
    if not hooks:
        del d["hooks"]
if not uninstall:
    for m in ("Bash", "Edit|Write|MultiEdit|NotebookEdit"):
        d.setdefault("hooks", {}).setdefault("PreToolUse", []).append(
            {"matcher": m, "hooks": [{"type": "command", "command": cmd}]})
print(json.dumps(d, indent=2))'

if command -v jq >/dev/null 2>&1; then
  updated=$(printf '%s' "$current" | jq --arg cmd "$command" --arg uninstall "$uninstall" "$jq_prog")
elif command -v python3 >/dev/null 2>&1; then
  updated=$(printf '%s' "$current" | python3 -c "$py_prog" "$command" "$uninstall")
else
  echo "needs jq or python3 to edit $file"; exit 2
fi
# shellcheck disable=SC2181 # $? is the status of whichever branch's assignment ran above
[ $? -eq 0 ] && [ -n "$updated" ] || { echo "cannot parse $file as JSON; fix it by hand, it was not changed"; exit 1; }

mkdir -p "$(dirname "$file")" || { echo "cannot create $(dirname "$file")"; exit 1; }
if [ -L "$file" ]; then  # keep a symlinked settings file (dotfiles): write through the link
  printf '%s\n' "$updated" >"$file" || { echo "cannot write $file"; exit 1; }
else
  tmp="$file.tmp.$$"
  # shellcheck disable=SC2015 # clean up and fail when either the write or the move fails
  printf '%s\n' "$updated" >"$tmp" && mv "$tmp" "$file" || { rm -f "$tmp"; echo "cannot write $file"; exit 1; }
fi
if [ "$scope" = commit ]; then
  if [ "$uninstall" -eq 1 ]; then
    rm -f "$vendored" "$omp_hook" || { echo "cannot remove $vendored or $omp_hook"; exit 1; }
  else
    # shellcheck disable=SC2015 # fail when any step of the chain fails
    mkdir -p "$(dirname "$vendored")" && cat "$guard" >"$vendored" || { echo "cannot write $vendored"; exit 1; }
    # the omp adapter with the same hash pinned
    # shellcheck disable=SC2015 # fail when any step of the chain fails
    ts=$(sed "s/^const GUARD_SHA256 = \"[0-9a-f]*\";/const GUARD_SHA256 = \"$sha\";/" "$(dirname "$guard")/omp-guard.ts") \
      && case "$ts" in *"const GUARD_SHA256 = \"$sha\";"*) ;; *) false ;; esac \
      && mkdir -p "$(dirname "$omp_hook")" && printf '%s\n' "$ts" >"$omp_hook" || { echo "cannot write $omp_hook"; exit 1; }
  fi
fi
if [ "$uninstall" -eq 1 ]; then
  echo "removed the paperplane guard from $file"
else
  echo "installed the paperplane guard in $file: $command"
  echo "restart Claude Code (or open /hooks) so it loads the hook"
fi
if [ "$scope" = commit ]; then
  if [ "$uninstall" -eq 1 ]; then
    tracked=$(cd "$root" && git ls-files -- .claude/settings.json .claude/hooks/paperplane-guard.sh .omp/hooks/pre/paperplane-guard.ts | tr '\n' ' ')
    if [ -n "$tracked" ]; then echo "commit the removal: git add -u -- ${tracked% }"; fi
  else
    echo "commit all three files: git add .claude/settings.json .claude/hooks/paperplane-guard.sh .omp/hooks/pre/paperplane-guard.ts"
  fi
fi
