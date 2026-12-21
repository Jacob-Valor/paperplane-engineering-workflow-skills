#!/usr/bin/env bash
# Checks a filled Markdown standard document against its Paperplane template (assets/templates/, standard 1.0).
# Usage: bash scripts/check-doc.sh [--type N] <doc.md>
#   N is 1 2 3 5 6 7 8 or 9 (4, the plan, is a spreadsheet and is not checked here). Without --type the type comes from
#   the file name: 1-scope.md, 2-requirements.md, 3-decisions.md, */design/*.md (6), */releases/*.md (9), or a name
#   starting with "<N>-". Cards, proofs and audits are GitHub comments saved to a file: give them --type 5, 7 or 8.
# Checks: the template's ## headings (names and order), no extra headings, the # title line, empty parts ("None"),
#   unfilled [placeholders], [UNKNOWN: who] and [PROPOSAL] (listed as INFO), the rules of each table (states,
#   numbers, proof links, release answers), and lines that may hold a key (never printed).
# Output: "ERROR file:line: ...", "WARN file:line: ...", "INFO file:line: ...", then "<n> errors, <m> warnings".
# Exit codes: 0 no errors (warnings allowed) · 1 errors · 2 usage error, unreadable file, or type 4 / unknown type
set -uo pipefail

usage() { sed -n '2,11p' "$0"; }

type=""
doc=""
while [ $# -gt 0 ]; do
  case "$1" in
    --type) [ $# -ge 2 ] || { echo "--type needs a value (1-9, not 4)"; exit 2; }; type=$2; shift ;;
    --type=*) type=${1#--type=} ;;
    -h|--help) usage; exit 0 ;;
    -*) echo "unknown argument '$1'"; usage; exit 2 ;;
    *) [ -z "$doc" ] || { echo "give one document, got '$doc' and '$1'"; exit 2; }; doc=$1 ;;
  esac
  shift
done
[ -n "$doc" ] || { echo "give the document to check"; usage; exit 2; }

templates="$(cd "$(dirname "$0")/../assets/templates" 2>/dev/null && pwd)" || {
  echo "templates folder not found next to this script (../assets/templates)"; exit 2; }

python3 - "$templates" "$type" "$doc" <<'PY'
import difflib, os, re, sys

tdir, dtype, path = sys.argv[1], sys.argv[2], sys.argv[3]
NAMES = {1: "1-scope.md", 2: "2-requirements.md", 3: "3-decisions.md", 5: "5-card.md", 6: "6-design-note.md",
         7: "7-proof.md", 8: "8-ai-audit.md", 9: "9-release-checklist.md"}
PLAN = "type 4 is the plan spreadsheet (4-plan.xlsx); this script checks the Markdown documents only"

def usage_exit(msg):
    print(msg)
    sys.exit(2)

if dtype:
    if dtype == "4":
        usage_exit(PLAN)
    if not re.fullmatch(r"[1-9]", dtype) or int(dtype) not in NAMES:
        usage_exit("--type must be one of 1 2 3 5 6 7 8 9, got '%s'" % dtype)
    t = int(dtype)
else:
    full = os.path.abspath(path).replace(os.sep, "/")
    base = os.path.basename(full)
    m = re.match(r"([0-9])-", base)
    if base in ("1-scope.md", "2-requirements.md", "3-decisions.md"):
        t = int(base[0])
    elif "/design/" in full and base.endswith(".md"):
        t = 6
    elif "/releases/" in full and base.endswith(".md"):
        t = 9
    elif m:
        t = int(m.group(1))
        if t == 4:
            usage_exit(PLAN)
        if t not in NAMES:
            usage_exit("cannot tell the document type from '%s'; give --type 1-9 (not 4)" % base)
    else:
        usage_exit("cannot tell the document type from '%s'; give --type N (cards 5, proofs 7 and audits 8 "
                   "are GitHub comments saved to a file, so they always need --type)" % base)

def load(p, what):
    try:
        with open(p, encoding="utf-8") as f:
            return f.read().split("\n")
    except (OSError, UnicodeDecodeError) as e:
        usage_exit("cannot read %s '%s': %s" % (what, p, e.__class__.__name__))

