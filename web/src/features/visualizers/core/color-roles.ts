/**
 * Semantic color roles mapped to the site's existing design tokens
 * (web/src/app/globals.css: navy / rust / moss / gold). See docs/visualizers/01 §5.
 * Rule: color is never the sole carrier of meaning — renderers pair
 * every role with a ring, badge, label or shape change.
 */

export type VizTone = "navy" | "rust" | "moss" | "gold" | "cobalt" | "violet" | "plain";

export const TONE_ORDER: readonly VizTone[] = ["navy", "rust", "moss", "gold", "cobalt", "violet"];

export function toneFor(index: number): VizTone {
  return TONE_ORDER[Math.abs(index) % TONE_ORDER.length];
}

const TONE_BG: Record<VizTone, string> = {
  navy: "bg-navy text-white",
  rust: "bg-rust text-white",
  moss: "bg-moss text-white",
  gold: "bg-gold text-white",
  cobalt: "bg-[#245aa6] text-white",
  violet: "bg-[#7042a0] text-white",
  plain: "bg-muted text-foreground",
};

const TONE_WASH: Record<VizTone, string> = {
  navy: "bg-navy-wash text-navy border-navy/40",
  rust: "bg-rust-wash text-rust border-rust/40",
  moss: "bg-moss-wash text-moss border-moss/40",
  gold: "bg-gold-wash text-foreground border-gold/60",
  cobalt: "bg-[#eaf0f8] text-[#173d70] border-[#245aa6]/40",
  violet: "bg-[#f0ebf7] text-[#4b2b70] border-[#7042a0]/40",
  plain: "bg-surface text-foreground border-rule",
};

export function toneClasses(tone: VizTone, wash = false): string {
  return wash ? TONE_WASH[tone] : TONE_BG[tone];
}

/** Role classes applied on top of a renderer's own base styling. */
export const ROLE_CLASSES = {
  active: "ring-2 ring-navy ring-offset-1 ring-offset-surface",
  pivot: "ring-2 ring-dashed ring-rust ring-offset-1 ring-offset-surface",
  match: "ring-2 ring-moss ring-offset-1 ring-offset-surface",
} as const;
