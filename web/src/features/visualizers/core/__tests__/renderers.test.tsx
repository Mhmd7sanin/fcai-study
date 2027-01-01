import { render, screen } from "@testing-library/react";
import { describe, expect, it } from "vitest";
import { TreeRenderer } from "../renderers/tree-renderer";
import { DagRenderer } from "../renderers/dag-renderer";
import { TimelineRenderer } from "../renderers/timeline-renderer";
import { layoutTree } from "../renderers/tidy-layout";
import type { TreeViewNode } from "../renderers/renderer.types";

const tree = (rotated: boolean): TreeViewNode => ({
  id: "root", label: "20", fill: "black",
  children: rotated
    ? [
        { id: "n10", label: "10", fill: "red", edgeLabel: "L", children: [] },
        { id: "n40", label: "40", fill: "black", edgeLabel: "R", children: [
          { id: "n30", label: "30", fill: "red", edgeLabel: "L", children: [] },
          { id: "n50", label: "50", fill: "red", edgeLabel: "R", children: [] },
        ] },
      ]
    : [
        { id: "n10", label: "10", fill: "red", edgeLabel: "L", children: [] },
        { id: "n30", label: "30", fill: "red", edgeLabel: "R", children: [
          { id: "nil1", label: "∅", nil: true, children: [] },
          { id: "n40", label: "40", fill: "black", edgeLabel: "R", children: [] },
        ] },
      ],
});

describe("TreeRenderer + tidy layout", () => {
  it("lays out children without overlap and centers parents over subtrees", () => {
    const layout = layoutTree(tree(false));
    // Tidy-tree guarantee: nodes on the same depth never share an x;
    // different depths may legitimately align (contour merging).
    const byDepth = new Map<number, number[]>();
    for (const p of layout.positions.values()) {
      byDepth.set(p.y, [...(byDepth.get(p.y) ?? []), p.x]);
    }
    for (const xs of byDepth.values()) {
      expect(new Set(xs).size).toBe(xs.length);
      expect([...xs].sort((a, b) => a - b)).toEqual(xs); // insertion order is left-to-right
    }
    const root = layout.positions.get("root")!;
    const left = layout.positions.get("n10")!;
    const right = layout.positions.get("n30")!;
    expect(left.x).toBeLessThan(root.x);
    expect(right.x).toBeGreaterThan(root.x);
    expect(root.y).toBeLessThan(left.y);
  });

  it("renders keyed nodes and moves them between snapshots (rotation)", () => {
    const { rerender } = render(<TreeRenderer root={tree(false)} highlight={["n30"]} instant />);
    expect(screen.getByText("30")).toBeInTheDocument();
    rerender(<TreeRenderer root={tree(true)} highlight={["n40"]} pivotId="root" instant />);
    // Same stable ids, still present after the rotation.
    expect(screen.getByText("40")).toBeInTheDocument();
    expect(screen.getByText("10")).toBeInTheDocument();
    const node40 = document.querySelector('[data-node-id="n40"]');
    expect(node40).not.toBeNull();
  });

  it("renders NIL sentinels and an empty state", () => {
    render(<TreeRenderer root={tree(false)} highlight={[]} instant />);
    expect(screen.getAllByText("∅").length).toBeGreaterThan(0);
    const { unmount } = render(<TreeRenderer root={null} highlight={[]} emptyLabel="empty tree" />);
    expect(screen.getByTestId("viz-tree-empty")).toBeInTheDocument();
    unmount();
  });
});

describe("DagRenderer", () => {
  it("renders authored nodes and edges with highlight roles", () => {
    render(
      <DagRenderer
        snapshot={{
          nodes: [
            { id: "pc", label: "PC", x: 10, y: 50 },
            { id: "im", label: "Instr. Memory", x: 38, y: 30 },
            { id: "mux", label: "ALU Src Mux", x: 64, y: 50, tone: "gold" },
          ],
          edges: [
            { id: "e1", from: "pc", to: "im" },
            { id: "e2", from: "im", to: "mux", label: "read data", active: true },
          ],
        }}
        highlight={["im"]}
        pivotId="mux"
        height={220}
      />,
    );
    expect(screen.getByText("Instr. Memory")).toBeInTheDocument();
    expect(screen.getByText("read data")).toBeInTheDocument();
    expect(document.querySelector('[data-dag-node="mux"]')).not.toBeNull();
  });
});

describe("TimelineRenderer", () => {
  it("marks context-switch overhead with a dedicated striped treatment", () => {
    render(
      <TimelineRenderer
        snapshot={{
          axisMax: 4,
          lanes: [{
            id: "cpu",
            label: "CPU",
            segments: [
              { id: "p1", start: 0, end: 2, label: "P1", tone: "navy" },
              { id: "cs", start: 2, end: 3, label: "CS", tone: "plain", variant: "context-switch" },
              { id: "p2", start: 3, end: 4, label: "P2", tone: "rust" },
            ],
          }],
        }}
        highlight={[]}
        instant
      />,
    );

    const contextSwitch = document.querySelector('[data-segment-id="cs"]');
    expect(contextSwitch).toHaveAttribute("data-segment-variant", "context-switch");
    expect(contextSwitch).toHaveClass("bg-zinc-900", "border-2");
    expect(contextSwitch?.getAttribute("style")).toContain("repeating-linear-gradient");
    expect(contextSwitch).toHaveAttribute("title", "Context switch overhead (2–3)");
  });
});
