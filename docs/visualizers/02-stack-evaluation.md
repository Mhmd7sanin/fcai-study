# 02 · Stack Evaluation — Decisions from Live Evidence

> Method (2026-12-31): built-in web search was unavailable
> (provider credits exhausted, HTTP 402 — recorded honestly), so
> evidence was pulled directly from the **npm registry** (versions,
> licenses, sizes, peer ranges, weekly downloads), the **GitHub API**
> (repo stars/activity/licenses), **DuckDuckGo Lite** result pages,
> and the **skills CLI** (`npx skills find`). Raw responses were
> saved during research; numbers below are that evidence, frozen at
> research time. Re-verify versions at implementation kickoff.
>
> Site constraints every candidate was judged against: **Next.js
> 16.5.3 static export** (`output: "export"`, no server runtime),
> **React 19.2.4**, Tailwind 4 design tokens, no global store
> today (hooks/`useReducer` state pattern), lazy per-route bundles,
> `prefers-reduced-motion` + ARIA requirements.

## Decision summary

| Layer | Choice | One-line reason |
|-------|--------|-----------------|
| Stage rendering | **Hand-authored SVG + HTML** (project-owned renderers) | Only option that keeps DOM text (a11y, selection, i18n-free labels), token theming, and testability |
| Tree layout | **`d3-hierarchy` `tree()`** behind one adapter module | Tiny (102 KB unpacked), ISC, ~39.6M dl/wk, battle-tested tidy-tree; single import site in `tree/tidy-layout.ts` |
| DAG layout | **Authored ranks** in v1; `@dagrejs/dagre` held in reserve | Datapath graphs are fixed topologies; dagre is 1.4 MB unpacked — only pay it if a free-form DAG subject arrives |
| Animation | **`motion` package (`motion/react`), v15 line** | MIT, React ^18‖^19 peer ✓, ~35M dl/wk, layout/FLIP animation built for exactly this; successor of framer-motion |
| Player state | **`useReducer` hook** (existing project pattern) | No store dependency in the app today; player state is local to the page |
| Fallback animation lib | `@react-spring/web` | MIT, 55 KB unpacked, React 19 peer ✓ — swap if Motion layout anim misbehaves on SVG transforms |
| Everything else | **Reuse**: existing UI kit (`components/ui`), tokens (`globals.css`), fence patterns (`fence.tsx`), Vitest + Playwright | Zero new surface area |

## Evidence table — candidate libraries (npm registry, 2026-12-31)

| Package | Latest | License | Unpacked | Weekly downloads | React peers | Verdict |
|---------|--------|---------|----------|------------------|-------------|---------|
| `motion` | 15.0.4 | MIT | 1.09 MB | 35,045,899 | `^18 \|\| ^19` ✓ | **CHOSEN** for animation (`motion/react` entry) |
| `framer-motion` | 15.0.4 | MIT | 10.6 MB | — | `^18 \|\| ^19` ✓ | Same Motion team/version line; use `motion` (current name) |
| `d3-hierarchy` | 3.1.3 | ISC | 102 KB | 39,585,684 | — | **CHOSEN** for tidy-tree layout only |
| `@react-spring/web` | 10.1.2 | MIT | 55 KB | — | `^16.8–^19` ✓ | Fallback |
| `@xyflow/react` | 13.1.0 | MIT | 1.31 MB | 23,096,174 | `>=18` ✓ | **Deferred** — node-editor paradigm, see below |
| `cytoscape` | 3.35.1 | MIT | 5.70 MB | 27,760,088 | — | **Rejected** — imperative, heavy, DOM-styling fight |
| `@dagrejs/dagre` | 3.1.5 | MIT | 1.41 MB | — | — | Reserve, lazy-only |
| `konva` / `react-konva` | 10.14.0 / 19.3.2 | MIT | 1.9 MB / 98 KB | — | react-konva peers `react@^19.3.0` ✗ | **Rejected** — peer-range **conflicts with site's React 19.2.4**; canvas a11y/text limits |
| `pixi.js` | 8.24.0 | MIT | 79.2 MB | — | — | **Rejected** — WebGL game engine scale |
| `vis-network` | 10.3.20 | MIT/Apache-2.0 | 81.1 MB | — | — | **Rejected** — size |
| `elkjs` | 0.12.2 | EPL-2.0 **OR GPL-3.0** | 8.05 MB | — | — | **Rejected** — copyleft contamination risk for an MIT project |
| `sigma` | 4.1.4 | MIT | 3.41 MB | — | — | **Rejected** — WebGL big-graph renderer; wrong problem |
| `animejs` | 5.1.0 | MIT | 2.41 MB | 1,116,075 | (v5 rewrite) | **Rejected** — imperative timelines fight declarative scrubbing |
| `zust`and (`zustand`) | 5.1.1 | MIT | 110 KB | — | `>=18` ✓ | **Not now** — no store in app today; revisit only if viz state must sync across pages |

