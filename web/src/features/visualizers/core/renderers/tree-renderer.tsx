"use client";

/**
 * Animated tree stage. Nodes are keyed by stable machine ids and glide
 * (Motion) between tidy-layout positions of consecutive snapshots, so
 * rotations read as physical movement. Edges animate their path `d`.
 */
import { useMemo } from "react";
import { AnimatePresence, motion } from "motion/react";
import { layoutTree } from "./tidy-layout";
import type { RendererCommonProps, TreeFill, TreeViewNode } from "./renderer.types";

interface TreeRendererProps extends RendererCommonProps {
  root: TreeViewNode | null;
  emptyLabel?: string;
}

interface FlatNode { node: TreeViewNode; parentId: string | null }

function flatten(root: TreeViewNode): FlatNode[] {
  const out: FlatNode[] = [];
  const walk = (n: TreeViewNode, parentId: string | null) => {
    out.push({ node: n, parentId });
    n.children.forEach((c) => walk(c, n.id));
  };
  walk(root, null);
  return out;
}

function fillColor(fill: TreeFill | undefined): { bg: string; fg: string } {
  switch (fill) {
    case "red": return { bg: "var(--color-rust)", fg: "#fff" };
    case "black": return { bg: "var(--color-navy)", fg: "#fff" };
    case "rust": return { bg: "var(--color-rust)", fg: "#fff" };
    case "moss": return { bg: "var(--color-moss)", fg: "#fff" };
    case "gold": return { bg: "var(--color-gold)", fg: "#fff" };
    case "navy": return { bg: "var(--color-navy)", fg: "#fff" };
    default: return { bg: "var(--color-surface)", fg: "var(--color-ink)" };
  }
}

function edgePath(x1: number, y1: number, x2: number, y2: number): string {
  const midY = (y1 + y2) / 2;
  return `M ${x1} ${y1} C ${x1} ${midY}, ${x2} ${midY}, ${x2} ${y2}`;
}

export function TreeRenderer({ root, highlight, pivotId, instant, emptyLabel = "empty tree" }: TreeRendererProps) {
  const layout = useMemo(() => (root ? layoutTree(root) : null), [root]);
  const flat = useMemo(() => (root ? flatten(root) : []), [root]);

  if (!root || !layout) {
    return (
      <div className="flex h-40 items-center justify-center text-sm text-muted-foreground" data-testid="viz-tree-empty">
        ∅ {emptyLabel}
      </div>
    );
  }

  const hl = new Set(highlight);
  const trans = instant
    ? { duration: 0 }
    : { type: "tween" as const, duration: 0.5, ease: "easeInOut" as const };
  const pos = (id: string) => layout.positions.get(id) ?? { x: 0, y: 0 };

  return (
    <svg
      viewBox={`0 0 ${layout.width} ${layout.height}`}
      className="h-auto w-full"
      style={{ minWidth: 480 }}
      role="group"
      aria-label="Tree diagram"
      data-testid="viz-tree"
    >
      <AnimatePresence>
        {flat.map(({ node, parentId }) => {
          const p = pos(node.id);
          if (!parentId) return null;
          const pp = pos(parentId);
          const active = hl.has(node.id) || hl.has(parentId);
          return (
            <motion.path
              key={`e-${parentId}-${node.id}`}
              initial={{ opacity: 0 }}
              animate={{ d: edgePath(pp.x, pp.y + 16, p.x, p.y - 16), opacity: 1 }}
              transition={trans}
              fill="none"
              stroke={active ? "var(--color-navy)" : "var(--color-rule-strong)"}
              strokeWidth={active ? 2.5 : 1.5}
            />
          );
        })}
      </AnimatePresence>
      <AnimatePresence>
        {flat.map(({ node }) => {
          if (node.nil) {
            const p = pos(node.id);
            return (
              <motion.g key={node.id} initial={{ opacity: 0 }} animate={{ x: p.x, y: p.y, opacity: 0.55 }} transition={trans}>
                <path d="M 0 -7 L 7 0 L 0 7 L -7 0 Z" fill="none" stroke="var(--color-ink-soft)" strokeWidth="1.2" strokeDasharray="3 2" />
                <text textAnchor="middle" dy="2.5" fontSize="8" fill="var(--color-ink-soft)">∅</text>
              </motion.g>
            );
          }
          const p = pos(node.id);
          const c = fillColor(node.fill);
          const isActive = hl.has(node.id);
          const isPivot = pivotId === node.id;
          return (
            <motion.g
              key={node.id}
              data-node-id={node.id}
              initial={{ opacity: 0 }}
              animate={{ x: p.x, y: p.y, opacity: 1 }}
              exit={{ opacity: 0 }}
              transition={trans}
            >
              {isActive ? <circle r="24" fill="none" stroke="var(--color-navy)" strokeWidth="2.5" /> : null}
              {isPivot ? (
                <circle r="28" fill="none" stroke="var(--color-rust)" strokeWidth="2" strokeDasharray="5 4" />
              ) : null}
              <circle r="19" fill={c.bg} stroke="var(--color-rule-strong)" strokeWidth="1" />
              <text textAnchor="middle" dy="1" dominantBaseline="middle" fontSize="13" fontWeight="700" fill={c.fg}>
                {node.label}
              </text>
              {node.sublabel ? (
                <text textAnchor="middle" dy="34" fontSize="10" fill="var(--color-ink-soft)">
                  {node.sublabel}
                </text>
              ) : null}
            </motion.g>
          );
        })}
      </AnimatePresence>
      {flat.map(({ node, parentId }) => {
        if (!parentId || !node.edgeLabel) return null;
        const p = pos(node.id);
        const pp = pos(parentId);
        return (
          <text key={`el-${node.id}`} x={(p.x + pp.x) / 2} y={(p.y + pp.y) / 2 - 4}
            textAnchor="middle" fontSize="10" fill="var(--color-ink-soft)">
            {node.edgeLabel}
          </text>
        );
      })}
    </svg>
  );
}
