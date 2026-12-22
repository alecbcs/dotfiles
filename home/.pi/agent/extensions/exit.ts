import fs from "node:fs";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

const TITLE_PUSHED = Symbol.for("pi.exit.titlePushed");
const globalState = globalThis as Record<symbol, boolean>;

export default function (pi: ExtensionAPI) {
	// Save the terminal title before pi sets it on startup.
	pi.on("session_start", async (event, ctx) => {
		if (event.reason !== "startup" || ctx.mode !== "tui" || !process.stdout.isTTY) return;
		process.stdout.write("\x1b[22;0t");
		globalState[TITLE_PUSHED] = true;
	});

	// Pi calls resetExtensionUI() -> updateTerminalTitle() right after session_shutdown,
	// so clear/restore the terminal title in Node's final exit hook instead.
	pi.on("session_shutdown", async (event, ctx) => {
		if (event.reason !== "quit" || ctx.mode !== "tui" || !process.stdout.isTTY) return;
		const pop = globalState[TITLE_PUSHED] ? "\x1b[23;0t" : "";
		process.once("exit", () => {
			try {
				fs.writeSync(process.stdout.fd, `\x1b]0;\x07${pop}`);
			} catch {}
		});
	});

	// Alias for the built-in /quit: gracefully exit pi (emits session_shutdown).
	pi.registerCommand("exit", {
		description: "Quit pi",
		handler: async (_args, ctx) => {
			ctx.shutdown();
		},
	});
}