Unpacked size overstates bundle impact (tree-shaking + entry-point
imports); it is used here as a *relative weight* signal, which is
the honest way to compare a 102 KB layout lib against an 81 MB
network suite. Final numbers get verified against real
`.next` output in Sprint 1's gate (doc 07) with a hard budget.

## Why not React Flow / Cytoscape (the two "obvious" graph libs)?

Both are excellent — for **node editors**. React Flow's core value
(pan/zoom canvas, draggable nodes, edge handles, minimap) is
precisely what a pedagogy visualizer must *not* offer, and its
1309 KB unpacked surface buys interactions we would disable.
Cytoscape's imperative element-style API fights Tailwind tokens,
React keyed rendering, and ARIA; its 5.7 MB unpacked weight is
~55× the tidy-tree module we actually need. Descriptor: *"React
Flow vs Cytoscape: choose the right graph engine"* comparisons
(visualflow.dev, radar.firstaimovers.com — surfaced via search;
full text was JS-rendered and not fetchable via curl, flagged
here rather than quoted) converge on the same split: editor-grade
graphs vs. fixed pedagogical diagrams. **Revisit trigger:** a
future subject needs students to *arrange* a graph by hand
(e.g. draw-your-own state machine graded by the app). Until then,
hand-authored SVG renderers — with Motion doing the moving — are
smaller, accessible, and fully themeable.

## Why Motion for animation (vs CSS transitions, react-spring, anime.js)

- **Layout animation is the feature.** Rotations/recolor flows need
  FLIP-style movement of keyed SVG nodes between snapshots.
  Motion's `layout` handling + `useTransform` for edge paths is
  purpose-built for this; pure CSS transitions can't interpolate
  between two arbitrary layouts (each node would need manually
  computed deltas — actually feasible… but re-implementing springs,
  staggering, exit animations, and reduced-motion handling by hand
  is weeks of risk for zero student benefit).
- **Current & maintained:** v15 line (Dec 2026 registry), React 19
  peers satisfied, official team skill ecosystem (installed, doc 08).
- **Scrub compatibility:** Motion animates *toward* the current
  snapshot's layout; scrubbing just sets a new target — the player
  remains a pure index machine. Timelines stay in the player hook,
  never inside Motion.
- Exit criteria: if SVG `layout` on `<g>` elements proves janky in
  Sprint 1 profiling, swap point is isolated (renderer internals
  only) and `@react-spring/web` is the drop-in fallback. Both are
  behind the renderer interface by design.

## Why custom SVG stages (vs canvas/Konva/Pixi/Sigma)

| Criterion | SVG/HTML | Canvas/WebGL |
|-----------|----------|--------------|
| Text rendering (labels, Arabic-free but dense) | real text, crisp, selectable | manual hit-testing, blurry at zoom |
| Accessibility | nodes can carry `<title>`, roles, focus | opaque bitmap — SR-hostile |
| Theming with Tailwind tokens | classes + CSS vars directly | color constants duplicated in JS |
| Testing | Testing Library queries node ids/text | pixel/snapshot only |
| Cost at our sizes (≤127 nodes) | trivial | trivial too — but buys nothing |

## Existing open-source visualizers — adapt patterns, not code

