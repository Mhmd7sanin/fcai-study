"use client";

/**
 * Finite-state-machine stage: authored state boxes (percent positions),
 * curved transition arrows, and process/entity tokens that glide
 * between states as steps change (used by OS process states, CAO control).
 */
import { motion } from "motion/react";
import { cn } from "@/lib/utils";
import { toneClasses } from "../color-roles";
import type { FsmSnapshot, RendererCommonProps } from "./renderer.types";

interface FsmRendererProps extends RendererCommonProps {
  snapshot: FsmSnapshot;
  height?: number;
}

function edgePath(x1: number, y1: number, x2: number, y2: number, bend: number): string {
  const mx = (x1 + x2) / 2;
  const my = (y1 + y2) / 2 + bend;
  return `M ${x1} ${y1} Q ${mx} ${my} ${x2} ${y2}`;
}

export function FsmRenderer({ snapshot, highlight, pivotId, instant, height = 320 }: FsmRendererProps) {
  const hl = new Set(highlight);
  const byId = new Map(snapshot.nodes.map((n) => [n.id, n]));
  const trans = instant ? { duration: 0 } : { duration: 0.5, ease: "easeInOut" as const };

  const tokensByNode = new Map<string, FsmSnapshot["tokens"][number][]>();
  for (const t of snapshot.tokens) {
    const list = tokensByNode.get(t.nodeId) ?? [];
    list.push(t);
    tokensByNode.set(t.nodeId, list);
  }

  return (
    <div className="relative min-w-[440px]" style={{ height }} data-testid="viz-fsm" role="group" aria-label="State diagram">
      <svg className="absolute inset-0 h-full w-full" viewBox="0 0 100 100" preserveAspectRatio="none" aria-hidden="true">
        <defs>
          <marker id="viz-fsm-arrow" markerWidth="7" markerHeight="7" refX="6" refY="3.5" orient="auto">
            <path d="M0,0 L7,3.5 L0,7 Z" fill="var(--color-ink-soft)" />
          </marker>
        </defs>
        {snapshot.edges.map((e) => {
          const a = byId.get(e.from);
          const b = byId.get(e.to);
          if (!a || !b) return null;
          const active = hl.has(e.from) && hl.has(e.to);
          return (
            <path
              key={e.id}
              d={edgePath(a.x, a.y, b.x, b.y, e.bend ?? 10)}
              fill="none"
              stroke={active ? "var(--color-navy)" : "var(--color-rule-strong)"}
              strokeWidth={active ? 2.2 : 1.4}
              vectorEffect="non-scaling-stroke"
              markerEnd="url(#viz-fsm-arrow)"
            />
          );
        })}
      </svg>
      {snapshot.edges.map((e) => {
        const a = byId.get(e.from);
        const b = byId.get(e.to);
        if (!a || !b || !e.label) return null;
        return (
          <span
            key={`el-${e.id}`}
            className="absolute -translate-x-1/2 -translate-y-1/2 rounded bg-surface/85 px-1 text-[10px] whitespace-nowrap text-muted-foreground"
            style={{ left: `${(a.x + b.x) / 2}%`, top: `${(a.y + b.y) / 2 + (e.bend ?? 10) / 2}%` }}
          >
            {e.label}
          </span>
        );
      })}
      {snapshot.nodes.map((n) => {
        const isActive = hl.has(n.id);
        const isPivot = pivotId === n.id;
        return (
          <div
            key={n.id}
            data-fsm-node={n.id}
            className={cn(
              "absolute w-28 -translate-x-1/2 -translate-y-1/2 rounded-lg border bg-surface px-2 py-2 text-center shadow-sm sm:w-32",
              isActive ? "border-navy ring-2 ring-navy/60" : "border-rule",
              isPivot && "border-dashed border-rust",
            )}
            style={{ left: `${n.x}%`, top: `${n.y}%` }}
          >
            <p className="text-[13px] font-bold text-foreground">{n.label}</p>
            <div className="mt-1 min-h-5" aria-hidden="true" />
          </div>
        );
      })}
      {/* Tokens live in one flat layer keyed by stable id, so Motion can
          glide a token between state boxes when its nodeId changes. */}
      {snapshot.tokens.map((t) => {
        const node = byId.get(t.nodeId);
        const siblings = tokensByNode.get(t.nodeId) ?? [];
        const idx = siblings.findIndex((s) => s.id === t.id);
        const offsetY = 14 + idx * 22 - ((siblings.length - 1) * 22) / 2;
        if (!node) return null;
        return (
          <motion.span
            key={t.id}
            data-token={t.id}
            initial={{ opacity: 0, scale: 0.6 }}
            animate={{ left: `${node.x}%`, top: `${node.y}%`, y: offsetY, opacity: 1, scale: 1 }}
            transition={trans}
            className={cn(
              "absolute z-10 -translate-x-1/2 -translate-y-1/2 rounded-full px-1.5 py-px text-[10px] font-bold shadow-sm",
              toneClasses(t.tone),
            )}
          >
            {t.label}
          </motion.span>
        );
      })}
    </div>
  );
}
