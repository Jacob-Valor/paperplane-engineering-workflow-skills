#!/usr/bin/env bash
# Checks a filled 4-plan.xlsx (scope-to-stories template v2) before it is uploaded on the board's Plans page.
# Usage: bash scripts/check-plan.sh <plan.xlsx>
#   Reads the workbook with python3 (standard library only): inline and shared strings, numbers, booleans.
#   Checks: required sheets and the template's row-1 headers (keep the column order); required (*) columns;
#   unique IDs; references (Epic -> Milestone, Story -> Epic, criterion -> Story, Parent story and Depends on
#   name stories listed above); values from the Lists sheet; real AD dates (2020-2100), end not before start;
#   board ids (DEMO-12) not importable; Spike time limits; every story has a criterion; no cell holds a key
#   (never printed); cells within Excel's last cell XFD1048576.
#   Warns: owner email that is not an email, Source without a requirement number (R4), vague Then without a number.
# Output: ERROR/WARN <Sheet!A5 or Sheet row N>: <message>, an INFO line with counts, then "<n> errors, <m> warnings".
# Exit codes: 0 no errors (warnings allowed) · 1 errors found · 2 usage error, missing or unreadable file, not an xlsx,
#   a broken file inside it, or more than 50 MB in one file inside it (200 MB in all)
set -uo pipefail

usage() { sed -n '2,13p' "$0"; }

case "${1:-}" in
  -h|--help) usage; exit 0 ;;
