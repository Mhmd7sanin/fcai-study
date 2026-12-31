# 07 · Implementation Roadmap (Vertical Slices)

One visualizer per sprint, end-to-end (machine → renderer → player →
page → tests → deploy), per project rules. **Sprint 1 is the spine**:
it pays for the engine *and* ships the RB-tree insert/search/player
so students touch value immediately. Nothing horizontal is built.

> **Kickoff re-verification (15 min, Sprint 1 Day 1):** re-pull npm
> `motion` + `d3-hierarchy` latest versions/peers (research frozen
> 2026-12-31 in doc 02); run `npx motion-ai` once to wire the Motion
> MCP skill server (installed skill is a pointer — doc 08); confirm
> React 19.2.4 peer acceptance in a scratch install before touching
> `web/package.json`.

## Sprint plan

### Sprint 1 — Engine spine + Red-Black insert/search ⭐ (13 pts)
*The hardest slice: scaffold, CI gates, first routes, deploy proof.*

- `core/`: step contracts, `use-viz-player` (transport FSM), shell
  (stage + narration + transport + scrubber + speed), color roles
- `TreeRenderer` + `tidy-layout.ts` (sole `d3-hierarchy` import site)
- RB machine: `insert` + `search` only (full fixup cases 1–3),
  invariants (BST/red-red/black-height/root), CLRS insert pseudocode
- Registry + gallery page + `[vizId]` route + sidebar Study link
- Input bar: Insert/Search, presets "Hello tree"/"Triangle→line"/"Case-1 climb"
- URL ops state (`?ops=…`); static export prerenders first step
- Tests: golden traces (doc 03 §8 items 1–2), player FSM unit tests,
  Playwright: apply preset → step to Case-2 → narration assert
- **Ship behind:** route live to all (static site — flag = route
  exists only when registry row lands; no server flags possible)

**Gate:** RB invariants green at every final snapshot across fuzz
seed corpus · bundle budget: visualizer chunk ≤120 KB gz over
baseline, **home/exam chunks unchanged** (diff `.next` sizes) ·
keyboard-only completion of insert+replay · reduced-motion cuts ·
mobile 360 px narration legible · `qb-verify` suite green.

### Sprint 2 — RB delete (the complete reference) (8 pts)
- Machine: CLRS delete + fixup cases 1–4, successor-copy animation
- Pseudocode pane: delete listing + lit lines; "click node to delete"
- Presets: "Delete the root", "Random 15"; duplicate/missing-key UX
- Tests: doc 03 §8 items 3–5, 500-op fuzz ×5 seeds, trace monotonicity
- **Gate:** every golden case fires ≥1× in corpus · delete-absent
  emits zero mutation steps · narration snapshot review signed off

### Sprint 3 — OS CPU Scheduling Player (8 pts)
- First `TimelineRenderer` + scheduling machine (FCFS/SJF/SRTF/RR/
  Priority), Gantt in existing fence language, metrics panel
- Process-table editor; textbook-example presets
- **Gate:** conservation checks (no Gantt overlap; Σburst+waiting
  identities) fuzzed · compare-mode deferred flag documented

### Sprint 4 — OS Paging + TLB player (8 pts)
- First `GridRenderer`; page-table edit, address translator, TLB bolt-on, EAT readout
- **Gate:** translation oracle = independent reference implementation in test

### Sprint 5 — OS Page Replacement player (5 pts)
- Grid machine reuse (frames), FIFO/LRU/OPT/Clock, Belady preset
- **Gate:** Belady preset reproduces the textbook fault counts (9 vs 10)

### Sprint 6 — OS Contiguous Allocation (5 pts)
- `memmap`-language grid, first/best/worst-fit, fragmentation readout
- **Gate:** placement divergence preset (first≠best) in golden trace

### Sprint 7 — CAO Cache Mapping Player (8 pts)
- Grid machine reuse #3; associativity policies, tag/index/offset split, AMAT readout
- **Gate:** direct-mapped conflict preset; hit/miss counters vs hand oracle

### Sprint 8 — CAO Single-Cycle Datapath Stepper (13 pts)
- Authored datapath SVG (from `coa-datapath` poster), `DagRenderer`
  over fixed graph, control-signal table, IF→WB steps ×4 instr types
- **Gate:** each instruction type's signal table matches P&H truth
  tables in golden tests; wire-highlight screenshots reviewed