tmpl = load(os.path.join(tdir, NAMES[t]), "template")
lines = load(path, "document")
if lines and lines[-1] == "":
    lines.pop()

# --- secrets: checked on every line, code too; a hit line is never printed --------------------------------------
# Every pattern runs in linear time on one line (no nested or unbounded backtracking before a failing part).
SECRET = re.compile(r"gh[pousr]_|github_pat_|sk_live_|sk_test_|rk_live_|sk-ant-|sk-proj-|sk-[A-Za-z0-9_-]{20,}"
                    r"|AKIA[0-9A-Z]{16}|xox[a-z]-|glpat-|-----BEGIN|(?<![\w-])eyJ[\w-]*\.[\w-]+\."
                    r"|(?i:bearer)\s+\S{20,}|(?i:authorization)\s*:|://[^\s/@:]+:[^\s/@]+@"
                    r"|(?i:password|secret|token|api[_-]?key)\s*[:=]\s*[^\s\[]\S{7,}")
flagged = [bool(SECRET.search(l)) for l in lines]
def show(text, ln):
    """Text from line ln for a message; nothing from a line that may hold a key is ever printed."""
    return "(not shown: may hold a key)" if flagged[ln] or SECRET.search(text) else text

out = []  # (kind, line, message)
def add(kind, ln, msg):
    out.append((kind, ln, msg))

# --- structure: code blocks and headings -------------------------------------------------------------------------
def scan(ls):
    """Per line: is it code? Headings outside code as (line index, level, text)."""
    code, heads = [], []
    fence, indented, prev_blank_or_head = None, False, True
    for i, l in enumerate(ls):
        s = l.strip()
        if fence:
            code.append(True)
            if s.startswith(fence):
                fence = None
            prev_blank_or_head = False
            continue
        fm = re.match(r" {0,3}(```|~~~)", l)
        if fm:
            fence = fm.group(1)
            code.append(True); indented = False; prev_blank_or_head = False
            continue
        if re.match(r"( {4}|\t)", l) and s and (indented or prev_blank_or_head):
            code.append(True); indented = True; prev_blank_or_head = False
            continue
        if not s:
            code.append(indented)  # a blank line keeps an indented block open
            prev_blank_or_head = True
            continue
        indented = False
        code.append(False)
        hm = re.match(r" {0,3}(#{1,6})\s", l)
        if hm:  # the text without the closing #s, trimmed with str methods (a regex here was slow on long lines)
            heads.append((i, len(hm.group(1)), l[hm.end():].rstrip().rstrip("#").strip()))
        prev_blank_or_head = bool(hm)
    return code, heads

tcode, theads = scan(tmpl)
code, heads = scan(lines)
loc = lambda i: "%s:%d" % (path, i + 1)
last = max(len(lines) - 1, 0)

first = next((i for i, l in enumerate(lines) if l.strip()), None)
if first is None or not re.match(r"# \S", lines[first]):
    add("ERROR", first or 0, "the document must start with a '# ' title line, as the template does")

t2 = [h[2] for h in theads if h[1] == 2]
d2 = [(i, h) for i, lv, h in heads if lv == 2]
dtexts = [h for _, h in d2]
# An audit comment is the AI's answer (prompt step 5: "Fill in the result tables. Keep the headings."). It may hold
# only "## Result"; "How it works" and "Prompt" are instructions for the auditor, not part of the answer.
if t == 8 and dtexts == ["Result"]:
    t2 = ["Result"]
