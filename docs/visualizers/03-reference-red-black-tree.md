# 03 · Reference Visualizer — Red-Black Tree

The first visualizer to build (Sprint 1–2, doc 07) and the template
every later visualizer follows. It exercises the whole engine:
TreeRenderer, tidy layout, rotations, recoloring, narration,
pseudocode sync, invariants, presets, URL state. If this one feels
great, the engine is right.

Algorithm source of truth: **CLRS** RB-INSERT / RB-INSERT-FIXUP /
RB-DELETE / RB-DELETE-FIXUP (pseudocode pane shows these listings).
The machine is written from CLRS directly; external repos were used
only as case-checklists (doc 02).

## 1. Visual language

- Each node: circle, key centered. **Red/black is the node's actual
  RB color** (fill rust-red vs navy) — this is data, not highlight.
  Highlight roles (§5 of doc 01) layer on top: active = thick white
  ring + caret, pivot = dashed ring, changed = pulse.
- NIL leaves: small `∅` diamonds at leaves (toggleable "show NILs",
  default ON for teaching, OFF for "exam mode" cleanliness).
- Parent pointers implicit via edges; `p[]` shown as the edge.
  Left/right child edges labeled L/R in small muted type (helps
  narrate "right child" during rotations).
- Black-height badge per subtree appears in the invariant chips,
  not on the canvas (canvas stays clean).
- Rotation animation: nodes glide along layout paths (Motion FLIP);
  a curved arrow arc shows the rotation direction at the pivot
  during the rotate step, then fades.

## 2. Operations & input bar

| Operation | Input | Output |
|-----------|-------|--------|
| `insert(key)` | integer (clamp −999..999; duplicates rejected with narration "42 already exists — RB trees here store distinct keys") | BST-insert as red, then fixup steps |
| `delete(key)` | integer or "click a node" mode (clicking a node selects its key) | CLRS delete + fixup steps; missing key → gentle narration, no steps |
| `search(key)` | integer | descend steps only; hit = moss ✓ ring, miss = ends at NIL with narration |

Extras: **Presets** (curated sequences, §6), **Random** (seeded,
`n` + range controls, seed displayed), **Clear**, speed + scrubber
(engine standard). Node cap 63 (6 levels of tidy layout stay
legible); the input bar says so before students hit it.

## 3. Step taxonomy (kinds the machine emits)

Every step-kind has: narration template (§4), default weight, and
golden-trace expectations. Kinds are the machine's public contract —
tests assert kind sequences, UI (step list titles) reads from the
same table.

### Insert

| Kind | Weight | Narration pattern |
|------|--------|-------------------|
| `insert.start` | 1 | "Insert {k}. First, a plain BST insert — RB rules are fixed afterwards." |
| `insert.descend` (×n) | 0.6 | "Compare {k} with {cur}: {k} is {smaller/greater}, go {left/right}." |
| `insert.attach` | 1.2 | "{k} becomes a red leaf under {parent}. (New nodes start red — a red leaf can't break black-height.)" |
| `insert.fixup-check` | 1 | "Check the new node's parent {p}: it is {black/red}." → if black, final step; if red, continue |
| `fix.case1-uncle-red` | 1.6 | "Case 1 — Uncle {u} is red. Recolor parent & uncle black, grandparent red. The violation moves up to {gp}." |
| `fix.case2-triangle` | 1.6 | "Case 2 — Uncle {u} is black and {x} is the inside grandchild. Rotate {dir} at {p} to turn the triangle into a line." |
| `fix.case3-line` | 1.8 | "Case 3 — Uncle {u} is black, {x} is the outside grandchild. Recolor {p} black, {gp} red, then rotate {dir} at {gp}. Done — no red-red remains." |
| `insert.root-blacken` | 1 | "Force the root black (it may have been recolored red in Case 1)." Emitted whenever root ends red. |

