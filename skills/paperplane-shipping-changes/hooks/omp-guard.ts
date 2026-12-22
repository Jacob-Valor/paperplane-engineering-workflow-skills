// omp adapter for the paperplane guard: omp doesn't run Claude Code's settings.json hooks, so this
// hook factory feeds each bash tool call (and each edit/write of a file) to the same claude-guard.sh
// and blocks on exit 2. It fails closed: a missing guard, a guard that cannot start, crashes, times out
// or exits with anything but 0 blocks the call, because a hook that silently stops checking is worse
// than one that stops work.
// Installed by `install-claude-hook.sh --commit` (as <repo>/.omp/hooks/pre/paperplane-guard.ts, using
// <repo>/.claude/hooks/paperplane-guard.sh) or by `install-omp-hook.sh` (as <omp agent dir>/hooks/pre/,
// with the guard beside it). The guard is found from this file's own folder, never from the tool call's
// cwd: a cwd the agent picks could hold an empty paperplane-guard.sh that allows everything.
// The installers pin the guard's SHA-256 below. The guard file is read on every call, so a checkout, pull or
// edit could swap in other code; omp loads this file once per session, so a guard that no longer matches the
// pin blocks every call until the installer runs again and omp restarts. With the committed adapter that also
// happens on a branch with another version of the guard, or none: there a restart alone is enough, as it loads
// that branch's adapter.
// The text that was hashed is the text that runs (bash -c), so the file cannot change in between.
import { spawnSync } from "node:child_process";
import { createHash } from "node:crypto";
import { existsSync, readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const GUARD_SHA256 = "";
// install-omp-hook.sh writes the command that reinstalls the hooks from its skill folder here; the committed
// adapter (install-claude-hook.sh --commit) leaves it empty: reinstalling would rewrite the branch's files.
const REINSTALL_HOOKS = "";
// The advice in install-claude-hook.sh --commit, for omp.
const COMMITTED_ADVICE = "This branch probably has another version of the guard, or none. Restart the session, which loads the hook of this branch, or switch back to the previous branch in your own terminal. Do not reinstall the guard: that would change the committed files of this branch";

const here = dirname(fileURLToPath(import.meta.url));

function findGuard(): string | undefined {
  const beside = join(here, "paperplane-guard.sh");
  if (existsSync(beside)) return beside;
  const committed = join(here, "..", "..", "..", ".claude", "hooks", "paperplane-guard.sh");
  return existsSync(committed) ? committed : undefined;
}

interface ToolCallEvent {
  toolName: string;
  input?: Record<string, unknown>;
}
interface HookApi {
  on(event: "tool_call", handler: (event: ToolCallEvent, ctx: { cwd?: string }) => Promise<{ block: true; reason: string } | undefined>): void;
}

const FILE_TOOLS = new Set(["edit", "write", "multiedit", "notebookedit"]);

export default function paperplaneGuard(pi: HookApi): void {
  pi.on("tool_call", async (event, ctx) => {
    const name = String(event.toolName ?? "").toLowerCase();
    let toolInput: Record<string, unknown>;
    if (name === "bash") {
      const command = typeof event.input?.command === "string" ? event.input.command : "";
      if (!command) return;
      toolInput = { command };
    } else if (FILE_TOOLS.has(name)) {
      const path = event.input?.file_path ?? event.input?.path ?? event.input?.notebook_path;
      if (typeof path !== "string" || !path) return;
      toolInput = { file_path: path };
    } else {
      return;
    }
    const cwd = typeof event.input?.cwd === "string" ? event.input.cwd : (ctx?.cwd ?? process.cwd());
    const guard = findGuard();
    if (!guard) {
      return { block: true, reason: "paperplane guard: the guard script was not found (paperplane-guard.sh beside this hook, or .claude/hooks/paperplane-guard.sh in the repo this hook is committed to); refusing to run unchecked. " + (REINSTALL_HOOKS ? "Install it again" : COMMITTED_ADVICE) };
    }
    if (!/^[0-9a-f]{64}$/.test(GUARD_SHA256)) {
      return { block: true, reason: "paperplane guard: this adapter has no pinned guard hash; install it with install-claude-hook.sh --commit or install-omp-hook.sh" };
    }
    let text: string;
    try {
      const bytes = readFileSync(guard);
      if (createHash("sha256").update(bytes).digest("hex") !== GUARD_SHA256) {
        const advice = REINSTALL_HOOKS
          ? `If it is a reviewed guard update, reinstall the hooks. To install it: ${REINSTALL_HOOKS} and restart the session`
          : COMMITTED_ADVICE;
        return { block: true, reason: `paperplane guard: the guard file changed since it was installed (a checkout, pull or edit replaced it); refusing to run unchecked: ${guard}. ${advice}` };
      }
      text = bytes.toString("utf8");
    } catch (err) {
      return { block: true, reason: `paperplane guard: could not read the guard (${(err as Error).message}); command not checked` };
    }
    const input = JSON.stringify({ tool_name: name === "bash" ? "Bash" : "Edit", tool_input: toolInput, cwd });
    const run = spawnSync("bash", ["-c", text, guard], { input, encoding: "utf8", cwd, timeout: 30000 });
    if (run.error || run.status === null) {
      return { block: true, reason: `paperplane guard: could not run the guard (${run.error?.message ?? "killed by signal " + run.signal}); command not checked` };
    }
    if (run.status !== 0) {
      return { block: true, reason: (run.stderr || `paperplane guard: the guard exited ${run.status}; command not checked`).trim() };
    }
  });
}