esac
if [ $# -ne 1 ] || [ -z "$1" ]; then usage >&2; exit 2; fi
if [ ! -f "$1" ] || [ ! -r "$1" ]; then echo "check-plan: cannot read $1" >&2; exit 2; fi
command -v python3 >/dev/null 2>&1 || { echo "check-plan: python3 is required" >&2; exit 2; }

python3 - "$1" <<'PY'
import datetime
import re
import sys
import zipfile
import zlib
import xml.etree.ElementTree as ET

PATH = sys.argv[1]

HEADERS = {
    "Milestones": ["Milestone ID *", "Title *", "Goal *", "Start date *", "End date *", "Owner email", "Notes"],
    "Epics": ["Epic ID *", "Milestone ID *", "Title *", "Area *", "Description", "Owner email"],
    "Stories": ["Story ID *", "Epic ID *", "Parent story", "Type *", "Title *", "Description *", "Area *",
                "Priority *", "Estimate (points)", "Who can do it *", "Depends on", "Time limit (days)",
                "Source *", "Notes"],
    "Acceptance criteria": ["Story ID *", "AC # *", "Given *", "When *", "Then *", "How it is checked *",
                            "Evidence expected"],
}
REQUIRED_SHEETS = ["How to use", "Milestones", "Epics", "Stories", "Acceptance criteria", "AI prompt", "Lists"]
BOARD_ID = re.compile(r"^[A-Z]+-\d+$")
REQ_NO = re.compile(r"\bR\d+\b")
EMAIL = re.compile(r"^[^@\s]+@[^@\s]+\.[^@\s]+$")
VAGUE = re.compile(r"\b(works well|fast|quickly|properly|user-friendly|easy|nice|good)\b", re.I)
# The same key patterns as check-doc.sh; a matching value is never printed.
SECRET = re.compile(r"gh[pousr]_|github_pat_|sk_live_|sk_test_|rk_live_|sk-ant-|sk-proj-|sk-[A-Za-z0-9_-]{20,}"
                    r"|AKIA[0-9A-Z]{16}|xox[a-z]-|glpat-|-----BEGIN|(?<![\w-])eyJ[\w-]*\.[\w-]+\."
                    r"|(?i:bearer)\s+\S{20,}|(?i:authorization)\s*:|://[^\s/@:]+:[^\s/@]+@"
                    r"|(?i:password|secret|token|api[_-]?key)\s*[:=]\s*[^\s\[]\S{7,}")
MAX_COLS, MAX_ROWS = 16384, 1048576  # Excel's last cell is XFD1048576
MAX_MEMBER, MAX_TOTAL = 50 << 20, 200 << 20  # uncompressed bytes: one file in the workbook, and all of them
# What a broken or hostile workbook raises while it is read; reported by type only, never with its text.
UNREADABLE = (zipfile.BadZipFile, zlib.error, RuntimeError, NotImplementedError, ValueError, EOFError, KeyError,
              TypeError, ET.ParseError, OSError)

errors = []
warnings = []


def err(loc, msg):
    errors.append(1)
    print(f"ERROR {loc}: {msg}")


def warn(loc, msg):
    warnings.append(1)
    print(f"WARN {loc}: {msg}")


def fail_read(msg):
    print(f"check-plan: {PATH}: {msg}", file=sys.stderr)
    sys.exit(2)


def local(tag):
    return tag.rsplit("}", 1)[-1]


def children(el, name):
    return [c for c in el if local(c.tag) == name]


def text_of(el):
    """Text of a shared string <si> or inline <is>: plain <t> or rich-text runs <r><t>; phonetic <rPh> skipped."""
    out = []
    for c in el:
        n = local(c.tag)
        if n == "t":
            out.append(c.text or "")
        elif n == "r":
            for t in children(c, "t"):
                out.append(t.text or "")
    return "".join(out)


def kind(e):
    return "zlib.error" if isinstance(e, zlib.error) else type(e).__name__


def row_number(text):
    """A row number from the file; MAX_ROWS + 1 for one beyond Excel. Not a number: ValueError."""
    if not (text.isascii() and text.isdigit()):
        raise ValueError
    return int(text) if len(text) <= 7 else MAX_ROWS + 1


def col_index(ref):
    """Column index (A = 0) of a cell reference like B7; MAX_COLS for one beyond XFD1048576."""
    m = re.fullmatch(r"([A-Za-z]+)([0-9]+)", ref)
    if not m:
        raise ValueError
    letters = m.group(1).upper()
    if len(letters) > 3 or row_number(m.group(2)) > MAX_ROWS:
        return MAX_COLS
    n = 0
    for ch in letters:
        n = n * 26 + (ord(ch) - 64)
    return min(n - 1, MAX_COLS)


def col_letter(i):
    s = ""
    i += 1
    while i:
        i, r = divmod(i - 1, 26)
        s = chr(65 + r) + s
    return s


def short(v):
    """Every value from the file goes through here before it is printed: keys hidden, long text cut."""
    if SECRET.search(v):
        return "(not shown: may hold a key)"
    v = v.replace("\n", " ")
    return v if len(v) <= 60 else v[:57] + "..."


def member(name):
    """A file inside the workbook, read only up to MAX_MEMBER bytes."""
    info = zf.getinfo(name)
    if info.file_size > MAX_MEMBER:
        fail_read(f"a file inside the workbook is larger than {MAX_MEMBER >> 20} MB")
    with zf.open(info) as f:
        data = f.read(MAX_MEMBER + 1)
    if len(data) > MAX_MEMBER:
        fail_read(f"a file inside the workbook is larger than {MAX_MEMBER >> 20} MB")
    return data


try:
    zf = zipfile.ZipFile(PATH)
    if sum(i.file_size for i in zf.infolist()) > MAX_TOTAL:
        fail_read(f"the files inside the workbook hold more than {MAX_TOTAL >> 20} MB in total")
    names = set(zf.namelist())
    if "xl/workbook.xml" not in names:
        fail_read("not an Excel workbook (no xl/workbook.xml)")
    wb = ET.fromstring(member("xl/workbook.xml"))
    rels_xml = ET.fromstring(member("xl/_rels/workbook.xml.rels"))
    shared = []
    if "xl/sharedStrings.xml" in names:
        shared = [text_of(si) for si in children(ET.fromstring(member("xl/sharedStrings.xml")), "si")]
except UNREADABLE as e:
    fail_read(f"not a readable xlsx ({kind(e)})")

date1904 = any(local(c.tag) == "workbookPr" and c.get("date1904", "").lower() in ("1", "true") for c in wb)
rels = {}
for r in rels_xml:
    target = r.get("Target", "")
    target = target.lstrip("/") if target.startswith("/") else "xl/" + target
    rels[r.get("Id")] = target
sheet_files = {}
for sheets in children(wb, "sheets"):
    for s in children(sheets, "sheet"):
        rid = next((v for k, v in s.attrib.items() if local(k) == "id"), None)
        sheet_files[s.get("name")] = rels.get(rid)


class Cell:
    __slots__ = ("text", "numeric", "num")

    def __init__(self, text, numeric=False, num=None):
        self.text, self.numeric, self.num = text, numeric, num


EMPTY = Cell("")


bad_refs = False


def read_sheet(name):
    """{row number: {column index: Cell}} with every cell's displayed value as text (numbers without '.0')."""
    try:
        return sheet_rows(name, ET.fromstring(member(sheet_files.get(name))))
    except UNREADABLE as e:
        fail_read(f"sheet '{name}' cannot be read ({kind(e)})")


def beyond(where, msg):
    global bad_refs
    bad_refs = True
    err(where, msg)


def sheet_rows(name, root):
    rows = {}
    rn = 0
    for data in children(root, "sheetData"):
        for row in children(data, "row"):
            rn = row_number(row.get("r")) if row.get("r") else rn + 1
            if rn > MAX_ROWS:
                beyond(f"{name} row {short(row.get('r') or str(rn))}",
                       f"row number is beyond the last Excel row {MAX_ROWS}")
                return rows
            cells = {}
            ci = -1
            for c in children(row, "c"):
                ci = col_index(c.get("r")) if c.get("r") else ci + 1
                if ci >= MAX_COLS:
                    ref = c.get("r") or f"column {ci + 1}"
                    beyond(f"{name} row {rn}", f"cell reference '{short(ref)}' is beyond the last Excel cell XFD{MAX_ROWS}")
                    break
                t = c.get("t", "n")
                v = next((x.text or "" for x in children(c, "v")), None)
                if t == "inlineStr":
                    cell = Cell(next((text_of(x) for x in children(c, "is")), ""))
                elif t == "s":
                    try:
                        cell = Cell(shared[int(v)])
                    except (TypeError, ValueError, IndexError):
                        cell = EMPTY
                elif t == "b":
                    cell = Cell("TRUE" if v == "1" else "FALSE") if v is not None else EMPTY
                elif t in ("str", "e"):
                    cell = Cell(v or "")
                elif v is None or v == "":
                    cell = EMPTY
                else:
                    try:
                        num = float(v)
                    except ValueError:
                        cell = Cell(v)
                    else:
                        cell = Cell(str(int(num)) if num.is_integer() else v, True, num)
                cells[ci] = cell
            rows[rn] = cells
    return rows


def val(cells, i):
    return cells.get(i, EMPTY).text.strip()


missing = [s for s in REQUIRED_SHEETS if s not in sheet_files]
for s in missing:
    err(s, "required sheet is missing; start from the template 4-plan.xlsx and keep its sheets")
sheets = {s: read_sheet(s) for s in REQUIRED_SHEETS if s in sheet_files}
for s in list(HEADERS) + ["Lists"]:
    for r, cells in sorted(sheets.get(s, {}).items()):
        for i, c in sorted(cells.items()):
            if SECRET.search(c.text):
                err(f"{s}!{col_letter(i)}{r}", "this cell may hold a key, password or token; not shown. Never include keys")

bad_headers = False
for s, want in HEADERS.items():
    if s not in sheets:
        continue
    row1 = sheets[s].get(1, {})
    width = max([i + 1 for i, c in row1.items() if c.text.strip()] + [0])
    got = [val(row1, i) for i in range(width)]
    for i in range(max(len(want), len(got))):
        w = want[i] if i < len(want) else ""
        g = got[i] if i < len(got) else ""
        if w != g:
            bad_headers = True
            what = f"header is '{short(g)}', the template has '{w}'" if w else f"extra column '{short(g)}'"
            if not g:
                what = f"header is empty, the template has '{w}'"
            err(f"{s}!{col_letter(i)}1", f"{what}; keep the column order and names of the template")

if missing or bad_headers or bad_refs:
    print(f"{len(errors)} errors, {len(warnings)} warnings")
    sys.exit(1)

lists = sheets["Lists"]


def list_col(i):
    return [val(cells, i) for r, cells in sorted(lists.items()) if r >= 2 and val(cells, i)]


AREAS, TYPES, PRIORITIES, ESTIMATES, WHO, CHECKS = (list_col(i) for i in range(6))


def data_rows(s):
    """(row number, cells) for rows 3+ that have any value."""
    for r, cells in sorted(sheets[s].items()):
        if r >= 3 and any(c.text.strip() for c in cells.values()):
            yield r, cells


def required(s, r, cells):
    """ERROR for each empty * column; returns the row as {header without ' *': text}."""
    row = {}
    for i, h in enumerate(HEADERS[s]):
        name = h[:-2] if h.endswith(" *") else h
        row[name] = val(cells, i)
        if h.endswith(" *") and not row[name]:
            err(f"{s}!{col_letter(i)}{r}", f"{name} is required")
    return row


def loc(s, header, r):
    return f"{s}!{col_letter(HEADERS[s].index(header))}{r}"


def one_of(s, r, header, value, allowed, listname):
    if value and value not in allowed:
        err(loc(s, header, r), f"'{short(value)}' is not in the Lists sheet ({listname}: {', '.join(map(short, allowed))})")


def check_owner(s, r, value):
    if value and not EMAIL.match(value):
        warn(loc(s, "Owner email", r),
             f"'{short(value)}' is not an email; a name instead of an email is shown as a warning and leaves the owner empty")


def as_date(s, r, header, cell):
    """The cell's date, or None after an ERROR. Real dates are numeric cells (Excel serials)."""
    where = loc(s, header, r)
    name = header[:-2]
    text = cell.text.strip()
    if not text:
        return None
    if not cell.numeric:
        hint = ""
        m = re.search(r"\b(\d{4})\b", text)
        if m and int(m.group(1)) > 2100:
            hint = f"; year {m.group(1)} is not AD, use AD (Buddhist year minus 543)"
        err(where, f"{name} '{short(text)}' is date as text; enter a real date (AD){hint}")
        return None
    base = datetime.date(1904, 1, 1) if date1904 else datetime.date(1899, 12, 30)
    try:
        d = base + datetime.timedelta(days=int(cell.num))
    except (OverflowError, ValueError):
        d = None
    if d is None or not 2020 <= d.year <= 2100:
        year = d.year if d else "beyond 9999"
        hint = "; use AD (Buddhist year minus 543)" if d is None or d.year > 2100 else ""
        err(where, f"{name} year {year} is outside 2020-2100{hint}")
        return None
    return d


# Milestones
milestones = set()
n_milestones = 0
for r, cells in data_rows("Milestones"):
    n_milestones += 1
    row = required("Milestones", r, cells)
    mid = row["Milestone ID"]
    if mid:
        if mid in milestones:
            err(loc("Milestones", "Milestone ID *", r), f"Milestone ID '{short(mid)}' is used twice; IDs must be unique")
        milestones.add(mid)
    start = as_date("Milestones", r, "Start date *", cells.get(3, EMPTY))
    end = as_date("Milestones", r, "End date *", cells.get(4, EMPTY))
    if start and end and end < start:
        err(loc("Milestones", "End date *", r), f"End date {end.isoformat()} is before Start date {start.isoformat()}")
    check_owner("Milestones", r, row["Owner email"])

# Epics
epics = set()
n_epics = 0
for r, cells in data_rows("Epics"):
    n_epics += 1
    row = required("Epics", r, cells)
    eid = row["Epic ID"]
    if eid:
        if eid in epics:
            err(loc("Epics", "Epic ID *", r), f"Epic ID '{short(eid)}' is used twice; IDs must be unique")
        epics.add(eid)
    if row["Milestone ID"] and row["Milestone ID"] not in milestones:
        err(loc("Epics", "Milestone ID *", r), f"Milestone ID '{short(row['Milestone ID'])}' is not on the Milestones sheet")
    one_of("Epics", r, "Area *", row["Area"], AREAS, "Area")
    check_owner("Epics", r, row["Owner email"])

# Stories
stories = {}  # Story ID -> (row, Type)
type_counts = {}
n_stories = 0
for r, cells in data_rows("Stories"):
    n_stories += 1
    row = required("Stories", r, cells)
    sid, typ = row["Story ID"], row["Type"]
    if typ:
        type_counts[typ] = type_counts.get(typ, 0) + 1
    if sid and BOARD_ID.match(sid):
        err(loc("Stories", "Story ID *", r),
            f"'{sid}' is a board id; board ids cannot be imported yet; give new stories new ids (S1, S2 ...)")
    if sid and sid in stories:
        err(loc("Stories", "Story ID *", r), f"Story ID '{short(sid)}' is used twice; IDs must be unique")
    if row["Epic ID"] and row["Epic ID"] not in epics:
        err(loc("Stories", "Epic ID *", r), f"Epic ID '{short(row['Epic ID'])}' is not on the Epics sheet")
    one_of("Stories", r, "Type *", typ, TYPES, "Type")
    one_of("Stories", r, "Area *", row["Area"], AREAS, "Area")
    one_of("Stories", r, "Priority *", row["Priority"], PRIORITIES, "Priority")
    one_of("Stories", r, "Who can do it *", row["Who can do it"], WHO, "Who")
    one_of("Stories", r, "Estimate (points)", row["Estimate (points)"], ESTIMATES, "Estimate")
    parent = row["Parent story"]
    if parent:
        where = loc("Stories", "Parent story", r)
        if typ != "Task":
            err(where, f"Parent story is only for a Task; this row's Type is '{short(typ)}'")
        elif parent not in stories:
            err(where, f"Parent story '{short(parent)}' is not a story listed above this row")
        elif stories[parent][1] != "Story":
            err(where, f"Parent story '{short(parent)}' is a {short(stories[parent][1]) or 'row without a Type'}, not a Story")
    for dep in (d.strip() for d in row["Depends on"].split(",")):
        if dep and dep not in stories:
            err(loc("Stories", "Depends on", r), f"Depends on '{short(dep)}' is not a story listed above this row")
    limit = row["Time limit (days)"]
    if typ == "Spike":
        try:
            ok = float(limit) > 0
        except ValueError:
            ok = False
        if not ok:
            err(loc("Stories", "Time limit (days)", r),
                "a Spike needs a time limit in days" if not limit else f"Time limit '{short(limit)}' is not a number of days")
    elif limit:
        err(loc("Stories", "Time limit (days)", r), f"Time limit is only for a Spike; this row's Type is '{short(typ)}'")
    if row["Source"] and not REQ_NO.search(row["Source"]):
        warn(loc("Stories", "Source *", r),
             f"Source '{short(row['Source'])}' has no requirement number; every story names the requirement it comes from, e.g. R4")
    if sid and sid not in stories:
        stories[sid] = (r, typ)

# Acceptance criteria
n_criteria = 0
has_criteria = set()
ac_numbers = set()
for r, cells in data_rows("Acceptance criteria"):
    n_criteria += 1
    row = required("Acceptance criteria", r, cells)
    sid, no = row["Story ID"], row["AC #"]
    if sid:
        if sid in stories:
            has_criteria.add(sid)
        else:
            err(loc("Acceptance criteria", "Story ID *", r), f"Story ID '{short(sid)}' is not on the Stories sheet")
    if no:
        if not re.fullmatch(r"[1-9]\d*", no):
            err(loc("Acceptance criteria", "AC # *", r), f"AC # '{short(no)}' is not a positive whole number")
        elif (sid, no) in ac_numbers:
            err(loc("Acceptance criteria", "AC # *", r), f"AC # {no} is used twice for story '{short(sid)}'")
        else:
            ac_numbers.add((sid, no))
    one_of("Acceptance criteria", r, "How it is checked *", row["How it is checked"], CHECKS, "Check")
    then = row["Then"]
    m = VAGUE.search(then)
    if m and not re.search(r"\d", then):
        warn(loc("Acceptance criteria", "Then *", r),
             f"Then uses the vague word '{m.group(1)}' without a number; say what is measured, e.g. within 2 seconds")

for sid, (r, _) in stories.items():
    if sid not in has_criteria:
        err(loc("Stories", "Story ID *", r), f"story '{short(sid)}' has no acceptance criterion; every story needs at least one")

if not n_milestones:
    if not n_epics and not n_stories and not n_criteria:
        err("Milestones row 3", "plan is empty; fill Milestones, Epics, Stories and Acceptance criteria from row 3")
    else:
        err("Milestones row 3", "no milestones; every epic belongs to a milestone")

by_type = ", ".join(f"{short(t)} {type_counts[t]}" for t in TYPES + sorted(set(type_counts) - set(TYPES)) if t in type_counts)
print(f"INFO {n_milestones} milestones, {n_epics} epics, {n_stories} stories"
      f"{' (' + by_type + ')' if by_type else ''}, {n_criteria} criteria")
print(f"{len(errors)} errors, {len(warnings)} warnings")
sys.exit(1 if errors else 0)
PY
