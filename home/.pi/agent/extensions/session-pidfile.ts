import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { mkdirSync, readdirSync, rmSync, writeFileSync } from "node:fs";
import { join } from "node:path";

/**
 * Records which session this pi process has open, in
 * ~/.pi/agent/run/<pid>.json, like Claude Code's ~/.claude/sessions/<pid>.json.
 *
 * Rex's fork_agent action (~/.config/rex/actions.lua) reads it to find the
 * session of the pi running in the focused pane, then runs `pi --fork <file>`.
 */

function runDir(): string {
  const agentDir =
    process.env.PI_CODING_AGENT_DIR ?? join(process.env.HOME ?? ".", ".pi", "agent");
  return join(agentDir, "run");
}

// removes files left by pi processes that died without cleaning up
function pruneStale(): void {
  for (const name of readdirSync(runDir())) {
    const pid = Number(name.replace(/\.json$/, ""));
    if (!pid || pid === process.pid) continue;
    try {
      process.kill(pid, 0);
    } catch {
      rmSync(join(runDir(), name), { force: true });
    }
  }
}

export default function (pi: ExtensionAPI) {
  const file = join(runDir(), `${process.pid}.json`);

  pi.on("session_start", async (event, ctx) => {
    // only interactive pi runs in a pane that can be forked
    if (ctx.mode !== "tui") return;
    const sessionFile = ctx.sessionManager.getSessionFile();
    try {
      mkdirSync(runDir(), { recursive: true });
      if (event.reason === "startup") pruneStale();
      if (!sessionFile) {
        rmSync(file, { force: true });
        return;
      }
      writeFileSync(
        file,
        JSON.stringify({
          pid: process.pid,
          sessionFile,
          sessionId: ctx.sessionManager.getSessionId(),
          cwd: ctx.sessionManager.getCwd(),
        }),
      );
    } catch {
      // best effort: forking from Rex just won't find this session
    }
  });

  pi.on("session_shutdown", async (event) => {
    if (event.reason === "quit") rmSync(file, { force: true });
  });
}
