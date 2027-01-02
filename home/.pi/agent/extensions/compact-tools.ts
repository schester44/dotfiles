// Shows each tool call as one line and hides its output. Ctrl+O shows the full call and output.
import { homedir } from "node:os";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { Box, Container, Text, TruncatedText } from "@earendil-works/pi-tui";

// Arguments that best describe a call, in order of preference.
const KEYS = ["command", "path", "file_path", "pattern", "query", "queries", "url", "urls", "claim", "label", "task", "tasks", "message", "name", "id"];

function summarize(args: any): string {
  for (const key of KEYS) {
    let value = args?.[key];
    if (Array.isArray(value)) {
      const first = value[0]?.label ?? value[0]?.task ?? value[0];
      value = typeof first === "string" && value.length > 1 ? `${first} (+${value.length - 1} more)` : first;
    }
    if (typeof value === "string" && value.trim()) {
      return value.trim().replaceAll(homedir(), "~").replace(/\s+/g, " ");
    }
  }
  return "";
}

function padded(child: any, ctx: any) {
  const box = new Box(ctx.outputPad, 0);
  box.addChild(child);
  return box;
}

export default function (pi: ExtensionAPI) {
  pi.registerToolRenderer((name, next) => {
    const base = next();
    const title = name.replace(/^mcp__pi__/, "");
    return {
      renderShell: "self",
      renderCall(args, theme, ctx) {
        if (ctx.expanded && base?.renderCall) {
          return padded(base.renderCall(args, theme, { ...ctx, lastComponent: undefined }), ctx);
        }
        if (ctx.expanded) {
          return padded(new Text(`${theme.bold(title)} ${JSON.stringify(args, null, 2) ?? ""}`, 0, 0), ctx);
        }
        const icon = ctx.isError ? theme.fg("error", "✗") : ctx.isPartial ? theme.fg("warning", "…") : theme.fg("success", "✓");
        const line = `${icon} ${theme.fg("toolTitle", title)} ${theme.fg("muted", summarize(args))}`;
        return new TruncatedText(line, ctx.outputPad, 0);
      },
      renderResult(result, options, theme, ctx) {
        if (!options.expanded) return new Container();
        if (base?.renderResult) {
          return padded(base.renderResult(result, options, theme, { ...ctx, lastComponent: undefined }), ctx);
        }
        const text = result.content.map((part: any) => (part.type === "text" ? part.text : "")).join("\n");
        return padded(new Text(theme.fg("toolOutput", text), 0, 0), ctx);
      },
    };
  });
}
