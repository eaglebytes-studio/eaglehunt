import { products } from "@/features/agents/products";
import type { Agent } from "@/features/agents/types";

export const departments = new Map([
  ["grok", "Sales"], ["muse", "Research"], ["dot", "Writing"], ["claude", "Editing"], ["hermes", "Operations"],
]);

type Role = [id: string, name: string, title: string, lead: string | null, product: Agent["product"], color?: string, model?: string];

const studio: Role[] = [
  ["eaglehunt", "Eaglehunt", "Orchestrator", null, "eaglehunt"],
  ["grok", "Grok Bot", "Lead research", "eaglehunt", "grok_bot"],
  ["muse", "Muse", "Content research", "eaglehunt", "muse"],
  ["dot", "Dot", "Scriptwriter", "eaglehunt", "openai_dot"],
  ["claude", "Claude Duet", "Video editor", "eaglehunt", "claude_duet"],
  ["hermes", "Hermes", "Personal assistant", "eaglehunt", "hermes"],
  ["email", "Grok · Email", "Email copywriter", "grok", "grok_bot"],
  ["outreach", "Grok · Outreach", "Outreach specialist", "grok", "grok_bot"],
  ["replies", "Grok · Replies", "Reply triage", "grok", "grok_bot"],
  ["follow-ups", "Grok · Follow-ups", "Follow-up specialist", "grok", "grok_bot"],
  ["outliers", "Outlier Analyst", "Performance analyst", "muse", undefined, "sky", "Gemini"],
  ["trends", "Trend Scout", "Audience research", "muse", undefined, "azure", "Gemini"],
  ["producer", "Script Producer", "Content producer", "dot", undefined, "jade", "GPT"],
  ["captions", "Caption Editor", "Subtitles & timing", "claude", undefined, "mint", "Claude"],
  ["cut", "Cut Reviewer", "Editing & QA", "claude", undefined, "coral", "Claude"],
  ["briefing", "Briefing Assistant", "Operations", "hermes", undefined, "cobalt", "Llama"],
  ["calendar", "Calendar Assistant", "Scheduling", "hermes", undefined, "gold", "Gemini"],
];

export const inFlight = new Map([["producer", { title: "Drafting the script" }]]);

function agent([id, name, title, reports_to, product, color, model]: Role, working: boolean): Agent {
  return {
    id, public_id: id, product, name, title, reports_to, is_orchestrator: !reports_to,
    status: working ? "working" : "ready",
    where: id === "hermes" ? "your_machine" : id === "codex" || id === "antigravity" ? "terminal" : "cloud",
    capabilities: "", link_id: null, adapter_type: model ? "boat_managed" : "mailbox",
    managed: model && color ? {
      state: "ready", provider: "fake", color, model_id: model, operation_id: null, error_code: null,
    } : null,
    adapter_config: {}, adapter_capabilities: null, position: null, secret_names: [], paused_at: null,
    last_seen_at: null, created_at: "",
  };
}

export const agents = studio.map((row) => agent(row, inFlight.has(row[0])));

// The original eight-card example stays available for comparing provider emblems.
const example = [
  ["eaglehunt", null, "Orchestrator"],
  ["claude_duet", "eaglehunt", "Editorial lead"],
  ["muse", "eaglehunt", "Design lead"],
  ["grok_bot", "eaglehunt", "Research lead"],
  ["chatgpt", "claude_duet", "Copy editor"],
  ["codex", "muse", "Frontend developer"],
  ["antigravity", "muse", "Interaction designer"],
  ["hermes", "grok_bot", "Data analyst"],
] as const;
export const productWork = new Map([["codex", { title: "Building the prototype" }]]);
export const productTeam = example.map(([product, manager, title]) =>
  agent([product, products[product].label, title, manager, product], productWork.has(product)),
);
