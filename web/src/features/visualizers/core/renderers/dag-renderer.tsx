"use client";

/**
 * Positioned directed-graph stage for authored topologies (CAO datapath,
 * dependency graphs). Node x/y are authored percentages by the viz;
 * edges are quadratic curves in the same coordinate space.
 */
import { cn } from "@/lib/utils";
import { ROLE_CLASSES, toneClasses } from "../color-roles";
import type { DagSnapshot, RendererCommonProps } from "./renderer.types";

interface DagRendererProps extends RendererCommonProps {
  snapshot: DagSnapshot;
  height?: number;
}

export function DagRenderer({ snapshot, highlight, pivotId, height = 360 }: DagRendererProps) {
  const hl = new Set(highlight);
  const byId = new Map(snapshot.nodes.map((n) => [n.id, n]));

  return (
    <div className="relative min-w-[560px]" style={{ height }} data-testid="viz-dag" role="group" aria-label="Diagram">
      <svg className="absolute inset-0 h-full w-full" viewBox="0 0 100 100" preserveAspectRatio="none" aria-hidden="true">
        <defs>
          <marker id="viz-dag-arrow" markerWidth="7" markerHeight="7" refX="6" refY="3.5" orient="auto">
            <path d="M0,0 L7,3.5 L0,7 Z" fill="var(--color-ink-soft)" />
          </marker>
        </defs>
        {snapshot.edges.map((e) => {
          const a = byId.get(e.from);
          const b = byId.get(e.to);
          if (!a || !b) return null;
          const active = e.active || (hl.has(e.from) && hl.has(e.to));
          const mx = (a.x + b.x) / 2;
          const my = (a.y + b.y) / 2;
          return (
            <path
              key={e.id}
              d={`M ${a.x} ${a.y} Q ${mx} ${my} ${b.x} ${b.y}`}
              fill="none"
              stroke={active ? "var(--color-navy)" : "var(--color-rule-strong)"}
              strokeWidth={active ? 2.2 : 1.4}
              vectorEffect="non-scaling-stroke"
              markerEnd="url(#viz-dag-arrow)"
            />
          );
        })}
      </svg>
      {snapshot.nodes.map((n) => (
        <div
          key={n.id}
          data-dag-node={n.id}
          className={cn(
            "absolute w-36 max-w-[36%] -translate-x-1/2 -translate-y-1/2 rounded-lg border px-2 py-1.5 text-center shadow-sm",
            toneClasses(n.tone ?? "plain", true),
            hl.has(n.id) && ROLE_CLASSES.active,
            pivotId === n.id && ROLE_CLASSES.pivot,
          )}
          style={{ left: `${n.x}%`, top: `${n.y}%` }}
        >
          <p className="text-xs font-bold">{n.label}</p>
          {n.sublabel ? <p className="text-[10px] opacity-80">{n.sublabel}</p> : null}
        </div>
      ))}
      {snapshot.edges.map((e) => {
        const a = byId.get(e.from);
        const b = byId.get(e.to);
        if (!a || !b || !e.label) return null;
        return (
          <span
            key={`el-${e.id}`}
            className="absolute -translate-x-1/2 -translate-y-1/2 rounded bg-surface/85 px-1 text-[10px] whitespace-nowrap text-muted-foreground"
            style={{ left: `${(a.x + b.x) / 2}%`, top: `${(a.y + b.y) / 2}%` }}
          >
            {e.label}
          </span>
        );
      })}
    </div>
  );
}
