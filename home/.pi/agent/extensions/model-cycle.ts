import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { getSupportedThinkingLevels, modelsAreEqual } from "@earendil-works/pi-ai";

// ctrl+\ cycles models forward (like app.model.cycleForward, which you moved to alt+p). ctrl+[ is unusable here: legacy terminals send ESC (0x1B) for it, which would shadow app.interrupt.
// ctrl+] cycles thinking level (tui.editor.jumpForward is unbound in keybindings.json to avoid a conflict).
// shortcut: model switching applies only an explicit per-scope pinned level or re-clamps the current one; per-model thinking defaults from settings are ignored, upgrade in _getThinkingLevelForModelSwitch if you rely on them.

export default function (pi: ExtensionAPI) {
	pi.registerShortcut("ctrl+\\", {
		description: "Cycle to next model",
		handler: async (ctx) => {
			const availableModels = ctx.modelRegistry.getAvailable();
			// Mirror built-in cycling: scoped models (--models / enabledModels) when set, else all available.
			const entries = ctx.scopedModels.length > 0
				? ctx.scopedModels.filter((s) => availableModels.some((m) => modelsAreEqual(m, s.model)))
				: availableModels.map((model) => ({ model, thinkingLevel: undefined }));
			if (entries.length <= 1) {
				ctx.ui.notify(entries.length === 0 ? "No available models" : "Only one model available", "info");
				return;
			}
			const currentIndex = entries.findIndex((e) => modelsAreEqual(e.model, ctx.model));
			const next = entries[(currentIndex + 1) % entries.length];
			if (!(await pi.setModel(next.model))) {
				ctx.ui.notify(`No auth for ${next.model.provider}/${next.model.id}`, "error");
				return;
			}
			// Pinned scope level wins; otherwise re-set current level so it clamps to the new model.
			pi.setThinkingLevel(next.thinkingLevel ?? pi.getThinkingLevel());
			ctx.ui.notify(`Model: ${next.model.name ?? next.model.id}`, "info");
		},
	});

	pi.registerShortcut("ctrl+]", {
		description: "Cycle thinking level",
		handler: (ctx) => {
			const levels = ctx.model
				? getSupportedThinkingLevels(ctx.model)
				: ["off", "minimal", "low", "medium", "high", "xhigh", "max"] as const;
			if (levels.length <= 1) {
				ctx.ui.notify("Model has no thinking levels", "info");
				return;
			}
			const current = pi.getThinkingLevel();
			const next = levels[(levels.indexOf(current) + 1) % levels.length];
			pi.setThinkingLevel(next);
			ctx.ui.notify(`Thinking: ${next}`, "info");
		},
	});
}