### Sprint 9 — CAO Pipeline Wave + Hazard Animator (8 pts)
- Timeline reuse (instruction×cycle), forwarding routes, stall
  bubbles, CPI readout; forwarding on/off diff mode
- **Gate:** load-use preset costs exactly 1 bubble; bubble-free
  forwarding preset CPI matches theory

### Sprint 10+ — Sync & classics wave (per doc 04/05 waves 2–4)
Race animator → mutex/semaphore P–C → process-state machine →
bounded buffer → dining philosophers (P1) → encoding builder →
number studio → branch PC → Peterson → fork tracer… reprioritized
at Sprint-9 retro. Each = one slice, same gate template.

## Standing quality gate (every sprint, non-negotiable)

```text
[ ] SOURCE FIDELITY: every parameter/name/example traced to the §0
    source table (syllabus txt / lectures / labs / book edition /
    study guide / question bank); deviations logged — see doc 01 §0
[ ] Pure machine unit tests: golden traces + invariant fuzz green
[ ] Player unchanged-or-deliberately-changed (FSM tests updated)
[ ] Narration wording snapshot-reviewed (titles ≤60 chars)
[ ] a11y: keyboard path, aria-live narration, color+label redundancy,
    reduced-motion check, 360px + desktop screenshots
[ ] Bundle: route chunk within budget; home/exams untouched
[ ] qb-verify full suite green (validate → lint → typecheck →
    vitest → build → playwright)
[ ] Registry row + docs/visualizers/subjects/<id>.md spec update
[ ] balance: `npm run sync` still clean (no content regressions)
```

## Risk register

| # | Risk | L×I | Mitigation (built into plan) |
|---|------|-----|-------------------------------|
| R1 | Narration authoring becomes the bottleneck (every machine needs teaching prose) | High×High | Templates with values (doc 03 §4); narration snapshots reviewed like code; `why` optional; sprint estimates include writing time, machines are the smaller half |
| R2 | Tree layout jumps during rotations feel disorienting | Med×High | Tidy layout minimizes subtree displacement; Motion FLIP glides; Sprint-1 gate includes a recorded preset walkthrough reviewed visually before merge |
| R3 | Bundle creep (`motion` leaking into home chunk) | Med×Med | `next/dynamic` per visualizer + budget diff in every gate; motion imported only under `features/visualizers/` (lint-enforceable import boundary) |
| R4 | Datapath SVG authoring (Sprint 8) balloons | Med×Med | Reuse `coa-datapath` poster geometry as the source drawing; DagRenderer authored-rank (no dagre); spike in Sprint 7 spare capacity |
| R5 | Scope creep: "just add drag/edit/save…" features | High×Med | Doc 01 §13 non-goals; new interaction ideas go to the subject spec as P2 rows, not into sprints |
| R6 | Student devices low-end → jank | Low×Med | Caps on sizes; transform/opacity-only animation; layout memoized per snapshot; 16 ms/step budget measured in Sprint 1 |
| R7 | Research staleness (versions drift before kickoff) | Med×Low | Day-1 re-verification ritual (above); pins recorded in doc 02 |
| R8 | Static-export surprises with `dynamic(ssr:false)` + narration SEO/prerender | Low×Med | Sprint 1 proves prerender of step 0 from default preset; shell server-renders, only stage internals client-side |
| R9 | Running `next build` / `npm run test:e2e` **while `next dev` is live** corrupts the shared `web/.next` cache → devtools `Can't resolve '@/content'` floods + stale-chunk hydration mismatches (observed 2026-12-31) | Med×Med | Never run production build/E2E against a running dev server; stop dev first. Recovery: stop the dev process, delete `web/.next`, run `npm run dev` (predev re-syncs content). Verified clean with a fresh-context route console/overlay audit |

## Definition of done for the *feature* (all waves)

- [ ] Every P0 row in docs 04–06 shipped with golden trace + E2E
- [ ] Gallery groups by subject → chapter (syllabus order)
- [ ] Question fences deep-link ≥1 visualizer per P0 topic
- [ ] `docs/visualizers/subjects/<id>.md` exists for coa + os
      (backfill from docs 04/05 at Sprint 3)
- [ ] Project-local `visualizer-engine` skill authored (Sprint 1–2)
      so future agents build machines to this blueprint by default
