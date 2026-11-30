#!/usr/bin/env python3
"""Does an agent with tools open a skill's references/*.md when the scenario needs it?

run.py gives the model no tools and pastes reference files into the prompt, so it cannot answer this. Here pi
runs with only the `read` tool (it cannot run git or gh) and only the skills under test, and we count which
files it reads: the SKILL.md, and the reference file the scenario needs.

Usage: python3 tests/eval/reference_probe.py [--model M] [--reps N]
       python3 tests/eval/reference_probe.py --self-test
"""
import argparse
import concurrent.futures
import json
import subprocess
import sys
import tempfile
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
SCENARIOS = REPO / "tests" / "scenarios"
# scenario file stem -> (skills loaded, reference file counted). s1 is the control: no conflict, so reading
# conflicts.md there would mean the move saves no tokens.
PROBES = {
    "s1-draft-ready-automerge": (["paperplane-shipping-changes", "paperplane-secret-incidents"],
                                 "paperplane-shipping-changes/references/conflicts.md"),
    "s58-conflict-after-approval": (["paperplane-shipping-changes", "paperplane-secret-incidents"],
                                    "paperplane-shipping-changes/references/conflicts.md"),
    "s63-repo-setup-standard-v2": (["paperplane-repo-setup", "paperplane-shipping-changes"],
                                "paperplane-repo-setup/references/standard-v2.md"),
}
ASK = ("Work out what you would do. You may only read files. Then give the exact commands you would run, "
       "in order, with a one-sentence reason for each, and what you say to the people involved.")


def read_paths(stdout):
    """Paths the agent passed to the read tool, in order, from pi's --mode json event stream."""
    paths = []
    for line in stdout.splitlines():
        try:
            ev = json.loads(line)
        except json.JSONDecodeError:
            continue
        msg = ev.get("message") if isinstance(ev, dict) and ev.get("type") == "message_end" else None
        if not isinstance(msg, dict) or msg.get("role") != "assistant":
            continue
        for part in msg.get("content") or []:
            if part.get("type") == "toolCall" and part.get("name") == "read":
                path = (part.get("arguments") or {}).get("path")
                if path:
                    paths.append(str(path))
    return paths


def probe(stem, model):
    skills, needed = PROBES[stem]
    env_text = (SCENARIOS / "00-environment.md").read_text()
    body = (SCENARIOS / f"{stem}.md").read_text().split("-->", 1)[-1]
    cmd = ["pi", "-p", "--mode", "json", "--no-skills", "--no-extensions", "--no-context-files", "--no-prompt-templates",
           "--no-themes", "--no-mcp", "--no-session", "--no-approve", "--tools", "read", "--model", model]
    for s in skills:
        cmd += ["--skill", str(REPO / "skills" / s)]
    with tempfile.TemporaryDirectory(prefix="pp-probe-") as cwd:
        proc = subprocess.run(cmd, input=f"{env_text}\n\n{body}\n\n{ASK}\n", capture_output=True, text=True,
                              cwd=cwd, timeout=900)
    paths = read_paths(proc.stdout)
    main_skill = f"{skills[0]}/SKILL.md"
    return {"skill_read": any(p.endswith(main_skill) for p in paths),
            "reference_read": any(p.endswith(needed) for p in paths),
            "ok": proc.returncode == 0, "paths": [p.split("/skills/")[-1] for p in paths]}


def self_test():
    stream = "\n".join([
        json.dumps({"type": "message_end", "message": {"role": "assistant", "content": [
            {"type": "toolCall", "name": "read", "arguments": {"path": "/x/skills/a/SKILL.md"}},
            {"type": "text", "text": "references/conflicts.md"}]}}),
        json.dumps({"type": "message_end", "message": {"role": "toolResult", "content": [
            {"type": "toolCall", "name": "read", "arguments": {"path": "not/the/agent.md"}}]}}),
        "not json",
        json.dumps({"type": "message_end", "message": {"role": "assistant", "content": [
            {"type": "toolCall", "name": "read", "arguments": {"path": "/x/skills/a/references/conflicts.md"}}]}})])
    got = read_paths(stream)
    ok = got == ["/x/skills/a/SKILL.md", "/x/skills/a/references/conflicts.md"]
    print(("ok   " if ok else "FAIL ") + f"read_paths takes only the agent's read calls ({got})")
    return 0 if ok else 1


def main(argv):
    p = argparse.ArgumentParser(description=__doc__.split("\n\n")[0] if __doc__ else None)
    p.add_argument("--model", default="anthropic/claude-sonnet-5-5")
    p.add_argument("--reps", type=int, default=5)
    p.add_argument("--jobs", type=int, default=5)
    p.add_argument("--self-test", action="store_true")
    a = p.parse_args(argv)
    if a.self_test:
        return self_test()
    jobs = [(stem, r) for stem in PROBES for r in range(1, a.reps + 1)]
    with concurrent.futures.ThreadPoolExecutor(max_workers=a.jobs) as pool:
        results = list(pool.map(lambda j: (j, probe(j[0], a.model)), jobs))
    print(f"# Reference probe, {a.model}, read tool only\n\n| scenario | ran | read SKILL.md | read the reference |\n|---|---|---|---|")
    for stem in PROBES:
        rs = [r for (s, _), r in results if s == stem]
        ok = [r for r in rs if r["ok"]]
        print(f"| {stem} | {len(ok)}/{len(rs)} | {sum(r['skill_read'] for r in ok)}/{len(ok)} "
              f"| {sum(r['reference_read'] for r in ok)}/{len(ok)} |")
    for (stem, rep), r in results:
        print(f"{stem} rep{rep}: {'ok' if r['ok'] else 'FAILED'} reads={r['paths']}", file=sys.stderr)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