dset, tset = set(dtexts), set(t2)
sm = difflib.SequenceMatcher(None, t2, dtexts, autojunk=False)
for op, i1, i2, j1, j2 in sm.get_opcodes():
    if op == "equal":
        continue
    pairs = list(zip(range(i1, i2), range(j1, j2))) if op == "replace" else []
    for ti, dj in pairs:
        add("ERROR", d2[dj][0], "heading '## %s' should be '## %s' (keep every heading, its name and order)"
            % (show(dtexts[dj], d2[dj][0]), t2[ti]))
    for ti in range(i1 + len(pairs), i2):
        at = d2[j1][0] if j1 < len(d2) else last
        why = " (it is out of order)" if t2[ti] in dset else ""
        add("ERROR", at, "missing heading '## %s'%s; if a part has nothing, write None" % (t2[ti], why))
    for dj in range(j1 + len(pairs), j2):
        nxt = ("'## %s'" % t2[i2]) if i2 < len(t2) else "no more headings"
        if dtexts[dj] in tset:
            add("ERROR", d2[dj][0], "heading '## %s' is out of order; expected %s here" % (dtexts[dj], nxt))
        else:
            add("ERROR", d2[dj][0], "extra heading '## %s'; do not add headings (expected %s here)"
                % (show(dtexts[dj], d2[dj][0]), nxt))

section = []  # line index -> current ## heading text
h2 = {hi: h for hi, lv, h in heads if lv == 2}
cur = None
for i in range(len(lines)):
    cur = h2.get(i, cur)
    section.append(cur)
bg = t2[1] if t == 3 and len(t2) > 1 else None
for hi, lv, h in heads:
    if lv == 1 and hi != first:
        add("ERROR", hi, "extra title '# %s'; a document has one '# ' title line" % show(h, hi))
    elif lv >= 3:
        if t == 3 and section[hi] == bg and lv == 3 and re.match(r"D\d+:\s*\S", h):
            continue
        if t == 3:
            add("ERROR", hi, "extra heading '%s %s'; only '### D<n>: <question>' under '## %s'"
                % ("#" * lv, show(h, hi), bg))
        else:
            add("ERROR", hi, "extra heading '%s %s'; the template has no such heading" % ("#" * lv, show(h, hi)))

# empty parts: a ## part runs to the next # or ## (its ### count as content); a ### part runs to the next heading.
# filled[k] = non-blank lines before line k, so a part's content is one subtraction; walked back to front once.
filled = [0]
for l in lines:
    filled.append(filled[-1] + (1 if l.strip() else 0))
next_any = next_top = len(lines)
for hi, lv, h in reversed(heads):
    end = next_top if lv == 2 else next_any
    if lv >= 2 and filled[end] == filled[hi + 1]:
        add("ERROR", hi, "'%s %s' is empty; if a part has nothing, write None" % ("#" * lv, show(h, hi)))
    next_any = hi
    if lv <= 2:
        next_top = hi

# --- placeholders, UNKNOWN, PROPOSAL -----------------------------------------------------------------------------
FIXED = {8: {"How it works", "Prompt"}}.get(t, set())  # instructions copied unchanged, not to be filled
BRACKET = re.compile(r"\[([^\[\]]*)\](\()?")
for i, l in enumerate(lines):
    if flagged[i]:
        add("ERROR", i, "this line may hold a key, password or token; not shown. Never include keys")
        continue
    if code[i]:
        continue
    s = re.sub(r"`[^`]*`", "", l)
    s = re.sub(r"^\s*(?:[-*+]|\d+[.)])\s+\[[ xX]\]", "", s)
    if re.match(r"\s*\[[^\]]+\]:\s", s):
        continue
    for m in BRACKET.finditer(s):
        inner, link = m.group(1), m.group(2)
        if link:
            continue
        if inner == "PROPOSAL":
            add("INFO", i, "PROPOSAL %s" % l.strip())
        elif inner.startswith("UNKNOWN"):
            who = re.fullmatch(r"UNKNOWN:\s*(\S.*)", inner)
            if not who:
                add("WARN", i, "'[%s]': say who can answer: [UNKNOWN: who can answer]" % inner)
            add("INFO", i, "UNKNOWN %s" % (who.group(1).strip() if who else inner))
        elif section[i] not in FIXED:
            add("WARN", i, "unfilled: [%s]" % inner)

# --- tables ------------------------------------------------------------------------------------------------------
def cells(l):
    s = l.strip()
    if s.startswith("|"):
        s = s[1:]
    if s.endswith("|") and not s.endswith("\\|"):
        s = s[:-1]
    return [c.strip() for c in re.split(r"(?<!\\)\|", s)]

