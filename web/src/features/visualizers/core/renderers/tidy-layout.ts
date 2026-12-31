/**
 * Tidy-tree layout adapter — the ONLY d3-hierarchy import site in the app.
 * Reingold–Tilford layout via d3's tree(): subtrees never overlap and
 * parents sit centered over children, which keeps rotations readable.
 */
import { hierarchy, tree } from "d3-hierarchy";
import type { TreeViewNode } from "./renderer.types";

export interface PlacedNode { x: number; y: number }
export interface TreeLayout {
  positions: ReadonlyMap<string, PlacedNode>;
  width: number;
  height: number;
}

interface LayoutOpts {
  nodeWidth?: number;
  levelHeight?: number;
}

export function layoutTree(root: TreeViewNode, opts: LayoutOpts = {}): TreeLayout {
  const nodeWidth = opts.nodeWidth ?? 72;
  const levelHeight = opts.levelHeight ?? 88;
  const layout = tree<TreeViewNode>()
    .nodeSize([nodeWidth, levelHeight])
    .separation((a, b) => (a.parent === b.parent ? 1 : 1.25));
  const laid = layout(hierarchy(root, (n) => n.children as TreeViewNode[]));

  const positions = new Map<string, PlacedNode>();
  let minX = Infinity;
  let maxX = -Infinity;
  let maxY = -Infinity;
  laid.each((n) => {
    positions.set(n.data.id, { x: n.x, y: n.y });
    minX = Math.min(minX, n.x);
    maxX = Math.max(maxX, n.x);
    maxY = Math.max(maxY, n.y);
  });

  const shiftX = nodeWidth / 2 - minX;
  const shiftY = levelHeight / 2;
  for (const p of positions.values()) {
    p.x += shiftX;
    p.y += shiftY;
  }
  return {
    positions,
    width: maxX + shiftX + nodeWidth / 2,
    height: maxY + shiftY + levelHeight / 2,
  };
}
