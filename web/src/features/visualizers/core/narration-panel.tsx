"use client";

import { useState } from "react";
import { ChevronDown } from "lucide-react";
import type { VizNarration } from "./step.types";

interface NarrationPanelProps {
  narration: VizNarration | null;
  /** Shown while no operation has been applied yet. */
  idleHint: string;
}

/**
 * The explanation rendered directly UNDER the stage (docs/visualizers/01 §4).
 * Live region: stepping announces the new explanation to screen readers.
 */
export function NarrationPanel({ narration, idleHint }: NarrationPanelProps) {
  const [whyOpen, setWhyOpen] = useState(false);

  return (
    <div className="rounded-lg border border-rule bg-surface p-4 shadow-sm" data-testid="viz-narration">
      <div aria-live="polite" aria-atomic="true">
        {narration ? (
          <>
            <p className="text-[15px] font-semibold text-foreground">{narration.title}</p>
            <p className="mt-1 text-sm leading-relaxed text-ink-soft">{narration.body}</p>
            {narration.why ? (
              <div className="mt-2">
                <button
                  type="button"
                  onClick={() => setWhyOpen((v) => !v)}
                  aria-expanded={whyOpen}
                  className="inline-flex cursor-pointer items-center gap-1 text-xs font-medium text-navy hover:underline"
                >
                  <ChevronDown className={`size-3.5 transition-transform ${whyOpen ? "rotate-180" : ""}`} />
                  Why?
                </button>
                {whyOpen ? (
                  <p className="mt-1.5 rounded-md bg-navy-wash p-2.5 text-[13px] leading-relaxed text-foreground">
                    {narration.why}
                  </p>
                ) : null}
              </div>
            ) : null}
          </>
        ) : (
          <p className="text-sm text-ink-soft">{idleHint}</p>
        )}
      </div>
    </div>
  );
}