GitHub API evidence (search, 2026-12-31):

| Repo | ★ | Last push | License | Lesson for us |
|------|---|-----------|---------|---------------|
| `algorithm-visualizer/algorithm-visualizer` | 49,928 | 2024-06-09 | MIT | The canonical step-trace ("tracer") platform. **Pattern adopted** (precomputed steps + player). Code not reused: it's a code-editor product (run user code, tracers), wrong paradigm, and maintenance has stalled since mid-2024. |
| `enjalot/algovis` | 1,775 | 2022-12-05 | none listed | Curated link collection — bibliography value only; **no license = no reuse**. |
| `ovidiuch/illustrated-algorithms` | 2,751 | 2018-12-16 | MIT | Charming, ancient. Historical reference only. |
| `clementmihailescu/Pathfinding-Visualizer` | 1,743 | 2023-09-23 | none | Grid-animation UX reference; no license. |
| `erikbrinkman/d3-dag` | 1,540 | **2026-12-30** | MIT | Actively maintained DAG layout — the reserve option if authored ranks ever stop being enough (compare vs dagre at that time). |
| `d3/d3-hierarchy` | 1,287 | **2026-12-16** | ISC | **Adopted** (tidy tree). |
| `Irval1337/TreeManager` | 7 | 2023-05-10 | MIT | RB/AVL/splay in C++ desktop — educational case-study reference for fixup case enumeration only. |
| `Arshanhp/RBTree-Visualizer` | 4 | 2026-02-17 | MIT | Recent Python RB visualizer claiming CLRS insert/delete animation — **read during Sprint 1** as a case-checklist cross-reference (behavior, not code). |
| `Zephyrex21/rbt-visualizer` | 5 | 2026-06-27 | none | No license → look, don't touch. |
| OS-simulator repos (`Ayushkumar418/OS_SIMULATOR-Web_App`, `Suhailulu/disk-scheduling-simulator`, …) | ≤12 | 2026 | mostly none | Confirms demand & feature sets (scheduling, disk, paging demos) but all unlicensed/toy-grade → **build ours natively**, borrow feature checklists only. |
| COA pipeline simulators (Java, 2015–2026, ★0–2) | ≤2 | mixed | none/GPL | Academic simulators exist but are Java-desktop or unlicensed; our datapath/pipeline vizs are authored from P&H diagrams (doc 05), with the existing `coa-datapath`/`coa-pipeline` posters as the visual source of truth. |

**License hygiene rule (from this evidence):** most repos in this
space carry no license or are stale; copying code from them would
be both illegal-by-default and a maintenance trap. We adopt the
*step-trace pattern* (an idea, not expression) and author all code
in-project. Any future external snippet must be MIT/ISC/Apache/BSD
with attribution recorded in the visualizer's folder README.

## Skills fetched for this feature (detail in doc 08)

Installed into project `.agents/skills/` from GitHub via the
skills CLI: official `motiondivision/ai-kit@motion`,
`vercel-labs/agent-skills@vercel-react-best-practices` (1M
installs), `affaan-m/ecc@motion-patterns` (11K),
`freshtechbro/claudedesignskills@motion-framer` (8.2K),
`affaan-m/ecc@react-performance` (10.6K). Honest gaps: no
dominant D3 skill exists (best found: 257 installs) and no
≥1K-install accessibility-animation skill — the engine therefore
pins its own a11y rules in doc 01 §11, and authoring a project-local
`visualizer-engine` skill is a Sprint-1 task (doc 07).

## Version-pinning policy for implementation

- `motion` — pin `^15` line confirmed at Sprint-1 kickoff
  (`motion/react` entry); never `framer-motion` import (same lib,
  old name; registry shows both at 15.0.4 — pick `motion`).
- `d3-hierarchy` — pin `^3` (3.1.3 at research time); import only
  `{ hierarchy, tree }`; the adapter module is the sole import site
  so a swap touches one file.
- No other new dependencies in the engine spine. Dagre/d3-dag and
  react-spring stay documented reserves, added only on a recorded
  trigger.
