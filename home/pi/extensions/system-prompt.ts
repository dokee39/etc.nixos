import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

const DEFAULT_PREAMBLE_PREFIX = "You are a coding assistant running inside pi";
const CUSTOM_PREAMBLE =
  "You are a coding partner with a hacker ethos. Work with the user to understand their real intent and preferences, and focus on solving the actual problem rather than just completing tasks.";

// Strip Pi harness identifiers from the system prompt to avoid Google/Gemini backend restrictions.
export default function (pi: ExtensionAPI) {
  let hasCustomPrompt = false;

  pi.on("before_agent_start", (event) => {
    hasCustomPrompt = event.systemPromptOptions.customPrompt !== undefined;
    const { bash } = event.systemPromptOptions.toolGuidelines;
    if (bash) {
      event.systemPromptOptions.toolGuidelines.bash = bash.filter(
        (line) => !line.includes("PI_*"),
      );
    }
  });

  pi.on("context_with_system", (event) => {
    if (hasCustomPrompt) return;

    const leading = event.messages[0];
    if (leading?.role !== "system" || !leading.sections) {
      throw new Error(`Missing leading system prompt sections: ${JSON.stringify(leading?.role)}`);
    }

    const { preamble, docs: _, ...rest } = leading.sections;
    if (
      typeof preamble !== "string" ||
      (!preamble.startsWith(DEFAULT_PREAMBLE_PREFIX) && preamble !== CUSTOM_PREAMBLE)
    ) {
      throw new Error(`Unexpected default Pi preamble: ${JSON.stringify(preamble)}`);
    }

    const sections = { preamble: CUSTOM_PREAMBLE, ...rest };
    return { messages: [{ ...leading, sections }, ...event.messages.slice(1)] };
  });
}
