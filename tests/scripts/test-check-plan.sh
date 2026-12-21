#!/usr/bin/env bash
# Behaviour tests for the team-templates skill's check-plan.sh. Run: bash tests/scripts/run.sh
set -u
here=$(cd "$(dirname "$0")/../.." && pwd)
S="$here/skills/paperplane-team-templates/scripts"
T="$here/skills/paperplane-team-templates/assets/templates/4-plan.xlsx"
out=/tmp/pp-test-out.$$; err=/tmp/pp-test-err.$$
pass=0; fail=0
# limit <seconds> <cmd...>: run with a time limit. macOS has no GNU `timeout`; perl's alarm kills the
# command (exit 142) so a hang fails the test instead of the job.
limit() {
  local s=$1; shift
  if command -v timeout >/dev/null 2>&1; then timeout "$s" "$@"
  elif command -v gtimeout >/dev/null 2>&1; then gtimeout "$s" "$@"
  else perl -e 'alarm shift; exec @ARGV or exit 127' "$s" "$@"; fi
}
expect() { # expect <name> <wanted-exit> <cmd...>   (stdout in $out, stderr in $err)
  local name=$1 want=$2; shift 2
  "$@" >"$out" 2>"$err"; local got=$?
  if [ "$got" -eq "$want" ]; then pass=$((pass+1)); echo "ok   $name"
  else fail=$((fail+1)); echo "FAIL $name: exit $got, wanted $want"; sed 's/^/     /' "$out" "$err"; fi
}
has() { # has <name> <fixed text expected in $out>
  if grep -qF -- "$2" "$out"; then pass=$((pass+1)); echo "ok   $1"
  else fail=$((fail+1)); echo "FAIL $1: no '$2' in output"; sed 's/^/     /' "$out"; fi
}
lacks() { # lacks <name> <fixed text not expected in $out>
  if grep -qF -- "$2" "$out"; then fail=$((fail+1)); echo "FAIL $1: unexpected '$2'"; sed 's/^/     /' "$out"
  else pass=$((pass+1)); echo "ok   $1"; fi
}
has_err() { # has_err <name> <fixed text expected in $err>
  if grep -qF -- "$2" "$err"; then pass=$((pass+1)); echo "ok   $1"
  else fail=$((fail+1)); echo "FAIL $1: no '$2' on stderr"; sed 's/^/     /' "$err"; fi
}

work=$(mktemp -d); trap 'rm -rf "$work" "$out" "$err"' EXIT

# mk <file> [--shared] [python statements editing plan/cells/drop]: a copy of the template with rows 3+ rewritten.
# plan[sheet] is a list of rows (str = text cell, int/float = number cell, D("YYYY-MM-DD") = real date, "" = empty);
# cells[sheet]["A10"] = value sets one cell (any row); drop = [sheet names] removes sheets.
# --shared saves every text cell (headers too) as shared strings with rich-text runs, and relative rels targets,
# the way Excel re-saves a file.
cat >"$work/mk.py" <<'PY'
import datetime, re, sys, zipfile
import xml.etree.ElementTree as ET
M = "http://schemas.openxmlformats.org/spreadsheetml/2006/main"
ET.register_namespace("", M)
ET.register_namespace("r", "http://schemas.openxmlformats.org/officeDocument/2006/relationships")
src, dst, shared_mode, code = sys.argv[1], sys.argv[2], sys.argv[3] == "1", sys.argv[4]
class D:
    def __init__(self, s): self.serial = (datetime.date.fromisoformat(s) - datetime.date(1899, 12, 30)).days