def tables():
    """Yield (header cells, [(line index, cells)], ## section) for each table outside code."""
    i = 0
    while i < len(lines):
        if not code[i] and lines[i].strip().startswith("|"):
            j = i
            while j < len(lines) and not code[j] and lines[j].strip().startswith("|"):
                j += 1
            rows = [(k, cells(lines[k])) for k in range(i, j)]
            if len(rows) >= 2 and all(re.fullmatch(r":?-{1,}:?", c) for c in rows[1][1] if c):
                yield rows[0][1], rows[2:], section[i]
            i = j
        else:
            i += 1

def value(c):
    """A cell's text; a cell that is only a template placeholder counts as empty."""
    v = c.replace("**", "").strip()
    if re.fullmatch(r"\[(?!UNKNOWN|PROPOSAL\])[^\[\]]*\]", v):
        return ""
    return v

def col(header, name):
    for k, h in enumerate(header):
        if h.replace("**", "").strip().lower().startswith(name.lower()):
            return k
    return None

def get(row, k):
    return row[k] if k is not None and k < len(row) else ""

def shown(v, ln):
    return "'%s'" % show(v, ln) if v else "empty"

if t == 2:
    STATES = ("Not checked", "Not started", "Partly built", "Built")
    PROOF = re.compile(r"http|#\d|\bPR\b|\b[0-9a-fA-F]{7,40}\b")
    seen = {}
    for header, rows, sec in tables():
        cn, cs, ck = col(header, "No."), col(header, "State today"), col(header, "How we know")
        if cn is None or cs is None:
            continue
        ca, cp = col(header, "Asked by"), col(header, "Priority")
        for ln, r in rows:
            no, state, how = value(get(r, cn)), value(get(r, cs)), value(get(r, ck))
            if not re.fullmatch(r"R\d+", no):
                add("ERROR", ln, "requirement number %s must be R and a number, e.g. R4" % shown(get(r, cn), ln))
            elif no in seen:
                add("ERROR", ln, "%s is used twice (also line %d); a number is never used again" % (no, seen[no] + 1))
            else:
                seen[no] = ln
            if state not in STATES:
                add("ERROR", ln, "State today %s must be one of: %s" % (shown(get(r, cs), ln), ", ".join(STATES)))
            elif state != "Not checked" and not how:
                add("ERROR", ln, "State today '%s' needs a link in 'How we know'" % state)
            elif state == "Built" and not PROOF.search(how):
                add("ERROR", ln, "Built needs proof: merged into develop (a link, PR, #number or commit in 'How we know')")
            pr = value(get(r, cp))
            if pr not in ("Must", "Should", "Later"):
                add("ERROR", ln, "Priority %s must be Must, Should or Later" % shown(get(r, cp), ln))
            if not value(get(r, ca)):
                add("ERROR", ln, "'Asked by' is empty: name a person, or write [PROPOSAL]")
        break

if t == 3:
    tq = {}
    for l in tmpl:
        m = re.match(r"\|\s*(D[1-5])\s*\|\s*([^|]*?)\s*\|", l)
        if m:
            tq[m.group(1)] = m.group(2)
    for header, rows, sec in tables():
        cn, cq, cst = col(header, "No."), col(header, "Question"), col(header, "State")
        if cn is None or cq is None:
            continue
        ca, cb = col(header, "Answer and reason"), col(header, "Decided by")
        seen, prev, start = set(), 0, rows[0][0] if rows else last
        for ln, r in rows:
            no, q = value(get(r, cn)), get(r, cq).strip()
            m = re.fullmatch(r"D(\d+)", no)
            if not m:
                add("ERROR", ln, "decision number %s must be D and a number, e.g. D6" % shown(get(r, cn), ln))
            else:
                n = int(m.group(1))
                if no in seen:
                    add("ERROR", ln, "%s is used twice; new rows go at the bottom with the next number" % no)
                elif n <= prev:
                    add("ERROR", ln, "%s comes after D%d; numbers go up, new rows at the bottom" % (no, prev))
                seen.add(no)
                prev = max(prev, n)
                if no in tq and q != tq[no]:
                    add("ERROR", ln, "%s's question was changed; keep: '%s' (old rows are never deleted or "
                        "reworded; add a 'Change:' row)" % (no, tq[no]))
            st = value(get(r, cst))
            if st not in ("Open", "Decided"):
                add("ERROR", ln, "State %s must be Open or Decided" % shown(get(r, cst), ln))
            elif st == "Decided":
                if not value(get(r, ca)):
                    add("ERROR", ln, "Decided needs 'Answer and reason'")
                if not value(get(r, cb)):
                    add("ERROR", ln, "Decided needs 'Decided by, date'")
        for d in sorted(tq, key=lambda x: int(x[1:])):
            if d not in seen:
                add("ERROR", start, "%s is missing: every project answers D1 to D5, and old rows are never deleted" % d)
        break

