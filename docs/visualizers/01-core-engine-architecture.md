# 01 · Core Visualizer Engine Architecture

The engine is deliberately small: a **step-trace player** driven by
**pure domain machines**, rendered by **shape-class renderers**.
Everything subject-specific (Red-Black trees, CPU scheduling, caches)
lives outside the engine as a machine + a renderer choice. Adding a
subject = writing new machines, never touching the player.

---

## 0. Source fidelity — the non-negotiable rule (added 2026-12-31 after first-wave audit)

> **A visualizer may only visualize what the professor actually teaches,
> with the parameters and naming the professor actually uses.**
> Nothing invented, nothing imported from memory of a different edition.

Source hierarchy (strongest first), all inside this repo:

1. `subjects/<id>/Exam syllabus.txt` — the prof's own chapter/section list
   (authoritative scope; note it can differ from the JSON sections in
   `data/subjects/<id>.subject.json` — flag discrepancies, follow the txt).
2. Lecture/chapter PDFs in `subjects/<id>/lectures|chapters/` (often
   "Modified by Dr …" — the prof's own slides) and lab PDFs in `labs/`
   (the worked parameters students are trained on).
3. The textbook PDF in `subjects/<id>/Book/` — **check the edition**
   (OS = Silberschatz **9th** ed.; CAO = P&H *Computer Organization and
   Design*). Section numbers and examples differ between editions.
4. The study-guide sources in `scripts/study-guide-generation/typst/<id>/`
   (already prof-aligned summaries; their worked examples are the standard).
5. `data/questions/<id>/` — past-paper phrasing/parameters the exams use.

Rules that follow:

- **Parameters verbatim:** defaults, ranges, example values, formulas,
  and constants in a visualizer trace to a cited source above (recorded
  in the visualizer's definition doc, template §0). Scaled-down toy
  examples are allowed **only where the prof/book itself uses toy
  scales** (e.g. Silberschatz "32-byte memory, 4-byte pages"; P&H 8-line
  cache trace) — and then prefer the prof's own toy numbers.
- **Naming verbatim:** algorithm names, state names, trigger labels,
  stage names, and field names use the prof/book wording (e.g. OS Ch 3
  triggers = *Admitted / Scheduler dispatch / Interrupt / I/O or event
  wait / I/O or event completion / Exit*; P&H forwarding = *forwarding
  (bypassing)*; SRTF = preemptive SJF).
- **Scope verbatim:** if the syllabus txt lists a topic (e.g. OS Ch 6
  multilevel queue, Ch 9 LFU/MFU + page-fault frequency), it is in scope
  even if the JSON sections omit it; if it does not list it, it is out
  of scope even if other textbooks teach it (e.g. no HRRN — not in prof
  Ch 6 slides/guide).
- **Deviation log:** any deliberate simplification (caps, toy sizes)
  is recorded in the viz definition with the source line it deviates
  from and why. Undocumented deviations fail review.

First-wave audit (2026-12-31) applied this retroactively: see the
source tables in `04`/`05` and `subjects/os.md`/`coa.md`.

## 1. The step model (the heart of the engine)

This is the proven pattern from every successful algorithm visualizer
(Algorithm Visualizer's tracers, VisuAlgo's step player, textbook
simulators): **don't animate imperatively — precompute the whole
trace, then play it back.**

```ts
// web/src/features/visualizers/core/step.types.ts  (<80 lines)
interface VizStep<S> {
  /** 0-based position in the trace; also array index. */
  index: number;
  /** Machine-defined step kind, e.g. "insert.descend", "rb.rotate-left",
      "sched.dispatch", "cache.miss". Drives renderer styling + tests. */
  kind: string;
  /** Immutable snapshot of the machine state AFTER this step.
      Scrubbing = changing the index. Nothing is ever recomputed. */
  state: S;
  /** Student-facing explanation rendered UNDER the visualizer. */
  narration: {
    title: string;        // "Case 2: uncle is red"
    body: string;         // templated prose with the real values
    why?: string;         // expandable "Why?" deepening (optional)
  };
  /** Ids the renderer must emphasize this step (nodes, frames, rows…). */
  highlight: readonly string[];
  /** Pseudocode lines to light up in the code pane (optional). */
  codeLines?: readonly number[];
  /** Relative playback weight: rotations/recolors get more time than
      plain descend steps. Player multiplies by base step duration. */
  weight: number; // 0.5 – 3
}
```

```ts
// A machine is just two pure functions. No React, no DOM, no timers.
interface VizMachine<S, Op> {
  initial(): S;
  /** Returns the ordered steps for ONE user operation, starting from
      `from` (end state of the previous operation). */
  apply(from: S, op: Op): { steps: VizStep<S>[]; endState: S };
}
```

Consequences that fall out of this model for free:

| Requirement | How the step model gives it |
|---|---|
| Play slowly, like a video | Player advances `index` on a timer; duration per step = `weight × baseDuration ÷ speed` |
| Step forward/back | `index ± 1` — snapshots make "back" exact, no inverse operations needed |
| Scrub bar | `index = round(fraction × (n−1))` |
| Coloring matching the explanation | `highlight[]` per step + semantic roles (§5) |
| Explanation under the visualizer | `narration` per step, rendered by the shell (§4) |
| Deterministic tests | Golden traces: fixed ops → assert kinds, highlights, end state |
| Shareable visualizations | Serialize the op list into the URL; trace recomputes identically |

State snapshots are full immutable clones. Visualizer states are
small by design (cap: ≤ 127 tree nodes, ≤ 8 processes, ≤ 64 frames),
so cloning per step is negligible and keeps machines simple — no
structural-sharing cleverness until a profiler says otherwise.

## 2. The player (transport shell)

One React component shell owns playback for every visualizer:

```
┌────────────────────────────────────────────────────────┐
│ [viz title]  [chapter chip]            [op input bar]  │
├────────────────────────────────────────────────────────┤
│                                                        │
│              RENDERER  (SVG / HTML stage)              │
│         current step state + highlights                │
│                                                        │
├────────────────────────────────────────────────────────┤
│ ▸ Step 4 of 11 — Case 2: uncle is red                  │
│   "Your parent is red and so is your uncle. Recolor    │
│    parent and uncle black, grandparent red, and move   │
│    up to the grandparent."           [Why?]            │
│ ┌ pseudocode pane (current line lit) ┐ ┌ invariants ┐ │
│ ◀◀  ▶/❚❚  ▶▶   ━━━━━●━━━━━━━━━━━━  1× ▾   ⛶          │
└────────────────────────────────────────────────────────┘
```

Transport controls (all keyboard-accessible):

- **Play/Pause**, **step back/forward**, **jump to start/end**
- **Scrubber** (range input, `aria-valuetext` = step title)
- **Speed**: 0.25× / 0.5× / 1× / 1.5× / 2× / 3× (persisted in localStorage)
- **Step list**: every step's title is clickable; current step `aria-current`
- Keyboard: `Space` play/pause, `←/→` step, `Home/End`, `1–9` speed,
  `[`/`]` prev/next operation boundary
- `prefers-reduced-motion`: playback still works, but transitions
  become instant cuts (Motion's `useReducedMotion` + a CSS gate)
- Screen readers: narration region is `aria-live="polite"`; stepping
  announces the step title + body. The stage SVG gets
  `role="img"` + a per-step `aria-label` summary.
- **Report issue:** every visualizer page (and the gallery) carries the shared
  `VisualizerReportControl` button → the existing Google-Form report dialog,
  with a click-time snapshot (viz id, chapter, current step kind/title,
  speed/status) attached automatically. Wiring: pass `reportSlot` to
  `VizPlayerShell`. Form-side setup (dropdown options + details field) is the
  Apps Script in `docs/content-pipeline/report-issue.md` § Visualizer reports.

Playback engine: a single `useEffect` interval in the player hook
(`useVizPlayer`), NOT timers inside machines or renderers. Player
state is a `useReducer` in the hook — this matches the codebase's
existing state pattern (hooks + `useState`/`useReducer` throughout
`web/src/features/*`; there is no global store dependency today, and
the player must not grow one just for itself).

```ts
// core/player.types.ts
type PlayerState =
  | { status: "idle";    index: 0 }
  | { status: "playing"; index: number }
  | { status: "paused";  index: number }
  | { status: "ended";   index: number };
```

When the trace ends (last step of last applied operation), status
becomes `ended` and offers "Replay" — the student can immediately
scrub back and re-watch any segment, which is the single most
valuable study behavior in tools like VisuAlgo.

## 3. Operations & input (the "user adds a node" moment)

Each visualizer page has an **operation bar** above the stage:

- Primary input(s) per operation (e.g. RB tree: value field +
  `[Insert] [Delete] [Search]` buttons; scheduling: algorithm select
  + process table editor)
- **Presets**: curated sequences ("Classic insert fixup climb",
  "Delete root with two children") — one click loads an op list
- **Random**: generator with seed display (seed shown so a trace is
  reproducible); respects the machine's documented caps
- **Reset** back to `initial()`

Applying an op appends its steps to the trace and auto-plays from
the first new step. The player then treats the whole session as one
continuous film with operation boundaries marked on the scrubber.

State that must survive a reload/share = the op list only
(`?ops=insert:10,insert:20,delete:10&speed=1`). Initial state is
always `initial()`. This keeps URLs short and traces reproducible.

## 4. The explanation system (narration + pseudocode + invariants)

Three synchronized text channels under the stage, all driven by the
current step:

1. **Narration** (always visible, directly under the stage — the
   exact layout requested): `title` in semibold, `body` prose.
   Authored **by the machine** with real values interpolated, so
   narration stays correct for any input — never hand-written strings
   per visualization instance.
2. **"Why?" expansion** (optional per step): the deeper reason
   ("Recoloring the uncle black restores the invariant that no red
   node has a red parent…"). Keeps the main line short at 3× speed.
3. **Pseudocode pane**: the algorithm's pseudocode for this operation,
   lines listed in the visualizer definition (§6); step's `codeLines`
   light up. This ties the picture to the textbook algorithm students
   must reproduce on paper exams — critical for CAO/OS problem-style
   questions too.
4. **Invariant chips** (optional): live checks rendered by the
   machine, e.g. RB tree: `✓ no red-red`, `✓ equal black-height (3)`,
   `✓ BST order`. Chips turn green/red from the *actual snapshot*,
   computed by a pure `checkInvariants(state)` the machine exports —
   and the same function backs the fuzz tests (§8).

## 5. Coloring & highlighting system

Colors are **semantic roles**, mapped once to the site's existing
design tokens (`web/src/app/globals.css`: `--color-navy`, `--color-rust`,
`--color-moss`, `--color-gold`, subject accents `navy`/`rust`, hairlines
`--color-rule`). The stage never invents new hex values.

| Role | Token | Used for | + non-color cue |
|------|-------|----------|-----------------|
| `active` | navy fill | node/process currently being operated on | bold ring + "▲ you are here" caret |
| `pivot` | rust fill | rotation pivot, victim frame, dispatched process | dashed outline |
| `changed` | gold wash→fill transition | just recolored / just written | pulse once, then settles |
| `match` | moss | search hit, cache hit, TLB hit | ✓ badge |
| `warn` | rust text | invariant broken (transient), page fault, hazard | ⚠ badge |
| `ghost` | muted | NIL leaves, future steps, evicted entries | dashed stroke, 40% opacity |

Rules: (a) no meaning by color alone — every role also changes
shape, badge, or label; (b) a step's `highlight[]` picks roles via
`{ id, role }[]`… simplified: `highlight` = active ids (navy),
`pivotId?: string` (rust), and everything else derives from diffing
consecutive snapshots (the renderer computes "changed" by comparing
step *n* vs *n−1* — machines need not emit it); (c) subject accent
is used for the *frame/furniture*, never for step semantics, so CAO
and OS read identically.

## 6. Renderers by shape class (not by subject)

| Renderer | Shape | Layout | Used by (examples) |
|----------|-------|--------|--------------------|
| `TreeRenderer` | rooted tree | tidy-tree layering (§7) | RB/AVL/BST/heap trees, recursion trees |
| `DagRenderer` | directed acyclic graph | layered (topological ranks) | datapath, dependency graphs, Huffman |
| `TimelineRenderer` | time axis | proportional segments | Gantt charts, pipeline waves, demand paging |
| `GridRenderer` | table/block grid | CSS grid rectangles | cache sets, page tables, frames, memory map |
| `FsmRenderer` | states + transitions | placed boxes + curved arrows | process states, control unit, fetch-decode |
| `ArrayRenderer` | 1-D cells | flex row of cells | sorting, hashing buckets, ready queue |

Each renderer is a pure function `snapshot → SVG/HTML` plus an
animation strategy. Renderers consume the same step contract; the
player shell swaps by the visualizer definition's `renderer` field.
New shapes get new renderers *inside* `core/renderers/`; a renderer
must never import a subject machine.

**Animation between snapshots.** Nodes/blocks carry **stable ids**
assigned by the machine (a tree node keeps its id across rotations —
it's the same node, moved). The renderer positions each id from the
*tidy layout of the current snapshot* and animates `transform`
between layouts (Motion `layout` prop / FLIP). Rotations then look
like rotations — the node physically arcs to its new position —
instead of pop-in/pop-out. Entering nodes fade+scale in, leaving
nodes (deleted key, evicted process) fade out, recolors cross-fade
fills, edges redraw as paths between animated endpoints (computed
from animated positions each frame via Motion's `useTransform`, or
simply CSS-transitioned `d` — see stack doc for the chosen approach).

This is the technical core of "run super smoothly": layout is
arithmetic on ≤127 items, animation is transform/opacity only
(compositor-friendly), and everything else is static derivation.

## 7. Layout engines

| Problem | Engine | Notes |
|---------|--------|-------|
| Tree → (x,y) per node | **tidy tree** (Reingold–Tilford), implemented over `d3-hierarchy`'s `tree()` | 102 KB unpacked, ISC license, ~40M downloads/week (registry evidence). Subtree widths computed bottom-up so rotations don't make the tree jump horizontally more than necessary. NIL leaves render as small `∅` glyphs, not layout children. |
| DAG → ranks + order | `@dagrejs/dagre` | MIT, but 1.4 MB unpacked — **lazy-load only in DAG chunk**, or hand-roll rank assignment for the fixed datapath graph (preferred: datapath topology is static per instruction type, ranks can be authored once). Dagre only if a future subject needs arbitrary DAGs. |
| Timeline segments | proportional arithmetic | trivial; reused by Gantt fence patterns already in `fence.tsx` |
| Grid blocks | CSS/flex sizing from byte offsets | `memmap` fence already proves the pattern |

Layouts are recomputed per snapshot inside the renderer (memoized by
state reference). For a 63-node tree this is microseconds; no worker
needed anywhere in v1.

## 8. Folder structure (project rules: <150 lines/file, feature-owned)

```
web/src/features/visualizers/
├── core/                          # SUBJECT-AGNOSTIC ENGINE (built once)
│   ├── step.types.ts              # VizStep<S>, VizMachine<S,Op> contracts
│   ├── use-viz-player.ts          # transport FSM: play/pause/step/scrub/speed
│   ├── viz-player-shell.tsx       # stage + narration + transport UI (<150)
│   ├── narration-panel.tsx        # title/body/why + aria-live
│   ├── pseudocode-pane.tsx        # lit-line code view
│   ├── transport-bar.tsx          # buttons, scrubber, speed select
│   ├── step-list.tsx              # clickable step titles
│   ├── color-roles.ts             # role → token classes (navy/rust/moss/gold)
│   └── renderers/
│       ├── tree-renderer.tsx      # tidy layout + animated nodes/edges
│       ├── dag-renderer.tsx       # authored-rank layered graph
│       ├── timeline-renderer.tsx  # Gantt / pipeline waves / fault timelines
│       ├── grid-renderer.tsx      # frames, sets, page tables, memmap
│       ├── fsm-renderer.tsx       # state boxes + transition arrows
│       └── array-renderer.tsx     # cells, queues, buckets
├── registry.ts                    # ← the ONLY place subjects register vizs
├── viz-loader.tsx                 # per-visualizer next/dynamic code splitting
├── renderers are under core/renderers/ (tree renderer + tidy-layout adapter included)
└── subjects/                      # ONE folder per subject, one per visualizer inside it
    ├── os/
    │   └── cpu-scheduling/        # machine, types, text, editor, presets, page, tests
    │       # (process-states/ and paging/ players were removed 2026-12-31;
    │       #  their specs remain in docs/visualizers/04 + subjects/os.md)
    ├── coa/
    │   ├── cache/                 # machine, geometry, controls, presets, page, tests
    │   └── pipeline/              # machine, lanes, presets, text, page, tests
    └── algorithms/                # future subject — same shape, e.g.
        └── red-black-tree/        #   doc 03 stays its spec until built
                                   #   (NOT built yet: example only, per owner)
# gallery route: app/subjects/[id]/visualizers/page.tsx + visualizer-gallery.tsx
```

Routes (mirroring existing app-router conventions,
`backing` onto the subject shell/sidebar):

```
/subjects/[id]/visualizers/              ← gallery grouped by chapter
/subjects/[id]/visualizers/[vizId]/      ← player page (?ops=…&speed=…)
/subjects/[id]/visualizers/[vizId]/      ← sidebar "Visualizers" ⭐ NEW
```

The sidebar gains one Study-group link
("Visualizers", `Play`/`Workflow` icon) — the only existing file
modified to ship the feature spine (`sidebar-nav.tsx`, +~6 lines).
Everything else is additive.

The **registry** is the contract that makes subjects pluggable:

```ts
// registry.ts
interface VizDefinition<S, Op> {
  id: string;                 // "red-black-tree", "os-cpu-scheduling"
  subjectId: string;          // "coa" | "os" | future "algorithms"
  chapterId?: string;         // joins syllabus (data/subjects/*.json)
  title: string;
  renderer: "tree" | "dag" | "timeline" | "grid" | "fsm" | "array";
  machine: VizMachine<S, Op>;
  pseudocode?: MassignedListing[];   // per-operation listings
  ops: OpDefinition<Op>[];    // input bar schema (fields, buttons, presets)
  load: () => Promise<{ component: ComponentType }>; // next/dynamic chunk
}
```

Registry entries use `next/dynamic` (`ssr: false` is acceptable for
the stage internals — the page chrome/narration shell still
server-renders for the static export; validate during Sprint 1
whether full SSR of first-step is preferable, it costs nothing).
Because the site is `output: "export"`, dynamic chunks are plain
static files — deep-linking and prerendering both work.

**Not** in the registry: content JSON. Unlike questions/exams,
visualizer definitions are code (machines), so they live in TS.
Only *presets* could become data later; keep them typed TS in v1.

## 9. Shared machine families ("every layer after the first")

Most future visualizers are variations of four machine families.
Build the family once, parametrize forever:

| Family | Reusable core | Instances |
|--------|---------------|-----------|
| **Tree machine** | BST descend/insert/delete skeleton emitting descend/attach steps; layout via `tidy-layout` | RB tree (fixup steps injected), AVL, BST, heap (array-backed variant), splay |
| **Timeline machine** | discrete-event scheduler emitting dispatch/preempt/complete steps over an axis | CPU scheduling, pipeline waves, disk scheduling, demand-paging timelines |
| **Grid machine** | block allocator: place/evict/lookup ops over indexed cells | cache sets, page frames + replacement, contiguous allocation, hashing |
| **FSM machine** | token-on-nodes transition steps | process states, control unit, semaphore queues |

The RB reference (§03) ships the Tree family. OS scheduling ships
Timeline. Paging ships Grid. These three families + DAG/FSM cover
every entry in docs 04–06 — that is the completeness claim of this
architecture: **no future subject requires engine changes, only new
machines and (rarely) a new renderer.**

## 10. Testing strategy (per machine, zero browser needed for most)

1. **Golden traces** — fixed op sequences; assert step-kind sequence,
   highlight ids, narration titles, and end-state shape. Snapshots
   reviewed like API contracts; a narration wording change is a
   deliberate snapshot update.
2. **Invariant fuzzing** — RB: after every op (and every *prefix* of
   the trace) assert all RB properties + BST order + black-height +
   node-count parity with a reference `SortedSet` model. Same pattern
   for paging (frames never double-owned), scheduling (no overlap on
   the Gantt axis, conservation of burst+wait+turnaround).
3. **Player unit tests** — transport FSM transitions, scrub math,
   ended-state replay.
4. **Renderer smoke tests** — Testing Library: step *n* renders node
   ids/positions from snapshot *n*; highlights carry the right roles.
5. **Playwright E2E per visualizer** — apply the canonical preset,
   step to the interesting step, assert narration text + a node has
   the expected `data-role`; screenshot at desktop + mobile widths
   (feeds the existing `test:e2e` suite, `pretest:e2e` builds export).

Quality gates per sprint are enumerated in doc 07.

## 11. Accessibility & performance budgets (hard requirements)

- All interactive controls are real `<button>`/`<input>`; stage is
  `role="img"` with step summary; narration `aria-live`.
- Color never sole carrier (§5). Contrast: text on navy/rust fills
  uses existing `--primary-foreground`-grade pairings; verify at build.
- `prefers-reduced-motion`: no positional interpolation, still steppable.
- Mobile: stage scrolls horizontally inside its card below ~380 px
  (trees) instead of shrinking labels below readability; narration
  stays full-width under the stage — the requested layout.
- Perf: layout+render of a step < 16 ms at caps; player uses
  transform/opacity animations only. **Bundle budget**: initial
  visualizer route JS ≤ 120 KB gz over baseline (Motion + tree layout
  lazy chunks); enforced by checking `.next` build output sizes in
  the sprint gate (doc 07). Home/exam routes: **zero** growth.
- Caps are machine-documented constants (e.g. tree ≤ 63 nodes) and
  inputs are clamped with a friendly message — never silent truncation.

## 12. Relationship to the existing static diagrams

The fence diagrams (`coa-datapath`, `os-paging`, …) remain the
**posters**: still images inside question explanations, unchanged.
The mapping discipline:

- Where a poster exists, the visualizer's *renderer* reuses its
  visual language (same blocks, labels, palette) so students see one
  coherent picture — static in explanations, animated in the player.
- Question explanations gain, later, an optional deep link
  `…/visualizers/os-cpu-scheduling/?ops=…` (one-line fence
  extension; **separate later sprint**, not in the engine spine).
  Note: the `os-paging`/`os-process-states` *players* were removed at owner
  request; the static `os-paging`/`os-process-states` fence diagrams remain.
- Conversely every visualizer page links back to its chapter's
  study guide (`/subjects/[id]/guides/[guideId]/`) — "read the
  chapter, then watch it move".

## 13. What the engine deliberately is NOT

- Not a graph editor (no free node dragging) — pedagogy first;
  students manipulate *operations*, the machine owns topology.
- Not a code-execution sandbox (no user code, no algorithm-visualizer-
  style tracer coding) — machines are authored, trusted, static.
- Not canvas/WebGL — accessibility, text selection, and token theming
  require real DOM/SVG.
- Not SSR-computed traces — machines run client-side only; the static
  export prerenders the shell + first step from the default preset.