plan = {
    "Milestones": [["M1", "Board core", "The board shows cards", D("2027-01-04"), D("2027-01-29"), "lead@example.com", ""]],
    "Epics": [["E1", "M1", "Sign-in and people", "Backend", "", "lead@example.com"]],
    "Stories": [
        ["S1", "E1", "", "Story", "Link a second email", "As an admin, I want...", "Backend", "P1 high", 3, "Either", "", "", "Requirement R6", ""],
        ["S2", "E1", "S1", "Task", "Add the email column", "Migration", "Backend", "P2 normal", "2", "AI", "S1", "", "R6", ""],
        ["S3", "E1", "", "Spike", "Research SSO", "Which provider?", "Web admin", "P2 normal", "", "Human", "S1, S2", 3, "R7", ""],
        ["S4", "E1", "", "Bug", "Fix the login loop", "As a user...", "Web front end", "P0 critical", 1, "Human", "", "", "R8", ""],
    ],
    "Acceptance criteria": [
        ["S1", 1, "a person signed in with Gmail", "an admin links an office email", "the office email opens the same person", "Automated test", ""],
        ["S1", 2, "a linked email", "the admin removes it", "sign-in with it is refused", "Manual", ""],
        ["S2", 1, "the migration ran", "the table is read", "it has an email column", "Automated test", ""],
        ["S3", "1", "the questions", "the research ends", "the answer names a provider and its cost per user", "AI review then human", ""],
        ["S4", 1, "a signed-out user", "they sign in", "they land on the board within 2 seconds", "Manual", ""],
    ],
}
cells = {}
drop = []
exec(code)
zin = zipfile.ZipFile(src)
files = {n: zin.read(n) for n in zin.namelist()}
wb = ET.fromstring(files["xl/workbook.xml"])
rels = ET.fromstring(files["xl/_rels/workbook.xml.rels"])
target = {r.get("Id"): r.get("Target").lstrip("/") for r in rels}
sheets = wb.find(f"{{{M}}}sheets")
path = {}
for s in list(sheets):
    if s.get("name") in drop:
        sheets.remove(s)
    else:
        path[s.get("name")] = target[s.get("{http://schemas.openxmlformats.org/officeDocument/2006/relationships}id")]
files["xl/workbook.xml"] = ET.tostring(wb)
strings = []
def col(i):
    s = ""
    i += 1
    while i:
        i, r = divmod(i - 1, 26); s = chr(65 + r) + s
    return s
def put(row, ref, v):
    for c in row.findall(f"{{{M}}}c"):
        if c.get("r") == ref: row.remove(c)
    if v == "": return
    c = ET.SubElement(row, f"{{{M}}}c", r=ref)
    if isinstance(v, D): v = v.serial
    if isinstance(v, (int, float)):
        ET.SubElement(c, f"{{{M}}}v").text = str(v)
    else:
        c.set("t", "inlineStr"); ET.SubElement(ET.SubElement(c, f"{{{M}}}is"), f"{{{M}}}t").text = v
for name, p in path.items():
    root = ET.fromstring(files[p])
    data = root.find(f"{{{M}}}sheetData")
    if name in plan:
        for row in list(data):
            if int(row.get("r")) >= 3: data.remove(row)
        for i, values in enumerate(plan[name]):
            row = ET.SubElement(data, f"{{{M}}}row", r=str(i + 3))
            for j, v in enumerate(values): put(row, f"{col(j)}{i + 3}", v)
    for ref, v in cells.get(name, {}).items():
        rn = int(re.sub(r"[A-Z]", "", ref))
        row = next((x for x in data if int(x.get("r")) == rn), None)
        if row is None: row = ET.SubElement(data, f"{{{M}}}row", r=str(rn))
        put(row, ref, v)
    if shared_mode:
        for c in root.iter(f"{{{M}}}c"):
            if c.get("t") == "inlineStr":
                t = c.find(f"{{{M}}}is")
                text = "".join(x.text or "" for x in t.iter(f"{{{M}}}t")) if t is not None else ""
                for x in list(c): c.remove(x)
                if text:
                    c.set("t", "s"); ET.SubElement(c, f"{{{M}}}v").text = str(len(strings)); strings.append(text)
                else:
                    del c.attrib["t"]
    files[p] = ET.tostring(root)