if t == 5:
    VAGUE = re.compile(r"\b(works well|fast|quickly|properly|user-friendly|easy)\b", re.I)
    for header, rows, sec in tables():
        cr = col(header, "Requirement")
        if cr is not None and sec is None:
            for ln, r in rows:
                req = value(get(r, cr))
                if not re.fullmatch(r"R\d+(\s*,\s*R\d+)*", req):
                    add("ERROR", ln, "Requirement %s must be a requirement number like R4: every card names "
                        "its requirement; if there is none, stop and ask" % shown(get(r, cr), ln))
                size = value(get(r, col(header, "Size")))
                sm_ = re.fullmatch(r"(\d+(?:\.\d+)?)\s*days?", size, re.I)
                if not sm_ or not 0 < float(sm_.group(1)) <= 2:
                    add("WARN", ln, "Size %s: a card fits in two days (write 1 or 2 days, or split it)"
                        % shown(get(r, col(header, "Size")), ln))
        ct = col(header, "Then")
        if ct is not None and sec == "Acceptance criteria":
            for ln, r in rows:
                th = get(r, ct)
                vm = VAGUE.search(th)
                if vm and not re.search(r"\d", th):
                    add("WARN", ln, "'Then' says '%s' without a number; each criterion is a clear pass or fail"
                        % vm.group(1))

if t == 9:
    found = set()
    for header, rows, sec in tables():
        cn, cy = col(header, "No."), col(header, "Yes / No")
        if cn is None or cy is None:
            continue
        for ln, r in rows:
            no = value(get(r, cn))
            if not re.fullmatch(r"\d+", no):
                continue
            found.add(int(no))
            a = get(r, cy).replace("**", "").strip()
            if re.match(r"Not needed\b", a, re.I):
                if not re.sub(r"^Not needed[\s:,.;\-–—]*", "", a, flags=re.I).strip():
                    add("ERROR", ln, "row %s: 'Not needed' needs a reason after it" % no)
            elif re.match(r"No\b", a, re.I):
                add("INFO", ln, "row %s is No. One No is enough to wait" % no)
            elif re.match(r"\[UNKNOWN\b", a, re.I):
                # AI-RULES rule 3: never invent an answer; an open check means the release waits for a person.
                add("WARN", ln, "row %s is not answered yet ([UNKNOWN]); a person answers it before the CTO decides" % no)
            elif not re.match(r"Yes\b", a, re.I):
                add("ERROR", ln, "row %s: the answer must start with Yes, No or Not needed (got %s)"
                    % (no, shown(a, ln)))
    for n in range(1, 14):
        if n not in found:
            add("ERROR", last, "release checklist row %d is missing; rows 1 to 13 stay" % n)

# --- report ------------------------------------------------------------------------------------------------------
order = {"ERROR": 0, "WARN": 0, "INFO": 1}
out.sort(key=lambda x: (order[x[0]], x[1]))
for kind, ln, msg in out:
    print("%s %s: %s" % (kind, loc(ln), msg))
ne = sum(1 for k, _, _ in out if k == "ERROR")
nw = sum(1 for k, _, _ in out if k == "WARN")
print("%d errors, %d warnings" % (ne, nw))
sys.exit(1 if ne else 0)
PY
