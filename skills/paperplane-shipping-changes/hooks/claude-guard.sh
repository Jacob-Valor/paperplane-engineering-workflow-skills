#!/usr/bin/env bash
# Claude Code PreToolUse hook: blocks Bash commands an agent must never run in
# paperplanehq repos (merge, merge queue, approve, force-push, push to develop/uat/main,
# release tags, --no-verify, stage-everything, repo settings, workflow re-runs, printing
# the GitHub token, curl/wget/httpie writes to the GitHub API, npm/yarn/bun/npx in a
# pnpm repo) and Edit/Write/MultiEdit/NotebookEdit or git restore/checkout/update-index
# of the guard's own files. Install it with:
# bash <skill>/hooks/install-claude-hook.sh
# Usage: bash claude-guard.sh < hook-input.json
#   input: {"tool_name":"Bash","tool_input":{"command":"..."},"cwd":"..."}
#          {"tool_name":"Edit","tool_input":{"file_path":"..."},"cwd":"..."}
# Exit codes: 0 allowed · 2 blocked, reason on stderr (Claude Code shows it to
#             the agent) · 1 could not read the input and it names no tool we guard
#             (the installed hook command turns that 1 into 2, a block);
#             input that names the Bash/Edit/Write tools but cannot be read fails closed (2)
# Needs python3 (3.6+, standard library only): without it every Bash/Edit/Write call is refused.
#
# The bash part below only starts the checker: the analysis is the Python program in the
# heredoc after it. It splits the command the way bash does (quotes, $'...', {a,b}, {a..c}, $( ),
# $(( )), $IFS, heredocs, aliases the command defines) and judges each simple command. The heredoc
# is part of the hashed text, so the code that runs is the code that was pinned. A checker
# that crashes or cannot start refuses the call.
#
# Limits: a best-effort guard for an agent that is not trying to evade it, not a
# sandbox. The git pre-push hook (hooks/git-pre-push) and the server's branch
# protection and required reviews are the real controls. What this does NOT catch:
#  - tools other than Bash/Edit/Write/MultiEdit/NotebookEdit (MCP tools, an IDE);
#  - a value it cannot read. A literal VAR=value in the same command is followed. An unknown
#    variable or substitution as a push target is allowed while the branch you are on is not
#    develop/uat/main, because blocking every variable blocked normal work; ${VAR-default},
#    xargs-fed refs, a literal protected name beside it and a protected current branch are
#    refused. As the command word it is caught only when push, merge or gh words follow;
#  - text it does not read: files over 64KB, binary files, scripts nested more than 3 deep,
#    files that do not exist yet (one this command wrote is scanned), stdin from a file, git
#    include files, and aliases, functions, hooks, PATH and settings made by an earlier command;
#  - git or gh under another name (a copy, a link) or found through a PATH entry it cannot read;
#  - shell forms it does not expand: long brace ranges, extended globs, a glob after a command it
#    does not know, word splitting of variables other than IFS, indirect and transforming ${...};
#  - what well-known shell-init generators print (eval/source of them is allowed), and
#    python/node/ruby/perl code beyond a text scan for git/gh command lines;
#  - remote hops it cannot parse (a far-side script, a Makefile target, a CI job) and tools that
#    build the git command themselves. A command it does not know is checked from its first later
#    word that is git, gh or a shell, or a quoted command line starting with git or gh;
#  - a script run by package-manager exec after more than two options that may take a value;
#  - protected-file changes by programs it does not know, by a delete pattern that does not
#    mention the file, or through a symlink or a folder above it in a Bash path (Edit/Write
#    resolve the directory), and a hook-skipping variable not set on the command line;
#  - a pathspec that starts with a variable and ends in a literal folder and names the repo root;
#  - the guard's installers beside this file run unread (--uninstall is refused; a vendored copy
#    in .claude/hooks reads and refuses them), and this skill's hooks/ and scripts/ stay editable
#    in a checkout of the skills repo, unless the guard that runs is that checkout's own;
#  - size: over 128KB, 6000 statements or 64 nested $( ) the guard stops parsing; it refuses
#    when the text names git, gh or a protected path, and lets it run otherwise;
#  - the GitHub token read other than through gh or git credential, and a curl/wget/httpie
#    write whose URL it cannot read or that is no known GitHub API address;
#  - git commands that replace the whole tree (branch switch, pull, merge, reset, stash pop) can
#    change this file: the installed hook command then finds a SHA-256 other than the pinned one
#    and blocks every call until the installer runs again and the session restarts. A new session
#    loads whatever .claude/settings.json the checkout holds: review .claude/ and .omp/ in PRs.
# A hook that Claude Code times out (60s) lets the command run, so the checker refuses at 25s.
# The installed command fails closed (exit 2) when this file is missing, differs from the pinned
# hash, or exits with anything but 0 or 2. It reads the file once, hashes it and runs that text
# (bash -c): keep it well under 128KB, Linux's limit for one argument (over it every call blocks).
set -uo pipefail
export LC_ALL=C

case "${1:-}" in
  -h|--help) sed -n '2,16p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
esac