Loop semantics: fixup steps repeat per level climbed; the trace
shows every iteration (that's the learning). Each `fix.*` step's
snapshot is the state *after* that recolor/rotation completes.

### Delete (CLRS transplant + fixup — the hard one, Sprint 2)

| Kind | Weight | Narration pattern |
|------|--------|-------------------|
| `delete.start` | 1 | "Delete {k}. First find it…" (+ descend steps reused) |
| `delete.found` | 1.2 | names the three textbook situations in plain words |
| `delete.transplant` | 1.4 | "Replace {old} with its {child}…" (cases 1/2 of CLRS) |
| `delete.successor-copy` | 1.4 | "…{y} has two children: copy successor {s}'s key into {k}, then physically remove {s}." (key-copy shown as the successor node flying into place before removal) |
| `delete.fixup-check` | 1 | "The node that moved into {pos} is {x}; its sibling {s} is {red/black}." |
| `del-fix.case1-sibling-red` | 1.6 | recolor+rotate at parent → reduces to cases 2–4 |
| `del-fix.case2-sibling-black-both-black` | 1.6 | recolor sibling red, move up |
| `del-fix.case3-sibling-black-near-red` | 1.6 | rotate at sibling → becomes case 4 |
| `del-fix.case4-sibling-black-far-red` | 1.8 | the terminal recolor set + rotate at parent |
| `delete.root-blacken` / `delete.done` | 1 | invariants restored (chips all ✓) |

### Search

`search.descend` per comparison ("{k} < {cur}? go left."), terminal
`search.found` (✓ ring) or `search.miss` ("Reached NIL — {k} is not
in the tree."). Search never mutates; weight 0.7/step so a full
search plays in ~2 s at 1×.

## 4. Narration authoring rules (apply to every visualizer)

1. **Values, not variables:** templates interpolate actual keys,
   directions, colors ("Rotate **right** at **30**"), and switch
   grammar ("is smaller" / "is greater").
2. **One idea per step.** If a step needs "and", it's two steps.
3. **Name the textbook case** the moment it applies (Case 1/2/3,
   CLRS numbering) — students map animation ↔ notes ↔ exam answers.
4. **`why` field** carries the invariant being protected:
   e.g. `fix.case1`: *"Recoloring keeps black-height unchanged while
   pushing the red-red conflict toward the root, where it can be
   absorbed."*
5. Reading level: short sentences, present tense, second person
   sparingly ("your parent"). No step title longer than ~60 chars
   (step list must scan).

Worked example — full narration trace for `insert(30)` into
`10B{5B, 20B}`, then `insert(15)`, `insert(35)`… (the canonical
"Case 2 → Case 3" demo in §6) is written out in the Sprint-1 ticket;
the templates above are normative for it.

## 5. Pseudocode pane

Two listings (CLRS RB-INSERT-FIXUP, RB-DELETE-FIXUP), stored as
annotated line arrays in `rb-pseudocode.ts`:
`{ lines: string[], }` with stable line ids. Each step's
`codeLines` references **line-range ids**, e.g. descend steps light
"while x ≠ NIL …" block; Case-1 steps light the recolor block;
rotations light the `LEFT-ROTATE` call line. Line ids are part of
the golden-trace contract (renumbering pseudocode = test update,
deliberate).

## 6. Presets (op sequences that teach each case)

| Preset | Ops | What the student sees |
|--------|-----|------------------------|
| "Hello, tree" | insert 20,10,30 | attach + root blacken; calm baseline |
| "Case 1 climb" | insert 10,20,30,40,50,60,70 (sorted) | repeated Case-1 recolors + rotations climbing to root |
| "Triangle → line" | insert 30,10,20 | the textbook Case 2→3 in three inserts |
| "Delete the root" | build a 15-node tree, delete root | successor copy + a fixup cascade |
| "Random 15" | seeded random inserts | free exploration |

Presets are data (`rb-presets.ts`: `{ id, title, ops[], blurb }`),
not code paths — the gallery shows them as starter chips.

## 7. Invariants panel (live, from snapshot)

- `✓ BST order` / `✗ BST order` (never ✗ outside a mid-step snapshot —
  assert in fuzz)
- `✓ No red-red edge` — during fixup traces this legitimately shows
  ⚠ *between* steps; chips compute from snapshot so the conflict
  appears and clears on screen — excellent teaching.
- `✓ Equal black-height everywhere (bh = {n})`
- `✓ Root is black` (transient ⚠ during fixup, by design)
- Node count + `height ≤ 2·log₂(n+1)` bound readout

`rb-invariants.ts` exports `checkInvariants(state): Chip[]` — same
function feeds fuzz tests and the UI chips, so the studio never
shows green while the oracle disagrees.

## 8. Golden traces & fuzz (acceptance for Sprint 1–2)

**Golden** (assert kind sequence + highlights + final shape):
1. `insert 20` (empty tree) → root blacken.
2. Triangle preset → kinds contain `fix.case2-triangle` then
   `fix.case3-line`; final tree shape pinned.
3. Sorted 1..31 then seeded-random 200 inserts/deletes/searches —
   every prefix of every trace passes `checkInvariants` model-vs-
   snapshot parity: inorder sequence == sorted reference set;
   no red-red in any *final* snapshot; black-height uniform in
   every final snapshot.
4. Delete: all three CLRS cases exercised (case templates chosen
   so successor-copy and each fixup case fire at least once across
   the corpus); deleting absent key emits zero mutation steps.
5. Search hit/miss on the golden tree.

**Fuzz**: 5 seeds × 500 random ops; after each op: invariants +
model parity + trace monotonicity (step indexes contiguous, first
snapshot == prior endState). Failures print the op history for
one-command repro.

## 9. Edge cases the UI must handle gracefully

- Empty tree + search/delete → narration-only step, no crash.
- Duplicate insert → rejected pre-machine with its own narration step.
- Single-node delete, root-only tree → tree empties; stage shows
  "empty tree" placeholder (∅), player still steps.
- Cap reached (63) → input bar message; Random respects cap.
- Deep fixup climbs (sorted inserts) — weight compression keeps
  total playback ≤ ~25 s at 1× for presets.

## 10. Future tree-family reuse

AVL adds balance-factor steps on the same skeleton (kinds
`avl.rotate-*` reuse rotation animation); BST is the machine minus
fixup; heap swaps renderer to array+tree dual view. The TreeRenderer
and tidy-layout adapter are built to this spec once (doc 01 §9) —
RB is their reference consumer, not their owner.