if shared_mode:
    sst = ET.Element(f"{{{M}}}sst", count=str(len(strings)), uniqueCount=str(len(strings)))
    for i, s in enumerate(strings):
        si = ET.SubElement(sst, f"{{{M}}}si")
        if i % 2 and len(s) > 1:  # rich text: two runs, plus a phonetic run that is not part of the text
            for part in (s[:1], s[1:]):
                ET.SubElement(ET.SubElement(si, f"{{{M}}}r"), f"{{{M}}}t").text = part
            ET.SubElement(ET.SubElement(si, f"{{{M}}}rPh", sb="0", eb="1"), f"{{{M}}}t").text = "zz"
        else:
            ET.SubElement(si, f"{{{M}}}t").text = s
    files["xl/sharedStrings.xml"] = ET.tostring(sst)
    for r in rels: r.set("Target", r.get("Target").replace("/xl/", ""))
    ET.SubElement(rels, "{http://schemas.openxmlformats.org/package/2006/relationships}Relationship",
                  Id="rIdSST", Target="sharedStrings.xml",
                  Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/sharedStrings")
    files["xl/_rels/workbook.xml.rels"] = ET.tostring(rels)
    ct = files["[Content_Types].xml"].decode()
    files["[Content_Types].xml"] = ct.replace("</Types>", '<Override PartName="/xl/sharedStrings.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sharedStrings+xml"/></Types>').encode()
with zipfile.ZipFile(dst, "w", zipfile.ZIP_DEFLATED) as z:
    for n, b in files.items(): z.writestr(n, b)
PY
mk() { # mk <name> [--shared] [python]  -> $work/<name>.xlsx
  local name=$1 shared=0; shift
  if [ "${1:-}" = --shared ]; then shared=1; shift; fi
  python3 "$work/mk.py" "$T" "$work/$name.xlsx" "$shared" "${1:-}" || { echo "fixture $name failed"; exit 1; }
}
chk() { bash "$S/check-plan.sh" "$@"; }

# Valid plans
mk valid
expect "valid plan" 0 chk "$work/valid.xlsx"
has    "valid: counts" "INFO 1 milestones, 1 epics, 4 stories (Story 1, Task 1, Spike 1, Bug 1), 5 criteria"
has    "valid: no errors or warnings" "0 errors, 0 warnings"
mk shared --shared
expect "valid plan saved by Excel (shared strings, rich text, numeric dates)" 0 chk "$work/shared.xlsx"
has    "shared: same counts" "INFO 1 milestones, 1 epics, 4 stories (Story 1, Task 1, Spike 1, Bug 1), 5 criteria"
has    "shared: no errors or warnings" "0 errors, 0 warnings"
mk shared-bad --shared 'plan["Stories"][0][3] = "Feature"; plan["Milestones"][0][3] = "2027-01-04"'
expect "shared strings: errors still found" 1 chk "$work/shared-bad.xlsx"
has    "shared strings: type checked" "Stories!D3: 'Feature' is not in the Lists sheet"
has    "shared strings: text date found" "Milestones!D3: Start date '2027-01-04' is date as text"

# Empty template, sheets and headers
expect "empty template" 1 chk "$T"
has    "empty template: plan is empty" "ERROR Milestones row 3: plan is empty"
lacks  "empty template: headers match the template" "keep the column order"
has    "empty template: summary" "1 errors, 0 warnings"
mk no-lists 'drop = ["Lists"]'
expect "missing sheet" 1 chk "$work/no-lists.xlsx"
has    "missing sheet: named" "ERROR Lists: required sheet is missing"
mk swapped 'cells["Stories"] = {"C1": "Type *", "D1": "Parent story"}'
expect "columns swapped" 1 chk "$work/swapped.xlsx"
has    "columns swapped: header error" "ERROR Stories!C1: header is 'Type *', the template has 'Parent story'; keep the column order"
mk extra-col 'cells["Epics"] = {"G1": "Budget"}'
expect "extra column" 1 chk "$work/extra-col.xlsx"
has    "extra column: named" "ERROR Epics!G1: extra column 'Budget'"
mk spaced 'cells["Epics"] = {"A1": "  Epic ID *  "}'
expect "header compared after trimming" 0 chk "$work/spaced.xlsx"

# Required columns
mk no-goal 'plan["Milestones"][0][2] = ""'
expect "required column empty" 1 chk "$work/no-goal.xlsx"
has    "required column: cell named" "ERROR Milestones!C3: Goal is required"
mk notes-empty 'plan["Milestones"][0][6] = ""; plan["Stories"][0][13] = ""'
expect "optional columns may be empty" 0 chk "$work/notes-empty.xlsx"

# Milestones
mk dup-m 'plan["Milestones"].append(["M1", "Again", "Goal", D("2027-02-01"), D("2027-02-26"), "", ""])'
expect "milestone id twice" 1 chk "$work/dup-m.xlsx"
has    "milestone id twice: second row" "ERROR Milestones!A4: Milestone ID 'M1' is used twice"
mk text-date 'plan["Milestones"][0][4] = "29/01/2027"'
expect "date as text" 1 chk "$work/text-date.xlsx"
has    "date as text: message" "ERROR Milestones!E3: End date '29/01/2027' is date as text"
mk be-year 'plan["Milestones"][0][3] = D("2570-01-04"); plan["Milestones"][0][4] = D("2570-01-29")'
expect "Buddhist-era year" 1 chk "$work/be-year.xlsx"
has    "Buddhist-era year: use AD" "ERROR Milestones!D3: Start date year 2570 is outside 2020-2100; use AD"
mk be-text 'plan["Milestones"][0][3] = "4/1/2570"'
expect "Buddhist-era year as text" 1 chk "$work/be-text.xlsx"
has    "Buddhist-era text: use AD" "is not AD, use AD"
mk old-year 'plan["Milestones"][0][3] = D("2019-12-31")'
expect "year before 2020" 1 chk "$work/old-year.xlsx"
has    "year before 2020: message" "Start date year 2019 is outside 2020-2100"
mk backwards 'plan["Milestones"][0][4] = D("2027-01-03")'
expect "end before start" 1 chk "$work/backwards.xlsx"
has    "end before start: message" "ERROR Milestones!E3: End date 2027-01-03 is before Start date 2027-01-04"
mk same-day 'plan["Milestones"][0][4] = D("2027-01-04")'
expect "one-day milestone" 0 chk "$work/same-day.xlsx"
mk name-owner 'plan["Milestones"][0][5] = "Somchai"; plan["Epics"][0][5] = "Noy at example.com"'
expect "owner name instead of email: warning only" 0 chk "$work/name-owner.xlsx"
has    "owner name: milestone warning" "WARN Milestones!F3: 'Somchai' is not an email"
has    "owner name: epic warning" "WARN Epics!F3: 'Noy at example.com' is not an email"
has    "owner name: summary" "0 errors, 2 warnings"

# Epics
mk dup-e 'plan["Epics"].append(["E1", "M1", "Again", "Backend", "", ""])'
expect "epic id twice" 1 chk "$work/dup-e.xlsx"
has    "epic id twice: message" "ERROR Epics!A4: Epic ID 'E1' is used twice"
mk e-no-m 'plan["Epics"][0][1] = "M9"'
expect "epic milestone unknown" 1 chk "$work/e-no-m.xlsx"
has    "epic milestone unknown: message" "ERROR Epics!B3: Milestone ID 'M9' is not on the Milestones sheet"
mk e-area 'plan["Epics"][0][3] = "Payments"'
expect "epic area not in Lists" 1 chk "$work/e-area.xlsx"
has    "epic area: message" "ERROR Epics!D3: 'Payments' is not in the Lists sheet (Area:"
mk own-area 'plan["Epics"][0][3] = "Payments"; cells["Lists"] = {"A10": "Payments"}'
expect "area added to the file's own Lists sheet" 0 chk "$work/own-area.xlsx"

# Stories
mk board-id 'plan["Stories"][0][0] = "DEMO-12"; plan["Stories"][1][2] = "DEMO-12"; plan["Stories"][1][10] = "DEMO-12"; plan["Stories"][2][10] = "DEMO-12"; [r.__setitem__(0, "DEMO-12") for r in plan["Acceptance criteria"][:2]]'
expect "board id as Story ID" 1 chk "$work/board-id.xlsx"
has    "board id: message" "ERROR Stories!A3: 'DEMO-12' is a board id; board ids cannot be imported yet; give new stories new ids"
has    "board id: only that error" "1 errors, 0 warnings"
mk dup-s 'plan["Stories"].append(list(plan["Stories"][3]))'
expect "story id twice" 1 chk "$work/dup-s.xlsx"
has    "story id twice: message" "ERROR Stories!A7: Story ID 'S4' is used twice"
mk s-no-e 'plan["Stories"][3][1] = "E7"'
expect "story epic unknown" 1 chk "$work/s-no-e.xlsx"
has    "story epic unknown: message" "ERROR Stories!B6: Epic ID 'E7' is not on the Epics sheet"
mk s-type 'plan["Stories"][3][3] = "Feature"'
expect "type not in Lists" 1 chk "$work/s-type.xlsx"
has    "type: message" "ERROR Stories!D6: 'Feature' is not in the Lists sheet (Type: Story, Task, Spike, Bug)"
mk s-area 'plan["Stories"][3][6] = "Frontend"'
expect "story area not in Lists" 1 chk "$work/s-area.xlsx"
has    "story area: message" "ERROR Stories!G6: 'Frontend' is not in the Lists sheet (Area:"
mk s-prio 'plan["Stories"][3][7] = "High"'
expect "priority not in Lists" 1 chk "$work/s-prio.xlsx"
has    "priority: message" "ERROR Stories!H6: 'High' is not in the Lists sheet (Priority:"
mk s-who 'plan["Stories"][3][9] = "Anyone"'
expect "who can do it not in Lists" 1 chk "$work/s-who.xlsx"
has    "who: message" "ERROR Stories!J6: 'Anyone' is not in the Lists sheet (Who: Human, AI, Either)"
mk s-est 'plan["Stories"][3][8] = 4'
expect "estimate not in Lists" 1 chk "$work/s-est.xlsx"
has    "estimate: message" "ERROR Stories!I6: '4' is not in the Lists sheet (Estimate: 1, 2, 3, 5, 8, 13)"
mk s-est-ok 'plan["Stories"][3][8] = 13.0; plan["Stories"][0][8] = "8"'
expect "estimate as number or text" 0 chk "$work/s-est-ok.xlsx"
lacks  "estimate 8 and 13 are allowed (template Lists)" "Stories!I"
mk parent-story 'plan["Stories"][3][2] = "S1"'
expect "parent story on a non-Task" 1 chk "$work/parent-story.xlsx"
has    "parent on non-Task: message" "ERROR Stories!C6: Parent story is only for a Task; this row's Type is 'Bug'"
mk parent-below 'plan["Stories"][1][2] = "S4"; plan["Stories"][3][3] = "Story"'
expect "parent story listed below" 1 chk "$work/parent-below.xlsx"
has    "parent below: message" "ERROR Stories!C4: Parent story 'S4' is not a story listed above this row"
mk parent-task 'plan["Stories"][3][3] = "Task"; plan["Stories"][3][2] = "S2"'
expect "parent is a Task" 1 chk "$work/parent-task.xlsx"
has    "parent is a Task: message" "ERROR Stories!C6: Parent story 'S2' is a Task, not a Story"
mk dep-below 'plan["Stories"][0][10] = "S3"'
expect "depends on a story below" 1 chk "$work/dep-below.xlsx"
has    "depends below: message" "ERROR Stories!K3: Depends on 'S3' is not a story listed above this row"
mk dep-list 'plan["Stories"][3][10] = "S1,S2 , S3,"'
expect "depends on: comma list of stories above" 0 chk "$work/dep-list.xlsx"
mk spike-no-limit 'plan["Stories"][2][11] = ""'
expect "spike without time limit" 1 chk "$work/spike-no-limit.xlsx"
has    "spike limit: message" "ERROR Stories!L5: a Spike needs a time limit in days"
mk limit-story 'plan["Stories"][0][11] = 2'
expect "time limit on a Story" 1 chk "$work/limit-story.xlsx"
has    "limit on Story: message" "ERROR Stories!L3: Time limit is only for a Spike"
mk no-source 'plan["Stories"][3][12] = ""'
expect "source empty" 1 chk "$work/no-source.xlsx"
has    "source empty: message" "ERROR Stories!M6: Source is required"
mk source-no-r 'plan["Stories"][3][12] = "Scope 2.3"'
expect "source without requirement number: warning only" 0 chk "$work/source-no-r.xlsx"
has    "source without R: message" "WARN Stories!M6: Source 'Scope 2.3' has no requirement number; every story names the requirement it comes from, e.g. R4"

# Acceptance criteria
mk ac-story 'plan["Acceptance criteria"][4][0] = "S9"'
expect "criterion for an unknown story" 1 chk "$work/ac-story.xlsx"
has    "criterion unknown story: message" "ERROR Acceptance criteria!A7: Story ID 'S9' is not on the Stories sheet"
mk ac-zero 'plan["Acceptance criteria"][1][1] = 0'
expect "AC # zero" 1 chk "$work/ac-zero.xlsx"
has    "AC # zero: message" "ERROR Acceptance criteria!B4: AC # '0' is not a positive whole number"
mk ac-frac 'plan["Acceptance criteria"][1][1] = 1.5'
expect "AC # not whole" 1 chk "$work/ac-frac.xlsx"
has    "AC # not whole: message" "AC # '1.5' is not a positive whole number"
mk ac-dup 'plan["Acceptance criteria"][1][1] = "1"'
expect "AC # twice for a story" 1 chk "$work/ac-dup.xlsx"
has    "AC # twice: message" "ERROR Acceptance criteria!B4: AC # 1 is used twice for story 'S1'"
mk ac-then 'plan["Acceptance criteria"][0][4] = ""'
expect "Then empty" 1 chk "$work/ac-then.xlsx"
has    "Then empty: message" "ERROR Acceptance criteria!E3: Then is required"
mk ac-how 'plan["Acceptance criteria"][0][5] = "Unit test"'
expect "how it is checked not in Lists" 1 chk "$work/ac-how.xlsx"
has    "how it is checked: message" "ERROR Acceptance criteria!F3: 'Unit test' is not in the Lists sheet (Check: Manual, Automated test, AI review then human)"
mk vague 'plan["Acceptance criteria"][0][4] = "sign-in works well"'
expect "vague Then: warning only" 0 chk "$work/vague.xlsx"
has    "vague Then: message" "WARN Acceptance criteria!E3: Then uses the vague word 'works well' without a number"
mk vague-num 'plan["Acceptance criteria"][0][4] = "the page loads fast, within 2 seconds"'
expect "vague word with a number" 0 chk "$work/vague-num.xlsx"
has    "vague word with a number: no warning" "0 errors, 0 warnings"
mk no-ac 'del plan["Acceptance criteria"][4]'
expect "story without a criterion" 1 chk "$work/no-ac.xlsx"
has    "story without criterion: named" "ERROR Stories!A6: story 'S4' has no acceptance criterion"
mk no-m 'plan["Milestones"] = []'
expect "epics but no milestones" 1 chk "$work/no-m.xlsx"
has    "no milestones: message" "ERROR Milestones row 3: no milestones"

# Unreadable input
expect "no argument" 2 chk
expect "two arguments" 2 chk "$work/valid.xlsx" "$work/valid.xlsx"
expect "missing file" 2 chk "$work/nope.xlsx"
echo "not a zip" >"$work/text.xlsx"
expect "not a zip" 2 chk "$work/text.xlsx"
(cd "$work" && echo x >x.txt && python3 -c 'import zipfile; zipfile.ZipFile("plain.zip","w").write("x.txt")')
expect "zip that is not an xlsx" 2 chk "$work/plain.zip"

# Hostile workbooks: cell references, sizes and broken members (an outsider can send the file)
tchk() { limit 20 bash "$S/check-plan.sh" "$@"; }
mk far-col 'cells["Stories"] = {"ZZZZZZZZZZZZZZZZZZZZZZZZZZ1": "x"}'
expect "column far beyond XFD: finishes" 1 tchk "$work/far-col.xlsx"
has    "column far beyond XFD: located" "ERROR Stories row 1: cell reference 'ZZZZZZZZZZZZZZZZZZZZZZZZZZ1' is beyond the last Excel cell XFD1048576"
mk xfe 'cells["Epics"] = {"XFE1": "Budget"}'
expect "column XFE" 1 tchk "$work/xfe.xlsx"
has    "column XFE: beyond" "ERROR Epics row 1: cell reference 'XFE1' is beyond the last Excel cell XFD1048576"
mk xfd 'cells["Epics"] = {"XFD1": "Budget"}'
expect "column XFD is the last one" 1 tchk "$work/xfd.xlsx"
has    "column XFD: an extra column" "ERROR Epics!XFD1: extra column 'Budget'"
lacks  "column XFD: not beyond" "beyond the last Excel cell"
mk far-row 'cells["Epics"] = {"A1048577": "x"}'
expect "row beyond 1048576" 1 tchk "$work/far-row.xlsx"
has    "row beyond 1048576: located" "ERROR Epics row 1048577: row number is beyond the last Excel row 1048576"
# patch.py <src> <dst> <mode>: a broken copy; the Stories sheet member is the one changed
cat >"$work/patch.py" <<'PY'
import re, struct, sys, zipfile
import xml.etree.ElementTree as ET
src, dst, mode = sys.argv[1:4]
z = zipfile.ZipFile(src)
R = "{http://schemas.openxmlformats.org/officeDocument/2006/relationships}id"
rels = {r.get("Id"): r.get("Target").lstrip("/") for r in ET.fromstring(z.read("xl/_rels/workbook.xml.rels"))}
member = next(rels[s.get(R)] for s in ET.fromstring(z.read("xl/workbook.xml")).iter() if s.get("name") == "Stories")
if mode in ("big", "rowref"):
    files = {n: z.read(n) for n in z.namelist()}
    if mode == "big":
        files[member] += b" " * (51 << 20)
    else:
        files[member] = re.sub(rb'<row r="3"', b'<row r="three"', files[member])
    with zipfile.ZipFile(dst, "w", zipfile.ZIP_DEFLATED) as out:
        for n, b in files.items():
            out.writestr(n, b)
    sys.exit()
data = bytearray(open(src, "rb").read())
pos = z.start_dir
while data[pos:pos + 4] == b"PK\x01\x02":  # central directory entries
    n, m, k = struct.unpack_from("<HHH", data, pos + 28)
    name = data[pos + 46:pos + 46 + n].decode()
    if mode == "claim":  # every member says 45 MB uncompressed: each under the cap, the total over it
        struct.pack_into("<I", data, pos + 24, 45 << 20)
    elif name == member:
        if mode == "zlib":
            local = struct.unpack_from("<I", data, pos + 42)[0]
            ln, lm = struct.unpack_from("<HH", data, local + 26)
            data[local + 30 + ln + lm:local + 34 + ln + lm] = b"\xff" * 4
        elif mode == "crc":
            data[pos + 16] ^= 0xFF
        elif mode == "encrypted":
            data[pos + 8] |= 1
        elif mode == "method":  # both headers, as a real file would have: Pythons differ on a mismatch
            struct.pack_into("<H", data, pos + 10, 99)
            struct.pack_into("<H", data, struct.unpack_from("<I", data, pos + 42)[0] + 8, 99)
    pos += 46 + n + m + k
open(dst, "wb").write(data)
PY
for m in big rowref zlib crc encrypted method claim; do python3 "$work/patch.py" "$work/valid.xlsx" "$work/$m.xlsx" "$m"; done
expect "member over 50 MB" 2 tchk "$work/big.xlsx"
has_err "member over 50 MB: says so" "is larger than 50 MB"
expect "members over 200 MB in total" 2 tchk "$work/claim.xlsx"
has_err "members over 200 MB: says so" "more than 200 MB in total"
expect "row number not a number" 2 tchk "$work/rowref.xlsx"
has_err "row number: exception type only" "(ValueError)"
expect "broken deflate data" 2 tchk "$work/zlib.xlsx"
has_err "broken deflate: exception type only" "(zlib.error)"
expect "bad CRC" 2 tchk "$work/crc.xlsx"
has_err "bad CRC: exception type only" "(BadZipFile)"
expect "encrypted member" 2 tchk "$work/encrypted.xlsx"
has_err "encrypted member: exception type only" "(RuntimeError)"
expect "unknown compression" 2 tchk "$work/method.xlsx"
# zipfile raises NotImplementedError, or BadZipFile on Pythons that check the headers first; either is fine
if grep -qE '\((NotImplementedError|BadZipFile)\)' "$err" && ! grep -q 'xml' "$err"; then pass=$((pass+1)); echo "ok   unknown compression: exception type only"
else fail=$((fail+1)); echo "FAIL unknown compression: exception type only"; sed 's/^/     /' "$err"; fi

# Keys and long values are never printed (Zq9 marks each key)
mk key-list 'cells["Lists"] = {"A10": "xoxb-Zq9-1234567890"}; plan["Epics"][0][3] = "Payments"'
expect "key in the Lists sheet" 1 chk "$work/key-list.xlsx"
has    "key in Lists: error at the cell" "ERROR Lists!A10: this cell may hold a key, password or token; not shown"
has    "key in Lists: list value hidden" "Data, Other, (not shown: may hold a key))"
lacks  "key in Lists: never printed" "Zq9"
mk key-header 'cells["Epics"] = {"G1": "sk-ant-api03-Zq9AAAAAAAAAAAA"}'
expect "key in a header" 1 chk "$work/key-header.xlsx"
has    "key in a header: hidden" "ERROR Epics!G1: extra column '(not shown: may hold a key)'"
lacks  "key in a header: never printed" "Zq9"
mk key-cell 'plan["Stories"][0][1] = "glpat-Zq9AAAAAAAAAAAAAAAAAA"; plan["Stories"][3][3] = "Authorization: Basic Zq9AAAA"'
expect "key in data cells" 1 chk "$work/key-cell.xlsx"
has    "key in data cells: error at the cell" "ERROR Stories!B3: this cell may hold a key"
has    "key in data cells: message hides it" "ERROR Stories!B3: Epic ID '(not shown: may hold a key)' is not on the Epics sheet"
lacks  "key in data cells: never printed, counts too" "Zq9"
mk long-header 'cells["Epics"] = {"G1": "B" * 100}'
expect "long header" 1 chk "$work/long-header.xlsx"
has    "long header: shortened" "extra column '$(printf 'B%.0s' {1..57})...'"
lacks  "long header: not in full" "$(printf 'B%.0s' {1..58})"

expect "help" 0 chk --help
has    "help: exit codes" "Exit codes: 0 no errors"

echo; echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