if ! command -v python3 >/dev/null 2>&1; then
  # No checker: read the input with builtins only and refuse every call to a tool the guard checks.
  IFS= read -r -d '' json
  t=${json//[[:space:]]/}
  { [ -z "$t" ] || [ "$t" = null ]; } && exit 0 # no tool call at all
  shopt -s nocasematch
  if [[ $json =~ \"tool_name\"[[:space:]]*:[[:space:]]*\"([A-Za-z]*)\" ]]; then
    case "${BASH_REMATCH[1]}" in
      bash|edit|write|multiedit|notebookedit)
        echo "paperplane guard: needs python3 to check a ${BASH_REMATCH[1]} call; refusing to run it unchecked" >&2
        exit 2 ;;
    esac
    exit 0 # a tool the guard does not check
  fi
  echo "paperplane guard: could not read the hook input; command not checked" >&2
  exit 1
fi

# The checker reads its code from the heredoc (stdin) and the hook input from fd 3, so the code that
# runs is the text that was hashed. -I -S: no PYTHON* variables, user site or site-packages.
python3 -I -S - "${BASH_SOURCE[0]:-$0}" "$PWD" 3<&0 <<'PY'
import fnmatch, glob, json, os, re, signal, sys


def _timeout(*_):
    sys.stderr.write("paperplane guard: the check took too long; refusing to run the call unchecked\n")
    sys.stderr.flush()
    os._exit(2)


signal.signal(signal.SIGALRM, _timeout)
signal.alarm(25)  # the omp adapter gives the guard 30 s, Claude Code 60 s; a hook that times out lets the call run

R_PROTECTED = "pushing to develop/uat/main is not allowed; push your feature/fix/chore branch and open a PR"
R_FORCE = "force push is not allowed (--force, -f, --force-with-lease, --force-if-includes, +refspec); merge the remote branch instead"
R_NOVERIFY = "--no-verify skips the repo's checks; fix what fails instead"
R_TAGS = "pushing release tags (prod-*, uat-*, --tags) or creating releases is the CTO's job"
R_ALLBRANCHES = "git push --all/--mirror also pushes develop/uat/main; push one branch by name"
R_STAGEALL = "stage files by name (git add path/to/file); git add -A/--all/. and git commit -a can pick up secrets and build output"
R_MERGE = "agents never merge PRs or turn on auto-merge; a human merges"
R_APPROVE = "agents never approve PRs; a human reviewer approves"
R_SETTINGS = "repo settings belong to the CTO; do not change them with gh repo edit/delete/archive/rename, gh secret/variable, gh api on the repo, branch protection, rulesets, hooks, collaborators, environments or keys"
R_REFAPI = "creating, moving, committing to or deleting develop/uat/main or release refs, tags and releases through the API skips the push checks; a human does that"
R_CLEANX = "git clean -x/-X also deletes ignored files such as .claude/settings.local.json (this guard's own settings); use git clean -fd, or -n to preview"
R_PNPM = "this repo uses pnpm (pnpm-lock.yaml); use pnpm install, pnpm add or pnpm dlx instead"
R_GITCONFIG = "core.hooksPath, alias.* (\"!\" shell aliases above all), paperplane.* and GIT_CONFIG_*/GIT_DIR/GIT_EXEC_PATH skip the repo's hooks or hide the real command; run plain git"
R_PLUMBING = "git send-pack skips the pre-push hook; use git push"
R_REFSPEC = "refspecs with wildcards (* ? [...]), {braces} or $'...' can reach develop/uat/main; name the branch"
R_GHEXT = "gh aliases and extensions hide or run other commands; use plain gh"
R_GHFILE = "gh api graphql with query=@file or --input hides the mutation; put the query inline"
R_DYNPUSH = "name the branch literally: the guard cannot see what $VAR, ${...} or $(...) holds, and the branch you are on is develop/uat/main (or unknown here) or xargs feeds the refs"
R_DYNCMD = "the command word is a variable or substitution the guard cannot see through; write git and gh literally"
R_HIDDEN = "piping decoded or downloaded text into a shell (or eval/sh -c of a substitution) hides the command; run the command itself"
R_PMEXEC = "too many options after exec to tell what it runs; put the options before exec (pnpm --filter app exec ...)"
R_SELF = "the guard and its settings are the CTO's to change; do not remove, edit or disable them"
R_SKIPHOOK = "HUSKY=0, HUSKY_SKIP_HOOKS, LEFTHOOK=0, SKIP= and PRE_COMMIT_ALLOW_NO_CONFIG turn off the repo's hooks; let the hooks run"
R_REFWRITE = "moving develop/uat/main with update-ref or branch -f/-m/-d rewrites a protected branch; a human does that"
R_TOKEN = "printing the GitHub token (gh auth token, gh auth status -t, gh auth git-credential, git credential fill/get) lets a command reach the API outside gh and this guard; use gh commands"
R_RAWAPI = "writing to the GitHub API with curl, wget or httpie (POST/PUT/PATCH/DELETE or a request body) skips the gh checks; use gh pr ... or gh api so the guard can read the call"
R_RERUN = "re-running workflow runs or jobs can deploy again (a rollback re-runs deploy jobs); the CTO runs gh run rerun"
R_DISPATCH = "starting a workflow by hand (gh workflow run/enable, a workflow or repository dispatch) can deploy; the CTO starts deploy workflows"
R_REVIEWEVENT = "a GraphQL addPullRequestReview/submitPullRequestReview needs an inline event: COMMENT or REQUEST_CHANGES; an event from a variable or file, or no event, can approve"

# A word holding a value the guard cannot read carries a marker: SOH for $VAR / ${...}, STX for
# $(...) / backticks, ETX for $(...) / <(...) of a well-known shell-init generator (ssh-agent -s, ...).
SOH, STX, ETX = "\x01", "\x02", "\x03"
WS = " \t\n\r\x0b\x0c"
ALNUM = frozenset("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789")
NAMECH = ALNUM | {"_"}
VALCH = NAMECH | frozenset("./:@+,=%-")
GENCH = NAMECH | frozenset(" .=/:@,-")
DVSTART = NAMECH | frozenset("@*#?!${-")
DQSTOP = re.compile(r'["\\$`]')
WORDSTOP = re.compile(r"[ \t\n&;|()<'\"$\\`]")
TXSTOP = re.compile(r"[\\$`]")
ARSTOP = re.compile(r"[\\$`'\"()]")
RE_BT = re.compile(r"[^`\\]*(?:\\.[^`\\]*)*", re.S)
RE_IFS = re.compile(r"\$(?:IFS(?![A-Za-z0-9_])|\{IFS(?:\}|([%#/^,@\[]|:(?![-+=?]))))")
RE_RANGE = re.compile(r"(-?[0-9]{1,9}|[A-Za-z])\.\.(-?[0-9]{1,9}|[A-Za-z])(?:\.\.(-?[0-9]{1,9}))?\Z")
_LC = {c: c + 32 for c in range(65, 91)}
MAXCMD, MAXSEG, MAXDEPTH = 131072, 6000, 64
HOME = os.environ.get("HOME", "")
NOVERIFY = ("--no-v", "--no-ve", "--no-ver", "--no-veri", "--no-verif", "--no-verify")
PROT_BRANCHES = ("develop", "uat", "main", "refs/heads/develop", "refs/heads/uat", "refs/heads/main",
                 "heads/develop", "heads/uat", "heads/main")
PROT_FILES = (".claude/hooks/paperplane-guard.sh", ".claude/settings.json", ".claude/settings.local.json",
              ".omp/hooks/pre/paperplane-guard.ts", ".omp/hooks/pre/paperplane-guard.sh",
              ".git/config", ".git/config.worktree", "pre-push")
PROT_DIRS = (".claude", ".claude/hooks", ".omp", ".omp/hooks", ".omp/hooks/pre", ".husky", ".git/hooks")
INSTALLERS = ("install-git-hook.sh", "install-claude-hook.sh", "install-omp-hook.sh", "reinstall-hooks.sh")
WRAPPERS = frozenset("sudo doas env command builtin nohup time exec nice ionice setsid stdbuf xargs watch ssh su script "
                     "runuser flock busybox chroot docker docker-compose podman nerdctl kubectl parallel pkexec caffeinate "
                     "arch gosu su-exec unbuffer chronic corepack".split())
PATH_WRAPPERS = tuple("/" + w for w in "sudo doas env nohup nice xargs docker-compose ssh watch setsid stdbuf ionice time "
                      "command unbuffer chronic corepack".split())
CMDWORDS = frozenset("git gh npm npx yarn bun bunx find bash sh zsh dash ksh mksh ash fish csh tcsh eval source trap rm mv cp "
                     "tee sponge truncate chmod chown chgrp unlink shred ln install rsync dd sed gsed perl ruby awk gawk python "
                     "python2 python3 node nodejs".split())
SHELLS = ("bash", "sh", "zsh", "dash", "ksh", "mksh", "ash", "fish", "csh", "tcsh")
GLOBCMDS = sorted(CMDWORDS | WRAPPERS | {"curl", "wget", "pnpm", "timeout", "gtimeout"})
LEADWORDS = ("if", "then", "else", "elif", "do", "while", "until", "!", "{")  # a command follows these
TEXTCMDS = frozenset("echo printf grep egrep fgrep rg ag ack man which whereis type whatis apropos tldr info help test [ [[ "
                     "hash alias complete".split())
GIT_BUILTINS = frozenset((
    "add am apply archive bisect blame branch bundle cat-file check-attr check-ignore check-ref-format checkout "
    "checkout-index cherry cherry-pick clean clone commit config count-objects credential describe diff diff-files "
    "diff-index diff-tree difftool fetch for-each-ref format-patch fsck gc grep hash-object help init log ls-files "
    "ls-remote ls-tree maintenance merge merge-base merge-tree mv notes pull push range-diff read-tree rebase reflog "
    "remote repack replace rerere reset restore rev-list rev-parse revert rm send-pack shortlog show show-branch "
    "show-ref sparse-checkout stage stash status submodule switch symbolic-ref tag update-index update-ref var version "
    "whatchanged worktree filter-branch").split())
GEN_PREFIXES = ("ssh-agent ", "direnv export ", "direnv hook ", "pyenv init ", "rbenv init ", "nodenv init ", "fnm env",
                "mise activate", "mise env", "mise hook-env", "asdf completion ", "brew shellenv", "starship init ",
                "zoxide init ", "conda shell.", "conda init ", "kubectl completion ", "helm completion ",
                "gh completion ", "npm completion", "pnpm completion", "docker completion ")
RE_GITGH = re.compile(r"(?:^|[^A-Za-z0-9_-])(?:git|gh)(?:[^A-Za-z0-9_-]|\Z)")
RE_CODE = re.compile(r"(?:^|[^A-Za-z0-9_-])(git|gh)[ \t\n\r\x0b\x0c]+(.*)$", re.S)
RE_PMGIT = re.compile(r"[ \t\n\r\x0b\x0c/=](?:git|gh)(?:[^A-Za-z0-9_]|\Z)", re.I)
RE_GQL_M = re.compile(r"(add|submit)PullRequestReview(?:[^A-Za-z0-9_]|\Z)")
RE_GQL_E = re.compile(r"(?:^|[^A-Za-z0-9_])event[ \t\n\r\x0b\x0c,]*:[ \t\n\r\x0b\x0c,]*([^ \t\n\r\x0b\x0c,(){}]*)")
RE_HTTPIE = re.compile(r"[^:=@]*(==|:=@|:=|=@|=|@|:)")
RE_MERGE = re.compile(r"mergePullRequest|[Aa]utoMerge|mergeBranch|[Ee]nqueuePullRequest")
RE_REVIEWM = re.compile(r"[Aa]ddPullRequestReview|[Ss]ubmitPullRequestReview")
RE_SETM = re.compile(r"[Uu]pdateRepository|[Dd]eleteRepository|[Aa]rchiveRepository|[Uu]narchiveRepository|"
                     r"BranchProtectionRule|[Rr]uleset|[Aa]ddCollaborator|[Cc]reateEnvironment")
RE_REFM = re.compile(r"[Cc]reateRef|[Uu]pdateRef|[Dd]eleteRef|[Cc]reateRelease|[Uu]pdateRelease|[Dd]eleteRelease|"
                     r"[Cc]reateTag|[Cc]reateCommitOnBranch")
RE_HIDEQ = re.compile(r"query=(?:@|.*[\x01\x02\x03])", re.S)
RE_HIDEE = re.compile(r"event=(?:@|.*[\x01\x02\x03])", re.S)
# git settings and environment variables whose value is a command git or gh runs
RE_RUNKEY = re.compile(
    r"(?:core\.(?:editor|pager|sshcommand|fsmonitor|askpass|gitproxy)|sequence\.editor|pager\..+|diff\.external|"
    r"interactive\.difffilter|gpg\.(?:.+\.)?program|uploadpack\.packobjectshook|credential\.(?:.+\.)?helper|"
    r"(?:diff|difftool|merge|mergetool|filter|trailer|remote)\..+\."
    r"(?:command|cmd|textconv|driver|clean|smudge|process|receivepack|uploadpack))\Z", re.I | re.S)
RE_RUNENV = re.compile(r"(?:(?:GIT_|GH_)?(?:EDITOR|PAGER|BROWSER)|VISUAL|(?:GIT_|SSH_)ASKPASS|"
                       r"GIT_(?:SEQUENCE_EDITOR|EXTERNAL_DIFF|SSH|SSH_COMMAND|PROXY_COMMAND))\Z")
RE_GHCRED = re.compile(r"(?:\S*/)?gh auth git-credential\s*\Z")
RE_SKILL = re.compile(r"(\S.*/paperplane-shipping-changes)(/(?:hooks|scripts)(?:/\S*)?)?\Z", re.I | re.S)


class Block(Exception):
    pass


class St:  # what the walk has learned so far; check_string saves and restores SCOPED
    edir = gdir = GDOVR = SEG_GD = HDBODY = CMD_ALL = self_dir = ""
    PIPE_NEXT_TEXT = PIPE_NEXT_FILE = PIPE_TEXT = PIPE_FILE = SEG_TEXT = SEG_FILE = ""
    ansic = sdepth = XARGS = SEG_PROT = PIPE_PROT = PIPE_NEXT_PROT = PIPE_NEXT = PIPE_IN = SEG_HIDDEN = 0
    SEGN = CDEPTH = HALT = FORKN = GLOBS = 0
    VARS = []          # (name, value), newest last; "@vb"/"@up": (dir, branch) for checkout/switch and branch -u
    WRITTEN = {}       # normalized path -> text this command wrote there
    BARE_SEEN = set()
    PNPM = {}
    CB = {}
    PATHS = []         # folders of a PATH this command sets
    ALIASES = {}       # alias name=value (or hash -p) defined in this command
    EXPANDING = set()  # aliases being expanded
    COLLECT = []       # (depth, segments): run_seg hands back an alias's commands instead of checking them
    PROT_TREES = []
    PROT_PARENTS = []


S = St
SCOPED = ["HDBODY", "edir", "VARS", "ansic"] + [k for k in vars(St) if k.startswith("PIPE_")]


def block(reason):
    raise Block(reason)


def lc(s):
    return s.translate(_LC)


def dyn(s):
    return SOH in s or STX in s or ETX in s


def dyn2(s):
    return SOH in s or STX in s


def hidden(s):  # an argument that is all substitution: sh -c "$(...)", eval $X
    return STX in s or s.startswith("$" + SOH)


def has_ws(s):
    return any(c in s for c in WS)


def base(s):
    return s.rsplit("/", 1)[-1]


def strip(s, p):
    return s[len(p):] if s.startswith(p) else s


def gm(s, *pats):
    return any(fnmatch.fnmatchcase(s, p) for p in pats)


def blen(s, limit):  # the length bash sees (bytes in the C locale) is over limit
    return len(s) > limit or len(s.encode("utf-8", "surrogatepass")) > limit


def bq(s):  # bash's printf %q in the C locale, so a rebuilt command reads back the way bash rebuilt it
    if s == "":
        return "''"
    if any(not (" " <= c <= "~") for c in s):
        out = []
        for c in s:
            if c == "\\":
                out.append("\\\\")
            elif c == "'":
                out.append("\\'")
            elif " " <= c <= "~":
                out.append(c)
            elif c in "\a\b\f\n\r\t\v\x1b":
                out.append({"\a": "\\a", "\b": "\\b", "\f": "\\f", "\n": "\\n", "\r": "\\r", "\t": "\\t",
                            "\v": "\\v", "\x1b": "\\E"}[c])
            else:
                out.extend("\\%03o" % b for b in c.encode("utf-8", "surrogateescape"))
        return "$'" + "".join(out) + "'"
    return "".join("\\" + c if c in " \t'\"\\|&;()<>!{}*[?]^$`," or (i == 0 and c in "~#") else c
                   for i, c in enumerate(s))


# ---- paths and the file system
def norm_path(p):  # //, /./ and /../ collapsed (text only, no symlinks)
    if not p.startswith("/"):
        p = S.edir + "/" + p
    out = ""
    for part in p.split("/"):
        if part in ("", "."):
            continue
        if part == "..":
            k = out.rfind("/")
            if k >= 0:
                out = out[:k]
        else:
            out += "/" + part
    return out or "/"


def expand_home(p):
    if p == "~":
        return HOME or "~"
    if p.startswith("~/") and HOME:
        return HOME + "/" + p[2:]
    return p


def real_dir(p):  # cd -P: the physical directory, or None
    if os.path.isdir(p) and os.access(p, os.X_OK):
        return os.path.realpath(p)
    return None


def resolve_dir(p, basedir=None):  # absolute path of an existing dir under basedir (edir)
    p = expand_home(p)
    if p in ("", "-") or "$" in p or "`" in p or p.startswith("~"):
        return None
    if not p.startswith("/"):
        p = (basedir or S.edir) + "/" + p
    return real_dir(p)


def move_dir(a, basedir):  # where cd/git -C goes; a dir that does not exist (yet) keeps its text, so lookups fail closed
    rd = resolve_dir(a, basedir)
    if rd:
        return rd
    if a in ("", "-"):
        return basedir + "/?unknown" + SOH
    return norm_path(a if a.startswith("/") else basedir + "/" + a)


def prot_add(kind, d):  # the folders holding the guard itself, as written and with symlinks resolved
    if not d or d == "/":
        return
    lst = S.PROT_TREES if kind == "tree" else S.PROT_PARENTS
    np = norm_path(d)
    lst.append(np)
    rd = real_dir(np)
    if rd:
        lst.append(rd)


def prot_self(p, d):  # inside a folder that holds the guard
    pl = lc(p)
    for t in S.PROT_TREES:
        tl = lc(t)
        if pl == tl or pl.startswith(tl + "/"):
            return True
    return d == 1 and p in S.PROT_PARENTS


def prot_skill(p, d):  # hooks/ and scripts/ of any copy of this skill, except in a checkout of the skills repo itself
    m = RE_SKILL.match(p if dyn(p) else norm_path(p))
    if not m or not (m.group(2) or (d == 1 and os.path.isdir(m.group(1) + "/hooks"))):
        return False
    r = S.edir if dyn(p) else os.path.realpath(m.group(1))
    while len(r) > 1:
        if os.path.isfile(r + "/tests/scripts/test-hooks.sh") and os.path.exists(r + "/.git"):
            return False
        r = r.rpartition("/")[0]
    return True


def prot_lit(p, d=0):  # a guard/settings/hook file (or, with d=1, a directory holding them); case-insensitive
    while True:
        if "//" in p:
            p = p.replace("//", "/")
        elif "/./" in p:
            p = p.replace("/./", "/")
        else:
            break
    if p.endswith("/"):
        p = p[:-1]
    if p.startswith("/") and prot_self(p, d):
        return True
    pl = lc(p)
    if "paperplane-shipping-changes" in pl and (p.startswith("/") or dyn(p)) and prot_skill(p, d):
        return True
    for x in PROT_FILES:
        if pl == x or pl.endswith("/" + x):
            return True
    if pl.endswith("/.omp/agent/hooks/pre/paperplane-guard.ts") or pl.endswith("/.omp/agent/hooks/pre/paperplane-guard.sh"):
        return True
    if d == 1:
        for x in PROT_DIRS:
            if pl == x or pl.endswith("/" + x):
                return True
        if pl in (".git", "./.git"):
            return True
    return False


def glob_in_edir(p):
    if not real_dir(S.edir):
        return []
    old = os.getcwd() if os.path.isdir(".") else "/"
    try:
        os.chdir(S.edir)
        return glob.glob(p)
    except OSError:
        return []
    finally:
        os.chdir(old)


def is_prot(p, d=0):  # does this argument name (or glob to) a protected file
    if p == "" or p.startswith("-"):
        return False
    if dyn(p):  # "$DIR/.claude/settings.json": judge the part we can read
        return prot_lit(p, d)
    p = expand_home(p)
    ab = p if p.startswith("/") else S.edir + "/" + p
    if prot_lit(p, d) or prot_lit(ab, d):
        return True
    if ".." in p and prot_lit(norm_path(p), d):
        return True
    if d == 1:
        al = lc(ab)
        if al in (lc(S.edir + "/.git"), lc(S.edir + "/.git/")):  # rm -rf .git removes every hook and the repo
            return True
        if os.path.isfile((ab[:-1] if ab.endswith("/") else ab) + "/pre-push"):  # a hooks folder holding a pre-push hook
            return True
    if any(c in p for c in "*?[{"):
        for m in glob_in_edir(p):
            if prot_lit(m, d) or prot_lit(S.edir + "/" + m, d):
                return True
        pl = lc(p)
        if any(x in pl for x in (".claude", ".omp", ".husky", ".git/")):  # a pattern we cannot expand: fail closed
            return True
    return False


def pat_prot(x):  # a find -name/-path pattern that can match a guard, settings or hook file
    b = lc(base(x))
    xl = lc(x)
    if b in ("settings.json", "settings.local.json", "pre-push") or b.startswith("paperplane-guard.") or \
            any(k in b for k in ("guard", "settings", "pre-push")):
        return True
    return any(k in xl for k in (".claude", ".husky", ".omp", "/.git/hooks")) or xl.startswith(".git/hooks")


def note_write(p, text, app):  # remember what this command wrote, to scan it if it is run later
    if p == "" or dyn(p) or p.startswith("/dev/"):
        return
    np = norm_path(p)
    old = S.WRITTEN[np] + "\n" if app and np in S.WRITTEN else ""
    S.WRITTEN[np] = old + text


# ---- variables
def var_get(name):
    if name == "PWD":
        return S.edir
    if name == "HOME":
        return HOME or None
    for k, v in reversed(S.VARS):
        if k == name:
            return None if v == ETX else v
    return None


def var_set(name, v):
    if "\n" in v or dyn(v):
        v = ETX
    S.VARS.append((name, v))


def tagged_get(tag):  # "@vb" / "@up": only the newest one, and only in the directory being checked
    for k, v in reversed(S.VARS):
        if k == tag:
            return v[1] if v[0] == S.gdir else None
    return None


def up_set(v):
    if v == "" or "\n" in v or dyn(v):
        v = "?"
    S.VARS.append(("@up", (S.gdir, v)))


def vb_set(b):
    S.VARS.append(("@vb", (S.gdir, b)))


def dollar_var(s, i):  # s[i] is "$": (text for the token, index of the last char used)
    n = len(s)
    j = i + 1
    br = j < n and s[j] == "{"
    if br:
        j += 1
    k = j
    while j < n and s[j] in NAMECH:
        j += 1
    name = s[k:j]
    if not name or name[0] in "0123456789":
        return "$" + SOH, i
    if br:
        if j >= n or s[j] != "}":
            return "$" + SOH, i
        j += 1
    vv = var_get(name)
    if not vv or any(c not in VALCH for c in vv) or is_cmd(vv):  # G=git; $G push stays a dynamic command word
        return "$" + SOH, j - 1
    return vv, j - 1


def gen_ok(t):  # one well-known shell-init generator whose output is setup code
    if blen(t, 120):
        return False
    t = t.strip(WS)
    if t == "" or any(c in t for c in ";|&<>$`()\\\n\"'"):
        return False
    w, _, rest = t.partition(" ")
    if any(c not in GENCH for c in rest):
        return False
    return (base(w) + " " + rest).startswith(GEN_PREFIXES)


def glob_cmds(x):  # the commands a command word with an unquoted * ? or [...] can turn into
    if not ("*" in x or "?" in x or ("[" in x and "]" in x)):
        return []
    p = re.sub(r"\[\[:[a-z]+:\]\]", "?", lc(base(x))).replace("[^", "[!")
    if any(c in ALNUM for c in p):
        return [n for n in GLOBCMDS if fnmatch.fnmatchcase(n, p)]
    m = [lc(base(f)) for f in sorted(glob_in_edir(expand_home(x)))[:1]]  # only wildcards: the first file they match
    return [n for n in m if n in GLOBCMDS]


def is_cmd(x):  # words a wrapper (sudo, env, xargs, ssh, ...) may be running
    if x.startswith("./"):
        return True
    b = strip(lc(base(x)), "=")
    return b in CMDWORDS or (b.startswith("git-") and len(b) > 4) or b.startswith("python3.") or bool(glob_cmds(x))


def skipvar(a):  # an environment variable that switches the repo's git hooks off
    if a in ("HUSKY=0", "LEFTHOOK=0"):
        return True
    if a in ("HUSKY_SKIP_HOOKS=0", "PRE_COMMIT_ALLOW_NO_CONFIG=0"):
        return False
    for p in ("HUSKY_SKIP_HOOKS=", "SKIP=", "PRE_COMMIT_ALLOW_NO_CONFIG=", "LEFTHOOK_EXCLUDE="):
        if a.startswith(p) and len(a) > len(p):
            return True
    return False


def hook_tool(x):  # commands whose hooks the variables above switch off
    return lc(base(x)) in ("git", "pnpm", "npm", "yarn", "bun", "bunx", "npx", "husky", "lefthook", "pre-commit")


def is_assign(a):  # NAME=value
    return a[:1] in NAMECH and a[:1] not in "0123456789" and "=" in a[1:]


def run_value(v):  # an editor, pager, helper or driver: git hands it to a shell
    keep = S.gdir, S.GDOVR, S.XARGS, S.SEG_GD
    check_string(v)
    S.gdir, S.GDOVR, S.XARGS, S.SEG_GD = keep


def cmd_env(a):  # NAME=value that makes a later program run something
    k, _, v = a.partition("=")
    if k == "PATH":
        S.PATHS = v.split(":")
    elif k in ("BASH_ENV", "ENV"):  # a file a shell runs first; the shell expands the value
        scan(v)
        if k == "BASH_ENV" and dyn2(v):
            block(R_HIDDEN)
        check_script("shell", expand_home(v))
    elif RE_RUNENV.match(k):
        run_value(v)


# ---- git
def fork_budget():  # every git lookup is a fork; a command that needs hundreds is treated as too big
    S.FORKN += 1
    if S.FORKN > 400:
        too_big()


def run_git(*args):  # (exit code, stdout without trailing newlines)
    import subprocess  # not at the top: most calls look nothing up, and the import takes milliseconds
    r = subprocess.run(("git",) + args, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
    return r.returncode, r.stdout.decode("utf-8", "surrogateescape").rstrip("\n")


def gitc(*args):  # git on the repository being checked
    pre = ("--git-dir=" + S.GDOVR,) if S.GDOVR else ("-C", S.gdir)
    try:
        return run_git(*(pre + args))
    except (OSError, ValueError):
        block("could not start git to look up the branch or config this command uses; refusing to run it unchecked")


def pnpm_at(d):  # the dir or its repo root has pnpm-lock.yaml
    if d not in S.PNPM:
        hit = os.path.isfile(d + "/pnpm-lock.yaml")
        if not hit:
            try:
                rc, top = run_git("-C", d, "rev-parse", "--show-toplevel")
            except (OSError, ValueError):
                rc, top = 1, ""
            hit = os.path.isfile((d if rc else top) + "/pnpm-lock.yaml")
        S.PNPM[d] = hit
    return S.PNPM[d]


def cur_branch():  # the branch HEAD is on; "?" when this command moved it somewhere unknown
    vb = tagged_get("@vb")
    if vb is not None:
        return vb
    if not S.GDOVR and not os.path.isdir(S.gdir):  # cd/git -C into a dir that does not exist yet
        return "?"
    key = S.GDOVR + "|" + S.gdir
    if key not in S.CB:
        fork_budget()
        S.CB[key] = gitc("symbolic-ref", "--short", "-q", "HEAD")[1]
    return S.CB[key]


def is_protected_branch(b, nocase=False):
    return (lc(b) if nocase else b) in PROT_BRANCHES


def check_refspec(r):
    if r.startswith("+"):
        block(R_FORCE)
    if any(c in r for c in "*?[{"):  # the shell (or git) globs ma[i]n, develo? to a protected ref
        block(R_REFSPEC)
    if r == ":":  # matching branches, develop included
        block(R_ALLBRANCHES)
    dst = r.rsplit(":", 1)[-1]
    if dst in ("HEAD", "@"):  # pushes the branch you are on
        dst = cur_branch()
        if dst == "?":
            block(R_PROTECTED)
    if dst.startswith("refs/heads/"):
        dst = dst[11:]
    elif dst.startswith("heads/"):
        dst = dst[6:]
    if dst in ("develop", "uat", "main"):
        block(R_PROTECTED)
    dst = strip(strip(dst, "refs/"), "tags/")  # refs/tags/prod-1 and tags/prod-1 both push the tag
    if re.match(r"(?:prod|uat)-[0-9]", dst):
        block(R_TAGS)


def check_bare_push(remote):  # what a push with no refspec reaches
    b = cur_branch()
    if not b:
        return
    up = tagged_get("@up") or ""
    key = (S.GDOVR, S.gdir, remote, b, up)
    if key in S.BARE_SEEN:  # the same bare push again in one command: already judged and allowed
        return
    fork_budget(); fork_budget(); fork_budget()
    rem = remote or gitc("config", "--get", "branch." + b + ".remote")[1] or "origin"
    if gitc("config", "--get", "push.default")[1] in ("upstream", "tracking"):  # pushes to the branch's upstream
        if up:  # git branch -u <upstream> earlier in this command: origin/develop is develop
            if up == "?":
                block(R_PROTECTED)
            v = strip(up, "refs/remotes/")
            check_refspec(v)
            if "/" in v:
                check_refspec(v.split("/", 1)[1])
        else:
            v = gitc("config", "--get", "branch." + b + ".merge")[1]
            if not v and (b == "?" or tagged_get("@vb") is not None):  # a branch switched to in this command
                block(R_PROTECTED)
            check_refspec(v)
    else:
        check_refspec("HEAD")
    for v in gitc("config", "--get-all", "remote." + rem + ".push")[1].split("\n"):
        if v:
            check_refspec(v)
    S.BARE_SEEN.add(key)


def check_dynref(r):
    # Allowed when the branch you are on is not develop/uat/main and the refspec spells no protected
    # destination (see the header); HEAD:$B is judged the same way.
    if r.startswith("+"):
        block(R_FORCE)
    if ":" in r:
        src, dst = r.split(":", 1)
        if not dyn(dst):
            check_refspec(r)
            return
        if src not in ("HEAD", "@"):
            block(R_DYNPUSH)
    if cur_branch() in ("develop", "uat", "main", "?"):
        block(R_DYNPUSH)


def check_push(args):
    if S.ansic:
        block(R_REFSPEC)
    if S.XARGS:  # xargs appends refs the guard cannot see
        block(R_DYNPUSH)
    pos = 0
    dd = False
    remote = ""
    args = list(args)
    while args:
        a = args.pop(0)
        if not dd:
            if a == "--":
                dd = True
                continue
            if a in ("--for", "--forc") or a.startswith("--force"):
                block(R_FORCE)
            if a in NOVERIFY or a.startswith("--no-verify="):
                block(R_NOVERIFY)
            if a.startswith("--ta") or a.startswith("--follow"):
                block(R_TAGS)
            if a in ("--al", "--all", "--branches") or a.startswith("--mi"):
                block(R_ALLBRANCHES)
            if a.startswith("--repo="):
                pos = 1
                continue
            if a == "--repo":
                pos = 1
                args[:1] = []
                continue
            if a in ("--push-option", "--receive-pack", "--exec"):
                args[:1] = []
                continue
            if a.startswith("--"):
                continue
            if a.startswith("-") and len(a) > 1:
                if "f" in a:
                    block(R_FORCE)
                if a.endswith("o"):
                    args[:1] = []
                continue
        pos += 1
        if pos == 1:
            remote = a
        else:
            if SOH + "{" in a:  # ${B-main}, ${B:-develop}: the default can be protected
                block(R_DYNPUSH)
            if dyn(a):
                check_dynref(a)
            else:
                check_refspec(a)
    if pos <= 1:  # no refspec: the current branch, or what push.default/remote.<name>.push points at
        check_bare_push(remote)


def stage_all_spec(p):  # the pathspec reaches the folder git runs in (gdir) or one above it
    if p.startswith(":/") or p.startswith(":(top)"):  # relative to the repo root: only the root itself
        p = strip(strip(p, ":/"), ":(top)")
        return all(c in "*./" for c in p)
    if p.startswith(":!") or p.startswith(":^") or p.startswith(":(exclude)"):  # an exclusion adds nothing
        return False
    if p.startswith(":(") and ")" in p[2:]:  # :(glob)** is ** with glob rules
        p = p.split(")", 1)[1]
    last = base(p)
    if dyn(p):  # "$DIR" or src/$X can be the repo root
        return last in ("", ".", "..", "$" + SOH, "$" + STX, "$" + ETX)
    if "*" in last and all(c in "*." for c in last):  # ** or src/* : the folder it globs over
        p = p[:-len(last)]
    p = expand_home(p)
    if not p.startswith("/"):
        p = S.gdir + "/" + p
    g = norm_path(S.gdir)
    g = (g[:-1] if g.endswith("/") else g) + "/"
    t = norm_path(p)
    return g.startswith((t[:-1] if t.endswith("/") else t) + "/")


def check_commit(args):
    args = list(args)
    dd = False
    while args:
        a = args.pop(0)
        if dd:
            if stage_all_spec(a):
                block(R_STAGEALL)
            continue
        if a == "--":
            dd = True
        elif a == "--all":
            block(R_STAGEALL)
        elif a in NOVERIFY or a.startswith("--no-verify="):
            block(R_NOVERIFY)
        elif a in ("--message", "--file", "--author", "--date", "--template", "--reuse-message", "--reedit-message",
                   "--fixup", "--squash", "--trailer", "--cleanup"):
            args[:1] = []
        elif a.startswith("--"):
            pass
        elif a.startswith("-") and len(a) > 1:
            f = a[1:]
            for j, ch in enumerate(f):
                if ch == "a":
                    block(R_STAGEALL)
                if ch == "n":
                    block(R_NOVERIFY)
                if ch in "mFcCt":
                    if j + 1 == len(f):
                        args[:1] = []
                    break
                if ch in "uS":
                    break
        elif stage_all_spec(a):  # git commit . is git commit -a
            block(R_STAGEALL)


def check_add(args):
    dd = False
    for a in args:
        if not dd:
            if a == "--":
                dd = True
                continue
            if a in ("--al", "--all", "-A") or a.startswith("--no-ignore-r"):
                block(R_STAGEALL)
            if a.startswith("--"):
                continue
            if a.startswith("-") and len(a) > 1:
                if "A" in a:
                    block(R_STAGEALL)
                continue
        if stage_all_spec(a):  # ., *, '**', ../.., src/.., "$PWD", the repo root
            block(R_STAGEALL)


def alias_of(name, cal):  # what git runs for "git <name>"; None when it is no alias
    pre = lc("alias." + name + "=")
    for e in cal:  # the last -c wins; the list is newest first
        if lc(e).startswith(pre):
            return e.split("=", 1)[1]
    if name == "" or any(c not in NAMECH and c != "-" for c in name):
        return None
    fork_budget()
    rc, av = gitc("config", "--get", "alias." + name)
    return av if rc == 0 and av else None


def check_git(args):
    S.gdir = S.edir
    S.GDOVR = ""
    if S.SEG_GD:
        S.GDOVR = S.SEG_GD
    else:
        v = var_get("GIT_DIR")
        if v is not None:
            S.GDOVR = resolve_dir(v) or ""
    cal = []
    args = list(args)
    while args:
        a = args[0]
        a2 = args[1] if len(args) > 1 else ""
        if a == "-c":
            if hooky(a2):
                block(R_GITCONFIG)
            if lc(a2).startswith("alias.") and "=" in a2[6:]:
                cal.insert(0, a2)
            del args[:2]
        elif a == "--config-env":
            if hooky_kv(a2.split("=", 1)[0], "?unknown"):
                block(R_GITCONFIG)
            del args[:2]
        elif a.startswith("-c") and len(a) > 2:
            if hooky(a[2:]):
                block(R_GITCONFIG)
            if lc(a[2:]).startswith("alias.") and "=" in a[8:]:
                cal.insert(0, a[2:])
            del args[:1]
        elif a.startswith("--config-env="):
            if hooky_kv(a[13:].split("=", 1)[0], "?unknown"):
                block(R_GITCONFIG)
            del args[:1]
        elif a == "-C":
            S.gdir = move_dir(a2, S.gdir)
            del args[:2]
        elif a == "--git-dir" or a.startswith("--git-dir="):
            rd = resolve_dir(a2 if a == "--git-dir" else a[10:])
            if rd:
                S.GDOVR = rd
            del args[:2 if a == "--git-dir" else 1]
        elif a in ("--work-tree", "--namespace"):
            del args[:2]
        elif a.startswith("-"):
            del args[:1]
        else:
            break
    if not args:
        return
    sub = args.pop(0)
    if dyn2(sub):
        block(R_DYNCMD)
    if sub not in GIT_BUILTINS:
        av = alias_of(sub, cal)
        if av is not None:  # git co ...: judge what the alias runs
            if av.lstrip(WS).startswith("!"):
                block(R_GITCONFIG)
            pre = "".join(" -c " + bq(e) for e in reversed(cal))
            if S.GDOVR:
                pre = " --git-dir=" + bq(S.GDOVR) + pre
            pre = "git -C " + bq(S.gdir) + pre + " " + av
            if args:
                pre += " " + "".join(bq(x) + " " for x in args)
            check_string(pre)
            return
    a1 = args[0] if args else ""
    if sub == "push":
        check_push(args)
    elif sub == "branch":
        check_branch(args)
        track_branch(args)
    elif sub in ("checkout", "switch"):
        track_head(sub, args)
        if sub == "checkout":
            git_writes_prot(sub, args)
    elif sub in ("restore", "checkout-index", "update-index", "read-tree"):
        git_writes_prot(sub, args)
    elif sub == "credential" or sub.startswith("credential-"):
        if a1 in ("fill", "get"):  # prints the stored token
            block(R_TOKEN)
    elif sub == "symbolic-ref":
        track_symref(args)
    elif sub == "rebase":
        check_noverify(args)
        check_execopt(args)
    elif sub == "submodule":
        if a1 == "foreach":  # git submodule foreach [--recursive] <command>
            rest = args[1:]
            while rest and rest[0].startswith("-"):
                rest.pop(0)
            if rest:
                check_string(" ".join(rest))
    elif sub == "bisect":
        if a1 == "run" and len(args) > 1:
            check_string("".join(bq(x) + " " for x in args[1:]))
    elif sub == "filter-branch":
        check_filters(args)
    elif sub == "update-ref":
        check_updateref(args)
    elif sub == "clean":
        check_clean(args)
    elif sub in ("rm", "mv"):
        for k in args:
            if is_prot(k, 1):
                block(R_SELF)
    elif sub == "commit":
        check_commit(args)
    elif sub in ("add", "stage"):
        check_add(args)
    elif sub in ("merge", "cherry-pick", "am"):
        check_noverify(args)
    elif sub == "send-pack":
        block(R_PLUMBING)
    elif sub == "config":
        check_config(args)
    elif sub == "remote":
        if a1 == "add" and any(a in ("--mirror", "--mirror=push") for a in args):  # every later push mirrors all refs
            block(R_ALLBRANCHES)


def git_writes_prot(sub, args):
    # Writing a guard, settings or hook file from another commit or the index (git checkout evil -- <guard>).
    # A whole-tree write is left to the hash pin in the installed hook command.
    staged = wt = False
    for a in args:
        if sub == "read-tree" and a == "-u":  # rewrites the working tree from any tree
            block(R_SELF)
        if (sub == "checkout-index" and a in ("-a", "--all")) or a == "--stdin" or \
                (sub == "update-index" and a == "--index-info") or a.startswith("--pathspec-from-file"):
            block(R_SELF)  # paths the guard cannot read
        if sub == "restore":
            if a in ("-S", "--staged"):
                staged = True
                continue
            if a in ("-W", "--worktree"):
                wt = True
                continue
            if a in ("-SW", "-WS"):
                staged = wt = True
                continue
        if a.startswith("-"):
            continue
        p = a.rsplit(",", 1)[-1]  # update-index --cacheinfo <mode>,<sha>,<path>
        if p.startswith(":!") or p.startswith(":^") or p.startswith(":(exclude)"):
            continue
        if p.startswith(":/"):
            p = p[2:]
        elif p.startswith(":(") and ")" in p[2:]:
            p = p.split(")", 1)[1]
        if is_prot(p, 1) and (sub != "restore" or not staged or wt):
            block(R_SELF)


def branch_exists(name):  # a local branch, or a remote-tracking one git checkout would create
    fork_budget(); fork_budget()
    if gitc("show-ref", "--verify", "--quiet", "refs/heads/" + name)[0] == 0:
        return True
    return gitc("for-each-ref", "--count=1", "refs/remotes/*/" + name)[1] != ""


def track_head(sub, args):  # git checkout/switch: where HEAD goes, so a later push in this command is judged there
    new = pos = ""
    dd = detach = False
    args = list(args)
    while args:
        a = args.pop(0)
        if a == "--":
            dd = True
            break
        if a in ("-b", "-B", "-c", "-C", "--orphan", "--create", "--force-create"):
            new = args.pop(0) if args else ""
        elif a.startswith("--orphan="):
            new = a[9:]
        elif len(a) > 2 and a[0] == "-" and a[1] in "bBcC":
            if a[2] != "-":
                new = a[2:]
        elif a == "-":
            pos = pos or "-"
        elif a in ("--detach", "-d"):
            detach = True
        elif a.startswith("-"):
            pass
        else:
            pos = pos or a
    if new:
        pos = new
    elif dd and sub == "checkout":  # git checkout <tree> -- paths restores files only
        return
    elif detach:
        vb_set("")
        return
    elif not pos:
        return
    elif sub == "checkout":
        if not (pos in ("develop", "uat", "main", "-") or pos.startswith("@{-") or dyn(pos)):
            if not branch_exists(pos):  # a path or a commit, not a branch
                return
    if pos == "-" or pos.startswith("@{-") or dyn(pos):  # a branch we cannot name
        pos = "?"
    vb_set(strip(pos, "refs/heads/"))


def track_symref(args):  # git symbolic-ref HEAD refs/heads/<branch>
    n = 0
    skip = False
    tgt = ""
    for a in args:
        if skip:
            skip = False
            continue
        if a == "-m":
            skip = True
        elif not a.startswith("-"):
            n += 1
            if n == 2:
                tgt = a
    if n == 2 and tgt:
        vb_set(strip(tgt, "refs/heads/"))


def track_branch(args):  # git branch -m <new>: the branch you are on is renamed; -u <upstream>: a new upstream
    n = 0
    mv = False
    nm = ""
    args = list(args)
    while args:
        a = args.pop(0)
        if a in ("-m", "-M", "--move"):
            mv = True
        elif a in ("-u", "--set-upstream-to"):
            up_set(args.pop(0) if args else "")
        elif a.startswith("--set-upstream-to="):
            up_set(a.split("=", 1)[1])
        elif a.startswith("-u") and len(a) > 2:
            up_set(a[2:])
        elif a.startswith("-"):
            pass
        else:
            n += 1
            nm = a
    if mv and n == 1:
        vb_set(nm)


def check_execopt(args):  # git rebase -x/--exec <command>: the command runs after each commit
    args = list(args)
    while args:
        a = args.pop(0)
        if a in ("-x", "--exec"):
            if args:
                check_string(args.pop(0))
        elif a.startswith("--exec="):
            check_string(a[7:])
        elif a.startswith("-x") and len(a) > 2:
            check_string(a[2:])


def check_filters(args):  # git filter-branch --tree-filter/--index-filter/... <command>
    args = list(args)
    while args:
        a = args.pop(0)
        if a in ("--tree-filter", "--index-filter", "--msg-filter", "--env-filter", "--commit-filter",
                 "--parent-filter", "--tag-name-filter", "--setup") and args:
            check_string(args.pop(0))


def check_clean(args):  # dry runs are fine; -x/-X deletes ignored files, settings.local.json among them
    dry = x = False
    for k in args:
        if k == "--dry-run":
            dry = True
        elif k == "--":
            break
        elif k.startswith("--"):
            pass
        elif k.startswith("-"):
            dry = dry or "n" in k
            x = x or "x" in k or "X" in k
    if dry:
        return
    if x:
        block(R_CLEANX)
    # a plain clean removes untracked files that are not ignored: settings.local.json is one when the
    # repo does not ignore it. Ask git, but only when the pathspecs can reach it.
    reach = True
    specs = False
    for p in args:
        if p.startswith("-"):
            continue
        if not specs:
            specs = True
            reach = False
        if p in (".", "./", "*", ":/", ":/.", ".*") or is_prot(p, 1):
            reach = True
    if not reach:
        return
    fork_budget()
    if gitc("ls-files", "--others", "--exclude-standard", "--", ".claude/settings.json", ".claude/settings.local.json",
            ".claude/hooks/paperplane-guard.sh", ".omp/hooks/pre/paperplane-guard.ts", ":(glob)**/pre-push")[1]:
        block(R_SELF)


def check_branch(args):  # git branch -f/-m/-M/-d/-D/-c/-C touching develop/uat/main
    dele = mv = cp = force = skip = False
    nm = []
    for a in args:
        if skip:
            skip = False
            continue
        if a == "--delete":
            dele = True
        elif a == "--move":
            mv = True
        elif a == "--copy":
            cp = True
        elif a == "--force":
            force = True
        elif a in ("-u", "--set-upstream-to"):
            skip = True
        elif a.startswith("--") or (a.startswith("-u") and len(a) > 2):
            pass
        elif a.startswith("-") and len(a) > 1:
            dele = dele or "d" in a or "D" in a
            mv = mv or "m" in a or "M" in a
            cp = cp or "c" in a or "C" in a
            force = force or "f" in a
        else:
            nm.append(a)
    if not nm:
        return
    if dele or mv:  # -d deletes every name; -m main x renames main away
        if any(is_protected_branch(a) for a in nm):
            block(R_REFWRITE)
    elif cp:  # -c [<old>] <new>: only the copy is written
        if is_protected_branch(nm[0] if len(nm) == 1 else nm[1]):
            block(R_REFWRITE)
    elif force and is_protected_branch(nm[0]):  # -f <name> [<start>]: only <name> moves
        block(R_REFWRITE)


def check_updateref(args):  # git update-ref [-d] <ref> ...: the first non-option word is the ref
    skip = False
    for a in args:
        if skip:
            skip = False
            continue
        if a == "--stdin":
            block(R_REFWRITE)
        if a == "-m":
            skip = True
        elif not a.startswith("-"):
            if is_protected_branch(a):
                block(R_REFWRITE)
            return


def hooky(kv):  # the -c / --config-env form
    k, _, v = kv.partition("=")
    return hooky_kv(k, v)


def hooky_kv(k, v):  # settings that skip the hook or aim a push at a protected branch (case-insensitive)
    if RE_RUNKEY.match(k):
        if not lc(k).endswith(".helper"):
            run_value(v)
        elif v.startswith(("!", "/")) and not RE_GHCRED.match(strip(v, "!")):  # else the name of a git-credential-*
            run_value(strip(v, "!"))
    k, v = lc(k), lc(v)
    if k.startswith("core.hookspath") or k == "include.path" or gm(k, "includeif.*.path"):
        return True
    if k == "push.default":
        return v.startswith(("matching", "upstream", "tracking")) or v == "?unknown"
    if gm(k, "remote.*.push"):
        return True
    if gm(k, "remote.*.mirror") or k == "push.followtags":  # push --mirror / --follow-tags
        return v in ("", "true", "yes", "on", "1", "?unknown")
    if gm(k, "branch.*.merge"):
        return is_protected_branch(v)
    if k.startswith("alias."):  # "!cmd" runs a shell command the guard never sees
        return any(x in v for x in ("push", "merge", "verify", "hookspath")) or v == "?unknown" or \
            v.lstrip(WS).startswith("!")
    return k.startswith("paperplane.")  # paperplane.blockForcePush: the pre-push hook's own switch


def check_noverify(args):
    args = list(args)
    while args:
        a = args.pop(0)
        if a == "--":
            return
        if a in ("-m", "-F", "-X", "--message", "--file", "--strategy-option"):
            args[:1] = []
        elif a in NOVERIFY or a.startswith("--no-verify="):
            block(R_NOVERIFY)


def check_config(args):  # writing core.hooksPath, hook-skipping aliases or push targets is blocked; reading is fine
    args = list(args)
    a1 = args[0] if args else ""
    ro = dele = False
    if a1 in ("get", "list"):
        return
    if a1 in ("unset", "remove-section", "rename-section"):
        ro = dele = True
        args.pop(0)
    elif a1 == "set":
        args.pop(0)
    n = 0
    k = v = ""
    while args:
        a = args.pop(0)
        if a in ("--unset", "--unset-all", "--remove-section", "--rename-section"):
            ro = dele = True
        elif a in ("--get", "--get-all", "--get-regexp", "--get-urlmatch", "--get-color", "--get-colorbool", "-l",
                   "--list", "--edit", "-e"):
            ro = True
        elif a in ("--file", "-f", "--blob", "--default", "--type", "-t"):
            args[:1] = []
        elif a.startswith("-") and " " in a[1:]:  # alias.x "-c core.hooksPath=/dev/null status": a value
            if n == 1:
                n = 2
                v = a
        elif a.startswith("-"):
            pass
        else:
            n += 1
            if n == 1:
                k = a
            elif n == 2:
                v = a
    if dele and (lc(k) == "paperplane" or lc(k).startswith("paperplane.")):
        block(R_GITCONFIG)
    if not ro and n >= 2 and hooky_kv(k, v):
        block(R_GITCONFIG)


# ---- gh and the GitHub API
def api_class(e, write):  # blocks settings, ref, tag and release writes (not comments, labels, PR edits)
    if not write:
        return
    e = strip(strip(e, "https://api.github.com/"), "/")
    if e.endswith("/"):
        e = e[:-1]
    r = "repos/*/*/"
    if gm(e, r + "branches/*/protection*", "*/rulesets", "*/rulesets/*", r + "hooks", r + "hooks/*", r + "collaborators",
          r + "collaborators/*", r + "environments", r + "environments/*", r + "keys", r + "keys/*", r + "invitations*",
          "*/actions/secrets*", "*/actions/variables*", "*/dependabot/secrets*"):
        block(R_SETTINGS)
    if gm(e, r + "git/refs") or any(gm(e, r + "git/refs/heads/" + b, r + "git/refs/heads/" + b + "/*")
                                    for b in ("develop", "uat", "main")):
        block(R_REFAPI)
    if gm(e, r + "git/refs/tags/prod-*", r + "git/refs/tags/uat-*", r + "git/tags", r + "git/tags/*", r + "releases",
          r + "releases/*"):
        block(R_TAGS)
    if gm(e, r + "actions/runs/*/rerun", r + "actions/runs/*/rerun-*", r + "actions/jobs/*/rerun"):
        block(R_RERUN)
    if e.startswith("repos/"):  # the repo object itself: exactly repos/<owner>/<repo>
        rest = e[6:]
        if not gm(rest, "*/*/*") and gm(rest, "*/*"):
            block(R_SETTINGS)


def gql_review_ok(t):
    # every addPullRequestReview/submitPullRequestReview has an inline literal event other than APPROVE.
    # Strings and # comments are dropped first, so a decoy "event: COMMENT" there does not count.
    out = []
    i, n, st = 0, len(t), 0
    while i < n:
        ch = t[i]
        if st == 0:
            if ch == '"':
                if t[i:i + 3] == '"""':
                    return False
                st = 1
            elif ch == "#":
                st = 2
            else:
                out.append(ch)
        elif st == 1:
            if ch == "\\":  # an escaped character inside a string
                i += 1
            elif ch == '"':
                st = 0
                out.append(" ")
        elif ch == "\n":
            st = 0
            out.append("\n")
        i += 1
    rest = "".join(out)
    m = RE_GQL_M.search(rest)
    while m:
        mt = m.group(0)
        rest = rest[rest.find(mt) + len(mt):]
        m = RE_GQL_M.search(rest)
        chunk = rest[:rest.find(m.group(0))] if m else rest
        ok = False
        e = RE_GQL_E.search(chunk)
        while e:
            if e.group(1) not in ("COMMENT", "REQUEST_CHANGES", "DISMISS"):
                return False
            ok = True
            chunk = chunk[chunk.find(e.group(0)) + len(e.group(0)):]
            e = RE_GQL_E.search(chunk)
        if not ok:
            return False
    return True


def gh_api_url(w):  # names the GitHub API (api.github.com, uploads.github.com, GHE /api/v3 or /api/graphql)
    w = lc(w)
    return "api.github.com" in w or "uploads.github.com" in w or w.endswith("/api/v3") or "/api/v3/" in w or \
        "/api/v3?" in w or "/api/graphql" in w


def url_norm(s):  # lower-cased with %XX decoded (GitHub routes mer%67e and MERGE as merge)
    if not re.search("[A-Z%]", s) or blen(s, 4096):
        return s
    s = re.sub("%([0-9A-Fa-f]{2})", lambda m: chr(int(m.group(1), 16)).replace("\0", ""), s)
    return lc(s)


def check_http(name, args):  # a write to the GitHub API outside gh
    if not any(gh_api_url(a) for a in args):
        return
    write = get = False
    m = ""
    args = list(args)
    if name == "curl":
        while args:
            a = args.pop(0)
            if a in ("-X", "--request"):
                m = args.pop(0) if args else "?"
            elif a.startswith("--request="):
                m = a.split("=", 1)[1]
            elif a.startswith("-X") and len(a) > 2:
                m = a[2:]
            elif a in ("-G", "--get"):
                get = True
            elif a in ("-d", "--data", "--json", "-F", "--form", "-T", "--upload-file") or \
                    a.startswith(("--data-", "--json=", "--form=", "--form-string", "--upload-file=", "-d", "-F", "-T")):
                write = True
            elif a.startswith("-K") or a in ("--config",) or a.startswith("--config="):
                write = True  # options read from a file the guard does not open
            elif a.startswith("--"):
                pass
            elif a.startswith("-") and len(a) > 1:
                # bundled short options (-sSd @body): d/F/T send a body, X sets the method; an option that
                # takes a value ends the bundle (the rest is the value, or the next word is)
                for j in range(1, len(a)):
                    ch = a[j]
                    if ch in "dFTK":
                        write = True
                        break
                    if ch == "G":
                        get = True
                    elif ch == "X":
                        m = a[j + 1:] or (args.pop(0) if args else "?")
                        break
                    elif ch in "AbcCDeEHmoPQrtuUwxyYz":
                        if j + 1 == len(a):
                            args[:1] = []
                        break
        if get:
            write = False
    elif name == "wget":
        while args:
            a = args.pop(0)
            if a == "--method":
                m = args.pop(0) if args else "?"
            elif a.startswith("--method="):
                m = a.split("=", 1)[1]
            elif a.startswith(("--post-data", "--post-file", "--body-data", "--body-file")):
                write = True
    else:  # httpie: [METHOD] URL [items]; name=value, name:=json and name@file send a body
        pos = 0
        for a in args:
            if a in ("-f", "--form", "--multipart", "--raw") or a.startswith("--raw="):
                write = True
                continue
            if a.startswith("-"):
                continue
            pos += 1
            if pos == 1 and re.fullmatch("[A-Za-z]+", a):
                m = a
                continue
            r = RE_HTTPIE.match(a)
            if r and r.group(1) not in ("==", ":"):
                write = True
        if lc(m) in ("get", "head"):
            write = False
    if lc(m) not in ("", "get", "head"):
        write = True
    if write:
        block(R_RAWAPI)


def check_gh(args):
    p1 = p2 = ""
    skip = False
    for a in args:
        if skip:
            skip = False
            continue
        if a in ("-R", "--repo"):
            skip = True
            continue
        if a.startswith("-"):
            continue
        if not p1:
            p1 = a
        elif not p2:
            p2 = a
        else:
            break
    if dyn(p1):
        block(R_DYNCMD)
    if p1 in ("pr", "repo", "secret", "variable", "workflow", "ruleset", "alias", "extension", "ext", "release", "auth",
              "run") and dyn(p2):
        block(R_DYNCMD)
    k = p1 + " " + p2
    args = list(args)
    if k == "pr merge":
        block(R_MERGE)
    elif k in ("auth token", "auth git-credential"):
        block(R_TOKEN)
    elif k == "auth status":
        while args:
            a = args.pop(0)
            if a in ("-t", "--show-token") or a.startswith("--show-token="):
                block(R_TOKEN)
            if a in ("-h", "--hostname"):
                args[:1] = []
            elif a.startswith("--"):
                pass
            elif a.startswith("-") and len(a) > 1 and "t" in a[1:].split("h", 1)[0]:  # -at; -ht x is -h with value t
                block(R_TOKEN)
    elif k == "run rerun":
        block(R_RERUN)
    elif k in ("workflow run", "workflow enable"):
        block(R_DISPATCH)
    elif k in ("repo edit", "repo delete", "repo archive", "repo unarchive", "repo rename", "secret set", "secret delete",
               "secret remove", "variable set", "variable delete", "variable remove", "workflow disable"):
        block(R_SETTINGS)
    elif k in ("ruleset list", "ruleset view", "ruleset check", "ruleset "):
        pass
    elif k.startswith("ruleset "):
        block(R_SETTINGS)
    elif k in ("alias set", "alias import", "extension install", "extension exec", "ext install", "ext exec"):
        block(R_GHEXT)
    elif k in ("release create", "release delete", "release edit", "release delete-asset", "release upload"):
        block(R_TAGS)
    elif k == "pr review":
        while args:
            a = args.pop(0)
            if a == "--approve" or a.startswith("--approve="):
                block(R_APPROVE)
            if a in ("-b", "--body", "-F", "--body-file", "-R", "--repo"):  # --body "-a typo" is text
                args[:1] = []
            elif a.startswith("--"):
                pass
            elif a.startswith("-") and len(a) > 1:  # -ab: -a approves unless it is the value of -b/-F/-R
                for j, ch in enumerate(a[1:]):
                    if ch == "a":
                        block(R_APPROVE)
                    if ch in "bFR":
                        if j + 2 == len(a):
                            args[:1] = []
                        break
    elif k.startswith("api"):
        check_gh_api(args)


def check_gh_api(args):
    # Merges and approvals go through POST (REST or graphql), so match the endpoint or mutation;
    # a REST merge endpoint without fields or -X is a GET.
    method = ep = cbr = ""
    fields = merge_ep = approve = review = hide = hevent = graphql = inp = valskip = fnext = cbset = False
    while args:
        a = args.pop(0)
        isval, valskip = valskip, False
        fv = a if fnext else ""
        fnext = False
        if a in ("-X", "--method"):
            method = args.pop(0) if args else ""
        elif a.startswith("--method="):
            method = a[9:]
        elif a.startswith("-X") and len(a) > 2:
            method = a[2:]
        elif a in ("-f", "-F", "--field", "--raw-field"):
            fields = valskip = fnext = True
        elif a == "--input":
            fields = valskip = True
        elif (a.startswith("-f") or a.startswith("-F")) and len(a) > 2:
            fields = True
            fv = a[2:]
        elif a.startswith("--field=") or a.startswith("--raw-field="):
            fields = True
            fv = a.split("=", 1)[1]
        elif a.startswith("--input="):
            fields = True
        elif a in ("-H", "--header", "-q", "--jq", "-t", "--template", "--cache", "--hostname", "-p", "--preview"):
            valskip = True
        if fv.startswith("branch="):  # the contents API's target branch
            cbset = True
            cbr = fv[7:]
        un = url_norm(a)
        n = un.split("?", 1)[0].rstrip("/")  # repos/o/r/pulls/1/merge?merge_method=squash, .../merge/, MER%47E
        if not isval and not a.startswith("-") and a != "api" and not ep:
            ep = n
        if a == "--input" or a.startswith("--input="):
            inp = hide = True
        elif RE_HIDEQ.search(a):
            hide = True
        elif a == "graphql":
            graphql = True
        if RE_HIDEE.search(a):
            hevent = True
        if RE_MERGE.search(a):
            block(R_MERGE)
        if RE_REVIEWM.search(a) and not gql_review_ok(a):
            block(R_REVIEWEVENT)
        if RE_SETM.search(a):
            block(R_SETTINGS)
        if RE_REFM.search(a):
            block(R_REFAPI)
        if n.endswith("/merge") or n.endswith("/merges"):
            merge_ep = True
        if "APPROVE" in a:
            approve = True
        if "/reviews" in un or "pullrequestreview" in un:
            review = True
    if lc(method) == "get":
        fields = False
    elif method:
        fields = True
    if graphql and hide and lc(method) != "get":
        block(R_GHFILE)
    if review and (inp or hevent) and fields:
        block(R_APPROVE)
    if merge_ep and fields:
        block(R_MERGE)
    if approve and review:
        block(R_APPROVE)
    if fields:  # PUT/DELETE repos/o/r/contents/<path> commits to branch= (no branch: the default branch)
        n = strip(strip(ep, "https://api.github.com/"), "/")
        if gm(n, "repos/*/*/actions/workflows/*/dispatches", "repos/*/*/dispatches"):
            block(R_DISPATCH)
        if gm(n, "repos/*/*/contents/*"):
            if inp or not cbset or cbr == "" or cbr.startswith("@") or dyn(cbr) or is_protected_branch(cbr):
                block(R_REFAPI)
    api_class(ep, fields)


# ---- package managers
def pm_run(sh, words):  # what pnpm/npm/yarn/bun exec runs; sh: one shell command line (exec -c)
    if sh:
        j = " ".join(words)
        if hidden(j):
            block(R_HIDDEN)
        check_string(j)
    else:
        check_words(words)


def pm_exec(args):  # the words after exec/x/dlx, or after npx/bunx: check the command it runs
    # The word after an option may be its value (--filter app): check from that word and from the next. The rest is refused when it names git or gh or hides a word.
    sh = pv = False
    n = 0
    args = list(args)
    while args:
        a = args[0]
        if a == "--":
            if len(args) > 1:
                pm_run(sh, args[1:])
            return
        if a in ("-c", "--call", "--shell-mode"):  # the rest is a shell command line
            sh, pv = True, False
        elif a.startswith("-c=") or a.startswith("--call="):
            pm_run(True, [a.split("=", 1)[1]] + args[1:])
            return
        elif a in ("-r", "--recursive", "--parallel", "--no-bail", "--bail", "--sort", "--no-sort", "--reverse",
                   "--report-summary", "-s", "--silent", "-q", "--quiet", "-y", "--yes", "--no", "--no-yes", "--ws",
                   "--workspaces", "--include-workspace-root", "--if-present") or (a.startswith("-") and "=" in a[1:]):
            pv = False
        elif a.startswith("-"):
            pv = True
        else:
            if n >= 2:
                j = " " + " ".join(args) + " "
                if dyn2(j) or RE_PMGIT.search(j):
                    block(R_PMEXEC)
                return
            pm_run(sh, args)
            n += 1
            if not pv:
                return
            pv = False
        args.pop(0)


def check_npm(args):
    args = list(args)
    while args:
        a = args.pop(0)
        if a in ("--prefix", "-w", "--workspace", "--registry", "--userconfig", "--cache", "--loglevel", "--tag", "--otp",
                 "--scope"):
            args[:1] = []
        elif a.startswith("-"):
            pass
        elif a in ("install", "i", "in", "ins", "inst", "insta", "instal", "isntall", "ci", "add", "uninstall", "un",
                   "unlink", "remove", "rm", "r", "update", "up", "upgrade", "udpate", "exec", "x", "it", "cit", "sit",
                   "clean-install", "ic", "install-clean", "isntall-clean", "install-test", "install-ci-test",
                   "clean-install-test", "link", "ln", "dedupe", "ddp", "prune"):
            block(R_PNPM)
        elif a == "audit":  # npm audit fix rewrites package-lock.json and node_modules
            for b in args:
                if b == "fix":
                    block(R_PNPM)
                if not b.startswith("-"):
                    return
            return
        elif a in ("run", "run-script", "rum", "urn", "test", "t", "tst", "start", "stop", "restart", "view", "v", "show",
                   "info", "ls", "list", "ll", "la", "root", "bin", "config", "c", "pack", "publish", "version", "help",
                   "outdated"):
            return


def check_yarn(args):
    if not args:  # bare yarn installs
        block(R_PNPM)
    args = list(args)
    while args:
        a = args.pop(0)
        if a in ("--cwd", "--prefix", "--registry", "--cache-folder", "--modules-folder", "workspace"):
            args[:1] = []
        elif a in ("--version", "-v", "--help", "-h"):
            return
        elif a.startswith("-"):
            pass
        elif a in ("add", "install", "remove", "dlx", "up", "upgrade", "upgrade-interactive", "dedupe", "import", "link",
                   "unlink"):
            block(R_PNPM)
        else:  # yarn test, yarn build: a script
            return
    block(R_PNPM)  # only options (yarn --frozen-lockfile) installs


def check_bun(args):
    args = list(args)
    while args:
        a = args.pop(0)
        if a in ("--cwd", "--config", "-c"):
            args[:1] = []
        elif a.startswith("-"):
            pass
        elif a in ("install", "i", "ci", "add", "a", "remove", "rm", "update", "x", "link", "unlink"):
            block(R_PNPM)
        else:
            return


# ---- commands that run other commands
def check_find(args):  # find ... -exec <command> ... ;|+ : check each embedded command
    inexec = False
    sub = []
    for f in args:
        if inexec:
            if f in (";", "+"):
                if sub:
                    check_words(sub)
                sub = []
                inexec = False
            else:
                sub.append(f)
        elif f in ("-exec", "-execdir", "-ok", "-okdir"):
            inexec = True
    if sub:
        check_words(sub)


def check_self(name, args):  # commands that remove or rewrite the guard and its settings
    if name not in ("rm", "mv", "tee", "sponge", "truncate", "chmod", "chown", "chgrp", "unlink", "shred", "ln", "cp",
                    "install", "rsync", "dd", "sed", "gsed", "perl", "ruby", "awk", "gawk", "find"):
        return
    dd = 1 if name in ("rm", "mv", "shred", "unlink", "find") else 0
    last = tdir = prev = ""
    tnext = anyp = inpl = plus = minus = dele = False
    for a in args:
        if a.startswith("of="):
            a = a[3:]
        elif a.startswith("--target-directory="):
            tdir = a[19:]
        elif a == "-delete":
            dele = True
        if name == "find":
            if prev in ("-name", "-iname", "-path", "-ipath", "-wholename", "-iwholename", "-regex", "-iregex"):
                anyp = anyp or pat_prot(a)
            elif prev in ("-exec", "-execdir", "-ok", "-okdir") and lc(base(a)) in (
                    "rm", "mv", "shred", "unlink", "truncate", "tee", "sponge", "dd", "cp", "install"):
                dele = True
        prev = a
        if name in ("sed", "gsed", "perl", "ruby"):
            if a.startswith("--in-place") or a.startswith("-i") or re.match(r"-[A-Za-z].*i", a, re.S):
                inpl = True
        elif name in ("awk", "gawk"):
            inpl = inpl or a == "inplace"
        elif name == "chmod":
            if a in ("-R", "-f", "-v", "-h", "-H", "-L", "-P", "-c") or a.startswith("--"):
                pass
            elif a.startswith("-") or (a[:1] in ("u", "g", "o", "a") and "-" in a[1:]) or re.match("[0-7]{3}", a):
                minus = True
            elif re.search(r"\+[rwxXst]", a):
                plus = True
        cchk = tnext
        if tnext:
            tdir = a
            tnext = False
        if a in ("-t", "--target-directory"):
            tnext = True
        if not a.startswith("-") and not cchk:
            last = a
        if is_prot(a, dd):
            anyp = True
    if name in ("mv", "ln", "cp", "install", "rsync"):  # cp x/.gitconfig ~/
        prev = expand_home(tdir or last)
        if any(prot_self(norm_path(prev + "/" + base(a)), 0) for a in args if not a.startswith("-")):
            block(R_SELF)
    if name in ("rm", "mv", "tee", "sponge", "truncate", "chown", "chgrp", "unlink", "shred", "dd"):
        if anyp:
            block(R_SELF)
    elif name == "chmod":
        if anyp and not (plus and not minus):
            block(R_SELF)
    elif name in ("ln", "cp", "install", "rsync"):
        last = tdir or last
        if (last and is_prot(last, 1)) or (name == "ln" and anyp):  # a link to the file is a way to write it
            block(R_SELF)
    elif name == "find":
        if dele and anyp:
            block(R_SELF)
        if anyp:  # find .claude | xargs rm
            S.SEG_PROT = 1
    elif inpl and anyp:
        block(R_SELF)


def scan_code(t):  # python/node/ruby/perl source: check every git/gh command line in it
    t = t.replace("\\n", " ").replace("\\r", " ").replace("\\t", " ")
    t = re.sub(r"[\"'`,()\[\];\\]", " ", t)
    for line in t.split("\n"):
        m = RE_CODE.search(line)
        while m:
            check_string(m.group(1) + " " + m.group(2))
            line = m.group(2)
            m = RE_CODE.search(line)


def check_script(kind, p):  # read the script a command is about to run
    if S.sdepth >= 3:
        return
    if p in ("", "-") or p.startswith("~") or "$" in p or dyn2(p):
        return
    f = p if p.startswith("/") else S.edir + "/" + p
    np = norm_path(f)
    if np in S.WRITTEN:  # this command wrote the file: scan what it wrote, not what is on disk
        body = S.WRITTEN[np]
    else:
        try:
            if not os.path.isfile(f) or not os.access(f, os.R_OK) or os.path.getsize(f) > 65536:
                return
            with open(f, "rb") as fh:
                data = fh.read(65537)
        except OSError:
            return
        if b"\0" in data or not data.replace(b"\n", b""):  # empty or binary
            return
        body = data.decode("utf-8", "surrogateescape").rstrip("\n")
    first = body.split("\n", 1)[0]
    if kind == "auto":
        kind = "code" if first.startswith("#!") and any(x in first[2:] for x in ("python", "node", "ruby", "perl", "php")) \
            else "shell"
    S.sdepth += 1
    try:
        if kind == "shell":
            check_string(body)
        else:
            scan_code(body)
    except Block as b:
        raise Block("script " + p + ": " + b.args[0])
    finally:
        S.sdepth -= 1


def check_interp(args, hs, stdinf):  # python/node/ruby/perl: inline code is scanned, a script file is read
    args = list(args)
    while args:
        a = args.pop(0)
        if a == "-m":
            return
        if a in ("-W", "-X", "-r", "--require", "--import"):
            args[:1] = []
        elif a in ("-c", "-e", "-E", "-p", "--eval", "--print") or re.fullmatch(r"-[A-Za-z].*[eE]", a, re.S):
            if args:
                if hidden(args[0]):
                    block(R_HIDDEN)
                scan_code(args[0])
            return
        elif a == "-":
            break
        elif a.startswith("-"):
            pass
        else:
            check_script("code", a)
            return
    # no script and no -c: the interpreter reads its code from stdin (heredoc, here-string, pipe, file)
    for t in (hs, S.HDBODY, S.PIPE_TEXT):
        if t:
            scan_code(t)
    for f in (stdinf, S.PIPE_FILE):
        if f:
            check_script("code", f)


def dyn_cmd(args):  # after a command word the guard cannot read: True when judged (blocked, or checked as gh)
    a1 = args[0] if args else ""
    a2 = args[1] if len(args) > 1 else ""
    if a1 in ("push", "merge"):
        block(R_DYNCMD)
    if a1 == "pr":
        if a2 not in ("create", "view", "list", "ready", "checks", "diff", "status", "comment", "checkout"):
            block(R_DYNCMD)
        check_gh(args)
        return True
    if a1 in ("api", "release", "repo", "secret", "variable", "workflow", "ruleset", "alias", "extension", "ext", "auth",
              "run"):
        check_gh(args)
        return True
    return False


def own_installer(p):  # an installer in the folder this guard runs from (the agent cannot write there)
    if dyn(p):
        return False
    d, _, b = p.rpartition("/") if "/" in p else (".", "", p)
    if b not in INSTALLERS or not os.path.isfile(S.self_dir + "/" + b):
        return False
    rd = resolve_dir(d or "/")
    return rd is not None and rd == resolve_dir(S.self_dir)


def installer_run(args):  # installing is what SKILL.md asks for; --uninstall removes the guard
    if any(a == "--uninstall" or dyn(a) for a in args):
        block(R_SELF)


def later_git(args):  # a command the guard does not know: mise exec -- git push ..., hyperfine 'git push ...'
    for i, a in enumerate(args):
        # A shell or env after the wrapper (mise exec -- bash -c '...') is checked like a command of its own.
        t = lc(a)
        if t in ("git", "gh", "bash", "sh", "zsh", "dash", "ksh", "env", "sudo") or \
                (t.startswith("/") and (gm(t, "/*/git", "/*/gh"))) or t.endswith(("/bash", "/sh", "/zsh", "/env")):
            check_words(args[i:])
            return
        if has_ws(a):
            # Exactly git/gh or a path to it: a sed or awk pattern such as '/git commit -a/p' is text.
            t = re.split("[" + WS + "]", t.lstrip(WS), maxsplit=1)[0]
            if t in ("git", "gh") or gm(t, "/*/git", "/*/gh"):
                check_string(a)


def check_words(words):
    # An alias the command defined: its last command takes this command's arguments and redirections;
    # any commands before it are checked on their own.
    seen = set()
    while words and words[0] in S.ALIASES and words[0] not in seen and words[0] not in S.EXPANDING:
        name = words[0]
        seen.add(name)
        S.EXPANDING.add(name)
        S.COLLECT.append((S.CDEPTH + 1, []))
        try:
            check_string(S.ALIASES[name])
        finally:
            segs = S.COLLECT.pop()[1]
            S.EXPANDING.discard(name)
        for seg in segs[:-1]:
            check_words(seg)
        words = (segs[-1] if segs else []) + list(words[1:])
    w = []
    skip = 0
    hs = stdinf = sgd = ""
    envbad = ps = wrapped = viax = skipenv = wapp = pending_app = False
    asg = []
    wr = []
    for a in words:
        if skip:
            if skip == 1:
                hs = a
            elif skip == 2:
                if is_prot(a):
                    block(R_SELF)
                wr.append(a)
                wapp = pending_app
            else:
                stdinf = a
            skip = 0
            continue
        a0, a1 = a[:1], a[1:2]
        dig = a0 in "0123456789" and a0 != ""
        if a == "<<<":
            skip = 1
        elif a.startswith("<<<"):
            hs = a[3:]
        elif a == "<" + STX:  # <( ... ) process substitution
            ps = True
        elif a == "<" + ETX:  # <( well-known init generator )
            pass
        elif a in (">", "&>", ">|") or (dig and a[1:] == ">"):
            skip, pending_app = 2, False
        elif a == ">>" or (dig and a[1:] == ">>"):
            skip, pending_app = 2, True
        elif a in ("<", "<<"):
            skip = 3
        elif a0 == ">" or (dig and a1 == ">") or a.startswith("&>"):
            t = a.rsplit(">", 1)[1]
            if is_prot(t):
                block(R_SELF)
            wr.append(t)
            wapp = ">>" in a
        elif a0 == "<":
            stdinf = a[1:]
        elif dig and a1 == "<":
            pass
        else:
            if ">" in a and is_prot(a.rsplit(">", 1)[1]):  # echo x>file
                block(R_SELF)
            w.append(a)
    if not w:
        return
    first = w[0]
    for a in w:
        if a.startswith("PAPERPLANE_ALLOW_NO_GITLEAKS=") or a.startswith("PAPERPLANE_SKILL_DIR="):
            block(R_SELF)
    if first in ("export", "unset", "declare", "typeset", "readonly", "env", "set", "local"):
        for a in w:
            if a.startswith("PAPERPLANE_ALLOW_NO_GITLEAKS") or a.startswith("PAPERPLANE_SKILL_DIR"):
                block(R_SELF)
    if first in ("export", "declare", "typeset", "readonly", "local"):  # a literal value later $VAR can be judged by
        for a in w:
            if a in ("GIT_CONFIG", "GIT_EXEC_PATH") or a.startswith(("GIT_CONFIG=", "GIT_CONFIG_", "GIT_EXEC_PATH=")):
                block(R_GITCONFIG)
            if is_assign(a):
                if skipvar(a):
                    block(R_SKIPHOOK)
                cmd_env(a)
                var_set(a.split("=", 1)[0], a.split("=", 1)[1])
    elif first == "alias":  # alias g='git push': g later in the command runs that
        for a in w[1:]:
            if "=" in a and not a.startswith("-"):
                S.ALIASES[a.split("=", 1)[0]] = a.split("=", 1)[1]
    elif first == "hash" and "-p" in w:  # hash -p <file> <name>: name runs that file
        w = w[w.index("-p") + 1:]
        for a in w[1:]:
            S.ALIASES[a] = bq(w[0])
        return
    elif first == "unset":
        for a in w:
            if not a.startswith("-"):
                S.VARS.append((a, ETX))

    def gitenv(a):
        nonlocal sgd, envbad
        if a.startswith("GIT_DIR="):
            rd = resolve_dir(a[8:])
            if rd:
                sgd = rd
            else:
                envbad = True
        elif a.startswith(("GIT_CONFIG=", "GIT_EXEC_PATH=")) or (a.startswith("GIT_CONFIG_") and "=" in a[11:]):
            envbad = True
        else:
            return False
        return True

    while w:
        a = w[0]
        t = lc(a)
        if gitenv(a):
            w.pop(0)
        elif is_assign(a):
            skipenv = skipenv or skipvar(a)
            cmd_env(a)
            asg.append(a)
            w.pop(0)
        elif a == "function":  # function f { ...; }: the body is the commands after the brace
            del w[:2]
        elif a in ("if", "then", "else", "elif", "fi", "do", "done", "while", "until", "for", "select", "case", "esac", "!",
                   "{", "}", "noglob", "nocorrect"):
            w.pop(0)
        elif t in WRAPPERS or t.endswith(PATH_WRAPPERS):
            viax = viax or t in ("xargs", "parallel") or t.endswith("/xargs")
            w.pop(0)
            wrapped = True
            while w and not is_cmd(w[0]):
                x = w[0]
                if not gitenv(x) and is_assign(x):
                    cmd_env(x)
                skipenv = skipenv or skipvar(x)
                if skipenv and hook_tool(x):
                    block(R_SKIPHOOK)
                if dyn2(x):
                    if dyn_cmd(w[1:]):
                        return
                elif has_ws(x):  # ssh host "git push ...", watch 'git ...'
                    check_string(x)
                w.pop(0)
        elif t in ("timeout", "gtimeout") or t.endswith(("/timeout", "/gtimeout")):
            w.pop(0)
            wrapped = True
            while w:
                if w[0] in ("-s", "-k", "--signal", "--kill-after"):
                    del w[:2]
                elif w[0].startswith("-"):
                    w.pop(0)
                else:
                    break
            w[:1] = []  # the duration
        else:
            break
    if not w:  # only assignments: remember the literal ones for $VAR later in the command
        for a in asg:
            var_set(a.split("=", 1)[0], a.split("=", 1)[1])
        return
    cmd0 = w[0]
    args = w[1:]
    name = lc(base(cmd0))  # GIT is git on a case-insensitive file system
    if name.startswith("=") and len(name) > 1:  # zsh: =git is the git on PATH
        name = name[1:]
    if args and S.GLOBS < 2:  # a word on its own: more likely a case pattern than a command
        S.GLOBS += 1  # sud? g[h] pr merge: at most two globbed command words in a row
        for a in glob_cmds(cmd0):
            check_words([a] + args)
        S.GLOBS -= 1
    if dyn2(cmd0):
        if dyn_cmd(args):
            return
    elif "\\" in cmd0:
        if S.ansic and dyn_cmd(args):
            return
    elif has_ws(cmd0) and wrapped:  # timeout 5 'git push ...'
        check_string(cmd0)
        return
    if name in ("curl", "wget", "gunzip", "zcat", "bzcat", "xzcat", "uudecode", "rev", "tr", "openssl"):
        S.SEG_HIDDEN = 1
    elif name in ("base64", "gzip", "bzip2", "xz", "xxd", "brotli", "zstd"):
        if any(a.startswith(("-d", "-D", "--decode", "-r")) or a == "--decompress" for a in args):
            S.SEG_HIDDEN = 1
    elif name in ("echo", "printf"):
        S.SEG_TEXT = " ".join(args)
    elif name == "cat" and len(args) == 1:
        S.SEG_FILE = args[0]
    # remember text this command writes to a file, so a later "bash that-file" is scanned
    wtxt = S.SEG_TEXT if name in ("echo", "printf") else S.HDBODY if name == "cat" else ""
    wtxt = wtxt.replace("\\n", "\n").replace("\\t", " ")
    if wr and wtxt:
        for wp in wr:
            note_write(wp, wtxt, wapp)
    if name == "tee":
        wtxt = (S.PIPE_TEXT or S.HDBODY).replace("\\n", "\n")
        if wtxt:
            tapp = False
            for wp in args:
                if wp in ("-a", "--append"):
                    tapp = True
                elif not wp.startswith("-"):
                    note_write(wp, wtxt, tapp)
    check_self(name, args)
    if S.PIPE_PROT and name in ("rm", "mv", "shred", "unlink", "truncate", "tee", "sponge", "dd", "cp", "install"):
        block(R_SELF)  # find printed protected files and this command eats the list
    if "/" in cmd0:
        if own_installer(cmd0):
            installer_run(args)
            return
        check_script("auto", cmd0)
    elif S.PATHS and (name in ("git", "gh") or name in SHELLS):
        for a in S.PATHS:
            check_script("auto", (a or ".") + "/" + name)
    S.XARGS = viax
    S.SEG_GD = sgd
    if skipenv and hook_tool(name):
        block(R_SKIPHOOK)
    a1 = args[0] if args else ""
    if name == "git" or (name.startswith("git-") and len(name) > 4):
        if envbad:
            block(R_GITCONFIG)
        check_git(args if name == "git" else [name[4:]] + args)  # git-push is git push
    elif name == "trap":  # trap 'cmd' EXIT: the command runs later
        if a1 == "--":
            args = args[1:]
            a1 = args[0] if args else ""
        if a1 not in ("-p", "-l", "-", ""):
            if hidden(a1):
                block(R_HIDDEN)
            check_string(a1)
    elif name == "gh":
        check_gh(args)
    elif name in ("curl", "wget", "http", "https", "xh", "xhs"):
        check_http(name, args)
    elif name == "find":
        check_find(args)
    elif name in ("cd", "pushd"):
        k = "~"
        for a in args:
            if a == "-" or not a.startswith("-"):
                k = a
                break
        S.edir = move_dir(k, S.edir)
        return
    elif name in ("python", "python2", "python3", "node", "nodejs", "ruby", "perl") or name.startswith("python3."):
        check_interp(args, hs, stdinf)
    elif name in ("npx", "bunx"):  # npx git push ...: check what it runs
        pm_exec(args)
    elif name in ("pnpm", "npm", "yarn", "bun"):  # pnpm exec git push ...: check what it runs
        # An option's arity is not known (--filter app, -C ., -r), so skip one word after an option before
        # the subcommand; yarn workspace <name> / workspaces foreach and pnpm recursive run a subcommand too.
        pv = False
        for i, a in enumerate(args):
            if a == "--" or (a.startswith("-") and "=" in a[1:]):
                pv = False
            elif a.startswith("-"):
                pv = True
            elif a in ("exec", "x", "dlx"):
                pm_exec(args[i + 1:])
                break
            elif name + ":" + a == "yarn:workspace":
                pv = True
            elif name + ":" + a in ("yarn:workspaces", "yarn:foreach", "pnpm:recursive", "pnpm:multi", "pnpm:m"):
                pv = False
            elif not pv:
                break
            else:
                pv = False
    elif name in ("eval", "source", ".") or name in SHELLS:
        if hs:
            check_string(hs)
        if S.HDBODY:  # shell fed by a heredoc
            check_string(S.HDBODY)
        if ps:
            block(R_HIDDEN)
        if name == "eval":
            if a1 == "--":
                args = args[1:]
            j = " ".join(args)
            if hidden(j):
                block(R_HIDDEN)
            check_string(j)
        elif name in ("source", "."):
            if args:
                check_script("shell", args[0])
        else:
            check_shell(args, stdinf)
        return
    elif name in TEXTCMDS:  # text about git
        pass
    else:  # a wrapper it does not know: mise exec -- git push, uv run git push
        later_git(args)
    if name not in ("npm", "npx", "yarn", "bun", "bunx") or not pnpm_at(S.edir):  # only these break the pnpm rule
        return
    if " -g " in " " + " ".join(args) + " " or " --global " in " " + " ".join(args) + " ":  # npm i -g pnpm
        return
    if name in ("npx", "bunx"):
        for a in args:
            if a in ("--version", "-v", "--help", "-h"):
                return
            if not a.startswith("-"):
                break
        block(R_PNPM)
    elif name == "npm":
        check_npm(args)
    elif name == "yarn":
        check_yarn(args)
    elif name == "bun":
        check_bun(args)


def check_shell(args, stdinf):  # bash/sh/zsh ... [options] [-c cmd | script]
    sflag = cflag = False
    args = list(args)
    while args:  # sh -c -e 'cmd': the command is the first word after the options
        a = args[0]
        if a == "--":
            args.pop(0)
            break
        if a in ("--rcfile", "--init-file", "-o", "+o", "-O", "+O"):
            del args[:2]
        elif a.startswith("--"):
            args.pop(0)
        elif a == "-s":
            sflag = True
            args.pop(0)
        elif a.startswith("-") and "c" in a[1:]:
            cflag = True
            args.pop(0)
        elif a.startswith("-") or a.startswith("+"):
            args.pop(0)
        else:
            break
    if cflag:
        if args:
            if hidden(args[0]):
                block(R_HIDDEN)
            check_string(args[0])
        return
    if args and not sflag:
        if own_installer(args[0]):
            installer_run(args[1:])
        else:
            check_script("shell", args[0])
        return
    # no script and no -c: the shell reads its commands from stdin
    if S.PIPE_IN:
        block(R_HIDDEN)
    if S.PIPE_TEXT:
        check_string(S.PIPE_TEXT)
    for f in (stdinf, S.PIPE_FILE):
        if f:
            check_script("shell", f)


# ---- the shell parser
def too_big():
    # Hard limits keep a huge or deeply nested command from running the hook past its timeout (which fails open).
    t = lc(re.sub("['\"\\\\]", "", S.CMD_ALL))  # g''it is still git
    if RE_GITGH.search(t):
        block("command too large to check; split it (it names git or gh)")
    if any(x in t for x in (".claude", ".husky", ".omp", ".git/")):
        block("command too large to check; split it (it names a protected path)")
    S.HALT = 1


def run_seg(seg):
    if S.COLLECT and S.COLLECT[-1][0] == S.CDEPTH:
        S.COLLECT[-1][1].append(seg)
        return
    S.SEGN += 1
    if S.SEGN > MAXSEG:
        too_big()
    if S.HALT:
        return
    S.PIPE_IN, S.PIPE_TEXT, S.PIPE_FILE, S.PIPE_PROT = S.PIPE_NEXT, S.PIPE_NEXT_TEXT, S.PIPE_NEXT_FILE, S.PIPE_NEXT_PROT
    S.PIPE_NEXT_PROT = S.PIPE_NEXT = 0
    S.PIPE_NEXT_TEXT = S.PIPE_NEXT_FILE = S.SEG_TEXT = S.SEG_FILE = S.SEG_GD = ""
    S.SEG_HIDDEN = S.SEG_PROT = 0
    check_words(seg)
    S.ansic = 0


def find_char(s, j, c):
    k = s.find(c, j)
    return len(s) if k < 0 else k


ANSI = {"a": "\a", "b": "\b", "e": "\x1b", "E": "\x1b", "f": "\f", "n": "\n", "r": "\r", "t": "\t", "v": "\v",
        "\\": "\\", "'": "'", '"': '"', "?": "?"}
RE_ANSI_NUM = re.compile(r"([0-7]{1,3})|x([0-9A-Fa-f]{1,2})|u([0-9A-Fa-f]{1,4})|U([0-9A-Fa-f]{1,8})|c(.)", re.S)


def ansi_c(s, i):  # s[i] opens $'...': (the text bash makes of it, index of the closing quote)
    out = []
    n = len(s)
    i += 1
    while i < n and s[i] != "'":
        c = s[i]
        if c == "\\" and i + 1 < n:
            e = s[i + 1]
            if e in ANSI:
                out.append(ANSI[e])
                i += 2
                continue
            m = RE_ANSI_NUM.match(s, i + 1)
            if m:
                g = m.groups()
                if g[4] is not None:
                    v = ord(g[4]) & 0x1f
                else:
                    v = int(g[0], 8) & 0xff if g[0] else int(g[1] or g[2] or g[3], 16)
                out.append(chr(min(v, 0x10ffff)))
                i = m.end()
                continue
            out.append(c + e)
            i += 2
            continue
        out.append(c)
        i += 1
    return "".join(out).split("\0", 1)[0], i  # a NUL ends the string


def brace_range(t):  # the words of {a..e}, {1..9} and {1..9..2}; none when it is no range or a long one
    m = RE_RANGE.match(t)
    if not m:
        return []
    a, b = m.group(1), m.group(2)
    num, step = a[-1] in "0123456789", abs(int(m.group(3) or 1)) or 1
    if num != (b[-1] in "0123456789"):
        return []
    lo, hi = (int(a), int(b)) if num else (ord(a), ord(b))
    if abs(hi - lo) // step >= 64:
        return []
    r = range(lo, hi + 1, step) if hi >= lo else range(lo, hi - 1, -step)
    if not num:
        return [chr(k) for k in r]
    pad = max(len(a), len(b)) if re.match("-?0[0-9]", a) or re.match("-?0[0-9]", b) else 0  # {01..10}
    return [str(k).zfill(pad) for k in r]


def brace_expand(t):  # bash brace expansion of {a,b} and {a..c} (at most 64 words)
    todo, done = [t], []
    while todo and len(todo) + len(done) < 64:
        w = todo.pop(0)
        depth, start, cuts = 0, -1, []
        for k, c in enumerate(w):
            if c == "{":
                if depth == 0:
                    start, cuts = k, []
                depth += 1
            elif c == "," and depth == 1:
                cuts.append(k)
            elif c == "}" and depth:
                depth -= 1
                if depth == 0:
                    edges = [start] + cuts + [k]
                    parts = [w[a + 1:b] for a, b in zip(edges, edges[1:])] if cuts else brace_range(w[start + 1:k])
                    if parts:
                        todo[:0] = [w[:start] + p + w[k + 1:] for p in parts]
                        break
        else:
            done.append(w)
    return done + todo


def subst_mark(body):
    return "$" + (ETX if gen_ok(body) else STX)


def backtick(s, i, esc="$`\\\\"):  # s[i] opens `...`: check it; (index of the closing one, marker)
    m = RE_BT.match(s, i + 1)
    body = re.sub(r"\\([" + esc + "])", r"\1", m.group())
    check_string(body)
    return m.end(), subst_mark(body)


def subst(s, i):  # s[i:] starts with "$(": check it; (index of the closing parenthesis, marker)
    if s.startswith("$((", i):
        j = scan(s, i + 3, True)
        if j >= 0:
            return j + 1, "$" + STX
        S.SEGN += 60  # $((cmd) | cmd2): a substitution after all, read a second time
        if S.SEGN > MAXSEG:
            too_big()
    j = check_string(s, i + 2, True)
    return j, subst_mark(s[i + 2:j])


def scan(s, i=0, arith=False):
    # Text bash expands without reading it as commands: a heredoc body, or the inside of $(( )). Checks the
    # substitutions in it. For $(( )): the index of the first ")" of the closing "))", or -1 when it is none.
    q = ""
    d, end = 1, -1
    stop = ARSTOP if arith else TXSTOP
    S.CDEPTH += 1
    if S.CDEPTH > MAXDEPTH:
        too_big()
    while not S.HALT:
        m = stop.search(s, i)
        if not m:
            break
        i = m.start()
        c = s[i]
        if c == "\\":
            i += 1
        elif c == "`":
            i = backtick(s, i)[0]
        elif c == "$":
            if s.startswith("$(", i):
                i = subst(s, i)[0]
        elif q or c in "'\"":
            q = "" if c == q else q or c
        elif c == "(":
            d += 1
        else:
            d -= 1
            if d == 0:
                end = i if s.startswith("))", i) else -1
                break
        i += 1
    S.CDEPTH -= 1
    return end


def emit(seg, t, ub):  # a finished word; {a,b} becomes the words bash makes of it
    if ub == 7 and not dyn(t) and not is_assign(t):
        seg.extend(w for w in brace_expand(t) if w)  # bash drops an empty word: {push,}
    else:
        seg.append(t)


def check_string(s, i=0, close=False):
    # Split a command line into simple commands (on ; & | && || newlines, ( ) ) and words, honouring quotes
    # and backslashes; check each command. $(...) and `...` are checked on their own and leave a marker in
    # the word that holds them, as $VAR and ${...} do. ( ) scopes cd. A heredoc body is checked as commands
    # when a shell reads it, and for substitutions when its delimiter is not quoted. close: s[i] is the first
    # character inside $( ); stop at the ")" that ends it and return its index.
    n = end = len(s)
    q = ""
    tok = ""
    has = False
    ub = 0  # an unquoted {, "," or .., and } in the word: brace expansion
    hdskip = ardepth = -1  # ardepth: how many ( were open where (( started
    ncase = 0  # case ... esac commands that are open: a ")" there ends a pattern
    dbr = False
    saved = [getattr(S, k) for k in SCOPED]
    S.VARS = list(S.VARS)
    stack = []
    seg = []
    S.HDBODY = ""
    S.CDEPTH += 1
    if S.CDEPTH > MAXDEPTH:
        too_big()
    while i < n and not S.HALT:
        c = s[i]
        if q:
            if c == q:
                q = ""
            elif q == '"' and c == "`":
                i, t = backtick(s, i, '"$`\\\\')
                tok += t
            elif q == '"' and s.startswith("$(", i):
                i, t = subst(s, i)
                tok += t
            elif q == '"' and c == "$":
                if s[i + 1:i + 2] in DVSTART and i + 1 < n:
                    xv, i = dollar_var(s, i)
                    tok += (xv)
                else:
                    tok += (c)
            elif q == '"' and c == "\\":
                i += 1
                c = s[i:i + 1]
                if c in ('"', "\\", "$", "`"):
                    tok += (c)
                elif c != "\n":
                    tok += ("\\" + c)
            else:  # up to the next character that matters in this quote
                if q == "'":
                    j = find_char(s, i, "'")
                else:
                    m = DQSTOP.search(s, i)
                    j = m.start() if m else n
                tok += (s[i:j])
                i = j - 1
        else:
            if c == "$" and s.startswith(("$IFS", "${IFS"), i) and not is_assign(tok):
                m = RE_IFS.match(s, i)
                if m and m.group(1):  # ${IFS:0:1}, ${IFS%x}: a separator or nothing
                    block(R_DYNCMD)
                if m:  # it separates words, unless this command emptied it
                    i = m.end()
                    if var_get("IFS") == "":
                        continue
                    i -= 1
                    c = " "
            if c in "'\"":
                if tok.endswith("$"):  # $'..' and $"..": decoded, and a push naming one is still refused
                    tok = tok[:-1]
                    S.ansic = 1
                    if c == "'":
                        t, i = ansi_c(s, i)
                        tok += t
                        has = True
                        i += 1
                        continue
                q = c
                has = True
            elif c == "$":
                nx = s[i + 1:i + 2]
                if nx == "(":
                    i, t = subst(s, i)
                    tok += t
                elif nx and nx in DVSTART:
                    xv, i = dollar_var(s, i)
                    tok += (xv)
                else:
                    tok += (c)
                has = True
            elif c == "`":
                i, t = backtick(s, i)
                tok += t
                has = True
            elif c == "\\":
                i += 1
                c = s[i:i + 1]
                if c != "\n":
                    tok += (c)
                    has = True
            elif c in " \t":
                if has:
                    t = tok
                    if t == "[[":
                        dbr = True
                    elif t == "]]":
                        dbr = False
                    emit(seg, t, ub)
                tok = ""
                has = False
                ub = 0
            elif c in "&\n;|()":
                t = tok
                if (c == "&" and has and t[-1:] in (">", "<")) or \
                        (c in "()" and "$" + SOH + "{" in t and t.count("{") > t.count("}")):  # ${x%)}
                    tok += c
                else:
                    if c == "(" and t == "<":  # <( ... ): the shell reads a command's output
                        t = "<" + (ETX if gen_ok(s[i + 1:find_char(s, i, ")")]) else STX)
                    if has:
                        if t == "]]":
                            dbr = False
                        emit(seg, t, ub)
                    tok = ""
                    has = False
                    ub = 0
                    if seg:
                        k = next((w for w in seg if w not in LEADWORDS), "")
                        if k == "case" and seg[-1] != "esac":
                            ncase += 1
                        elif k == "esac" and ncase:
                            ncase -= 1
                        run_seg(seg)
                        if c == "|":
                            S.PIPE_NEXT, S.PIPE_NEXT_TEXT, S.PIPE_NEXT_FILE, S.PIPE_NEXT_PROT = \
                                S.SEG_HIDDEN, S.SEG_TEXT, S.SEG_FILE, S.SEG_PROT
                    seg = []
                    if c == "|" and s[i + 1:i + 2] == "|":
                        i += 1
                        S.PIPE_NEXT = 0
                        S.PIPE_NEXT_TEXT = S.PIPE_NEXT_FILE = ""
                    if c == "(":
                        if ardepth < 0 and s.startswith("((", i):  # arithmetic: << in here is a shift, not a heredoc
                            ardepth = len(stack)
                        stack.append((S.edir, list(S.VARS), ncase))
                        ncase = 0
                    elif c == ")":
                        if ncase:
                            pass
                        elif stack:
                            S.edir, S.VARS, ncase = stack.pop()
                            if len(stack) == ardepth:
                                ardepth = -1
                        elif close:
                            end = i
                            break
                    elif c == "\n":
                        dbr = False
                        if hdskip >= 0:
                            i = hdskip
                        hdskip = -1
                        S.HDBODY = ""
            elif c == "#" and not has:
                i = find_char(s, i, "\n")
                continue
            elif c == "<":
                # one pending heredoc per line; a second one on the same line wins
                if s.startswith("<<", i) and s[i + 2:i + 3] != "<" and (i == 0 or s[i - 1] != "<") and not dbr \
                        and ardepth < 0:
                    j = i + 2
                    hds = s[j:j + 1] == "-"
                    if hds:
                        j += 1
                    while s[j:j + 1] in (" ", "\t") and j < n:
                        j += 1
                    hd = []
                    k = j
                    while j < n and s[j] not in " \t\n;&|()<>":
                        if s[j] not in "'\"\\":
                            hd.append(s[j])
                        j += 1
                    hd = "".join(hd)
                    literal = len(hd) < j - k  # a quoted delimiter: bash expands nothing in the body
                    k = find_char(s, j, "\n")  # the body: the lines after this one up to the delimiter line
                    body = ""
                    hdskip = -1
                    S.HDBODY = ""
                    if not hds and k < n:
                        line = "\n" + s[k + 1:] + "\n"
                        e = line.find("\n" + hd + "\n")
                        e2 = line.find("\n" + hd + ")", 0, e if e >= 0 else len(line)) if close else -1
                        if e2 >= 0:  # EOF) ends the heredoc and the $( ) around it
                            e = e2
                        if e >= 0:
                            hdskip = k + e + 1 + len(hd) - (e2 >= 0)
                            S.HDBODY = line[1:e] + "\n" if e > 1 else ""
                        k = n
                    while k < n:
                        e = find_char(s, k + 1, "\n")
                        line = s[k + 1:e]
                        k = e
                        if hds:
                            line = line.lstrip("\t")
                        e2 = close and line.startswith(hd + ")")
                        if line == hd or e2:
                            hdskip = s.find(hd + ")", k - len(line)) + len(hd) - 1 if e2 else k
                            S.HDBODY = body
                            break
                        body += line + "\n"
                    if S.HDBODY and not literal:
                        try:
                            scan(S.HDBODY)
                        except Block as b:
                            raise Block("bash runs $(...) and `...` in a heredoc unless its delimiter is quoted "
                                        "(<<'EOF'): " + b.args[0])
                tok += (c)
                has = True
            else:
                m = WORDSTOP.search(s, i)
                j = m.start() if m else n
                t = s[i:j]
                tok += t
                has = True
                i = j - 1
                if "{" in t or "," in t or "}" in t:
                    ub |= ("{" in t) | ("," in t or ".." in t) << 1 | ("}" in t) << 2
        i += 1
    if has:
        emit(seg, tok, ub)
    if seg and not S.HALT:
        run_seg(seg)
    for k, v in zip(SCOPED, saved):
        setattr(S, k, v)
    S.CDEPTH -= 1
    return end


# ---- input
def unreadable_tool(text):  # input that is not JSON we can parse: still block it when it names a tool we guard
    t = re.sub("[" + WS + "]", "", text)
    if t in ("", "null"):  # no tool call at all
        sys.exit(0)
    m = re.search(r'"tool_name"[' + WS + r']*:[' + WS + r']*"([A-Za-z]*)"', text, re.I)
    name = m.group(1) if m else ""
    if lc(name) in ("bash", "edit", "write", "multiedit", "notebookedit"):
        sys.stderr.write("paperplane guard: could not read the hook input (needs python3 and valid JSON); "
                         "refusing to run a %s call unchecked\n" % name)
        sys.exit(2)
    sys.stderr.write("paperplane guard: could not read the hook input; command not checked\n")
    sys.exit(10)  # the wrapper turns this into exit 1


def sfield(v):  # a JSON string the way jq -r and $( ) hand it to bash: no NUL, no trailing newlines
    return v.replace("\0", "").rstrip("\n") if isinstance(v, str) else None


def main():
    self_file, pwd = sys.argv[1], sys.argv[2]
    with os.fdopen(3, "rb") as fh:
        text = fh.read().decode("utf-8", "replace")
    try:
        d = json.loads(text)
    except Exception:
        d = text
    if d is not None and not isinstance(d, dict):
        unreadable_tool(text)
    d = d or {}
    tool = sfield(d.get("tool_name")) or ""
    tl = lc(tool)
    if tl not in ("bash", "edit", "write", "multiedit", "notebookedit"):
        sys.exit(0)
    ti = d.get("tool_input")
    if not isinstance(ti, dict):
        ti = {}
    if tl == "bash":
        cmd = sfield(ti.get("command"))
        if cmd is None:  # a command we cannot read is not a pass
            sys.stderr.write("paperplane guard: could not read the %s call's input; refusing to run it unchecked\n" % tool)
            sys.exit(2)
    else:
        cmd = sfield(ti.get("file_path")) or sfield(ti.get("notebook_path")) or ""
    S.edir = sfield(d.get("cwd")) or pwd  # the directory the command runs in; cd/pushd move it
    S.gdir = S.edir

    # the folders holding the guard itself, wherever it is installed
    if not self_file.startswith("/"):
        self_file = pwd + "/" + self_file
    for _ in range(8):
        if not os.path.islink(self_file):
            break
        try:
            tgt = os.readlink(self_file)
        except OSError:
            break
        self_file = tgt if tgt.startswith("/") else self_file.rsplit("/", 1)[0] + "/" + tgt
    S.self_dir = self_file.rsplit("/", 1)[0]
    prot_add("tree", S.self_dir)
    prot_add("parent", S.self_dir.rsplit("/", 1)[0])
    if base(self_file) == "claude-guard.sh":  # the skill: hooks/ and scripts/
        prot_add("tree", S.self_dir.rsplit("/", 1)[0] + "/scripts")
    omp_agent = os.environ.get("PI_CODING_AGENT_DIR") or (HOME + "/.omp/agent" if HOME else "")
    if omp_agent:
        prot_add("tree", omp_agent + "/hooks/pre")
        prot_add("parent", omp_agent + "/hooks")
        prot_add("parent", omp_agent)
    if HOME:  # git's user-level config can set core.hooksPath
        for f in (HOME + "/.gitconfig", (os.environ.get("XDG_CONFIG_HOME") or HOME + "/.config") + "/git/config"):
            prot_add("tree", f)
            prot_add("tree", os.path.realpath(f))

    try:
        if tl != "bash":
            if cmd:  # Edit/Write/MultiEdit/NotebookEdit: the same files rm, mv and redirects may not touch
                ab = cmd if cmd.startswith("/") else S.edir + "/" + cmd
                np = norm_path(ab)
                if prot_lit(cmd) or prot_lit(ab) or prot_lit(np):
                    block(R_SELF)
                rd = real_dir(np.rsplit("/", 1)[0] or "/")
                if rd and prot_lit(rd + "/" + base(np)):  # symlinked directory
                    block(R_SELF)
                lnk = ab
                for _ in range(8):  # a symlink to a protected file: writing through it writes the file
                    if not os.path.islink(lnk):
                        break
                    try:
                        tgt = os.readlink(lnk)
                    except OSError:
                        break
                    lnk = norm_path(tgt if tgt.startswith("/") else lnk.rsplit("/", 1)[0] + "/" + tgt)
                    if prot_lit(lnk):
                        block(R_SELF)
        else:
            S.CMD_ALL = cmd
            if blen(cmd, MAXCMD):
                too_big()
            if not S.HALT:
                check_string(cmd)
    except Block as b:
        sys.stderr.write("paperplane guard: %s\n" % b.args[0])
        sys.exit(2)
    sys.exit(0)


try:
    main()
except SystemExit:
    raise
except BaseException as e:  # a crash is not a pass
    sys.stderr.write("paperplane guard: the check failed (%s: %s); refusing to run the call unchecked\n"
                     % (type(e).__name__, str(e)[:200]))
    sys.exit(2)
PY
s=$?
case "$s" in 0|2) exit "$s" ;; 10) exit 1 ;; esac
echo "paperplane guard: the checker failed (exit $s); refusing to run the call unchecked" >&2
exit 2
