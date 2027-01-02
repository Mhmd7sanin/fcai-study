#import "../lib/os.typ": *

#show: os-guide-doc.with(
  chapter-label: "Chapter 9",
  title: "Virtual Memory",
  range: "Sections 9.1–9.6",
  description: "How a process runs while only part of it is in memory: demand paging and the page-fault path, effective access time, copy-on-write, FIFO / OPT / LRU and clock replacement traced frame by frame, frame allocation, and the working-set and page-fault-frequency defences against thrashing — with original diagrams, worked numbers and the exam trace recipe.",
  lectures: "Lecture 07",
  exam-matters: "Final 2023 Q3(68)–(70) asks for LRU faults (12), FIFO replacements (12 evictions) and OPT faults (9) on a 22-reference string. Final 2024 Q2(3)(b) asks for all three fault counts on that same string: LRU 12, FIFO 15, OPT 9. Final 2025's second printed Q3 uses 20 references: LRU 12, FIFO 15 faults. Concept questions cover partial residency, demand paging, copy-on-write, Belady's anomaly, clock replacement, frame allocation, working sets and thrashing. See Exam focus for the exact items and the frame-table method.",
)

// ---- local helpers ----------------------------------------------------------
// Captioned table with an optional label for in-text references.
#let dtable(caption: none, columns: auto, header: (), rows: (), lbl: none) = {
  let f = figure(
    kind: "table",
    supplement: [Table],
    caption: caption,
    data-table(columns: columns, header: header, rows: rows),
  )
  if lbl != none { [#f #label(lbl)] } else { f }
}

// Captioned table whose body is a custom visual (trace panels, stacked grids).
#let tfig(caption: none, lbl: none, body) = {
  let f = figure(kind: "table", supplement: [Table], caption: caption, body)
  if lbl != none { [#f #label(lbl)] } else { f }
}

// Captioned diagram with an optional label for in-text references.
#let fig(caption: none, lbl: none, body) = {
  let f = diagram(
    {
      set par(justify: false)
      body
    },
    caption: caption,
  )
  if lbl != none { [#f #label(lbl)] } else { f }
}

// Palette reused across memory diagrams.
#let c-os = rgb("#e7e3da")
#let c-data = rgb("#efeaf7")
#let c-tab = rgb("#f3efe0")
#let c-soft = rgb("#f7f5f0")
#let c-teal = rgb("#2f6b63")
#let c-teal-soft = rgb("#e7f2ef")

// Match diagram labels across the chapter.
#let dtxt(body, size: 8.3pt, fill: o-ink) = text(
  font: "DejaVu Sans",
  size: size,
  fill: fill,
  body,
)
#let dtitle(body, size: 7.9pt, fill: o-blue) = text(
  font: "DejaVu Sans",
  size: size,
  weight: "bold",
  fill: fill,
  body,
)

// Diagram cell with dashed/solid border and readable centered text.
#let cellblk(
  txt,
  fill: white,
  sc: o-muted,
  tc: o-ink,
  dashed: false,
  size: 8.2pt,
  weight: "regular",
  h: none,
  w: 100%,
  inset: (x: 4pt, y: 4pt),
  radius: 2pt,
) = block(
  width: w,
  height: if h == none { auto } else { h },
  inset: inset,
  radius: radius,
  fill: fill,
  stroke: if dashed {
    (paint: sc, thickness: 0.65pt, dash: "dashed")
  } else {
    0.65pt + sc
  },
)[#align(center + horizon)[#text(
  font: "DejaVu Sans",
  size: size,
  fill: tc,
  weight: weight,
)[#txt]]]

// Boxed flow node with an optional small bold title.
#let node(
  title,
  body,
  fill: o-blue-soft,
  sc: o-blue,
  pad: 4.5pt,
  size: 8.2pt,
) = block(
  width: 100%,
  fill: fill,
  stroke: 0.75pt + sc,
  radius: 2.5pt,
  inset: (x: 5pt, y: pad),
)[
  #align(center + horizon)[
    #if title != none [
      #text(
        font: "DejaVu Sans",
        size: 7.8pt,
        weight: "bold",
        fill: sc,
      )[#title] \
      #v(1.5pt)
    ]
    #text(font: "DejaVu Sans", size: size)[#body]
  ]
]

// Rounded panel used to group sub-parts of a figure.
#let panel(
  title: none,
  fill: white,
  sc: o-rule,
  title-sc: o-blue,
  pad: 6pt,
  size: 8.3pt,
  body,
) = block(
  width: 100%,
  fill: fill,
  stroke: 0.7pt + sc,
  radius: 3pt,
  inset: pad,
)[
  #if title != none [
    #text(
      font: "DejaVu Sans",
      size: 7.9pt,
      weight: "bold",
      fill: title-sc,
    )[#title] \
    #v(2pt)
  ]
  #text(font: "DejaVu Sans", size: size)[#body]
]

// Verify-your-numbers data, computed by a Python simulation of each algorithm.
// Final 2023 and Final 2024 use 22 references; the textbook uses 20.
#let exam-ref = (
  7,
  0,
  1,
  2,
  0,
  3,
  0,
  4,
  2,
  3,
  0,
  3,
  0,
  3,
  2,
  1,
  2,
  0,
  1,
  7,
  0,
  1,
)
#let exam-fifo-frames = (
  (7, 7, 7, 2, 2, 2, 2, 4, 4, 4, 0, 0, 0, 0, 0, 0, 0, 0, 0, 7, 7, 7),
  (none, 0, 0, 0, 0, 3, 3, 3, 2, 2, 2, 2, 2, 2, 2, 1, 1, 1, 1, 1, 0, 0),
  (none, none, 1, 1, 1, 1, 0, 0, 0, 3, 3, 3, 3, 3, 3, 3, 2, 2, 2, 2, 2, 1),
)
#let exam-fifo-faults = (
  true,
  true,
  true,
  true,
  false,
  true,
  true,
  true,
  true,
  true,
  true,
  false,
  false,
  false,
  false,
  true,
  true,
  false,
  false,
  true,
  true,
  true,
) // 15 faults, 12 replacements
#let exam-fifo-victims = (
  "",
  "",
  "",
  "7",
  "",
  "0",
  "1",
  "2",
  "3",
  "0",
  "4",
  "",
  "",
  "",
  "",
  "2",
  "3",
  "",
  "",
  "0",
  "1",
  "2",
)
#let exam-opt-frames = (
  (7, 7, 7, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 7, 7, 7),
  (none, 0, 0, 0, 0, 0, 0, 4, 4, 4, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0),
  (none, none, 1, 1, 1, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 1, 1, 1, 1, 1, 1, 1),
)
#let exam-opt-faults = (
  true,
  true,
  true,
  true,
  false,
  true,
  false,
  true,
  false,
  false,
  true,
  false,
  false,
  false,
  false,
  true,
  false,
  false,
  false,
  true,
  false,
  false,
) // 9 faults, 6 replacements
#let exam-opt-victims = (
  "",
  "",
  "",
  "7",
  "",
  "1",
  "",
  "0",
  "",
  "",
  "4",
  "",
  "",
  "",
  "",
  "3",
  "",
  "",
  "",
  "2",
  "",
  "",
)
#let exam-lru-frames = (
  (7, 7, 7, 2, 2, 2, 2, 4, 4, 4, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 1),
  (none, 0, 0, 0, 0, 0, 0, 0, 0, 3, 3, 3, 3, 3, 3, 3, 3, 0, 0, 0, 0, 0),
  (none, none, 1, 1, 1, 3, 3, 3, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 7, 7, 7),
)
#let exam-lru-faults = (
  true,
  true,
  true,
  true,
  false,
  true,
  false,
  true,
  true,
  true,
  true,
  false,
  false,
  false,
  false,
  true,
  false,
  true,
  false,
  true,
  false,
  false,
) // 12 faults, 9 replacements
#let exam-lru-victims = (
  "",
  "",
  "",
  "7",
  "",
  "1",
  "",
  "2",
  "3",
  "0",
  "4",
  "",
  "",
  "",
  "",
  "0",
  "",
  "3",
  "",
  "2",
  "",
  "",
)
// Belady string: 1,2,3,4,1,2,5,1,2,3,4,5 — FIFO gives 9 faults with 3 frames, 10 with 4 frames.
#let bel-ref = (1, 2, 3, 4, 1, 2, 5, 1, 2, 3, 4, 5)
#let bel3-frames = (
  (1, 1, 1, 4, 4, 4, 5, 5, 5, 5, 5, 5),
  (none, 2, 2, 2, 1, 1, 1, 1, 1, 3, 3, 3),
  (none, none, 3, 3, 3, 2, 2, 2, 2, 2, 4, 4),
)
#let bel3-faults = (
  true,
  true,
  true,
  true,
  true,
  true,
  true,
  false,
  false,
  true,
  true,
  false,
) // 9 faults
#let bel3-victims = ("", "", "", "1", "2", "3", "4", "", "", "1", "2", "")
#let bel4-frames = (
  (1, 1, 1, 1, 1, 1, 5, 5, 5, 5, 4, 4),
  (none, 2, 2, 2, 2, 2, 2, 1, 1, 1, 1, 5),
  (none, none, 3, 3, 3, 3, 3, 3, 2, 2, 2, 2),
  (none, none, none, 4, 4, 4, 4, 4, 4, 3, 3, 3),
)
#let bel4-faults = (
  true,
  true,
  true,
  true,
  false,
  false,
  true,
  true,
  true,
  true,
  true,
  true,
) // 10 faults
#let bel4-victims = ("", "", "", "", "", "", "1", "2", "3", "4", "5", "1")

// Wide, legible frame-trace panel. One column per reference, one row per frame.
// Fills are keyed to fault/hit and newly-loaded pages; the victim row shows evictions.
#let trace-panel(seq, frames, faults, victims, start, n, tag) = {
  let nf = frames.len()
  let cell(txt, fill: white, tc: o-ink, bold: false, sz: 8.0pt) = block(
    width: 100%,
    height: 16.5pt,
    inset: 0pt,
    radius: 1.2pt,
    fill: fill,
    stroke: 0.4pt + o-rule,
  )[#align(center + horizon)[#text(
    font: "DejaVu Sans",
    size: sz,
    fill: tc,
    weight: if bold { "bold" } else { "regular" },
  )[#txt]]]
  let lab(txt, fill: white, tc: o-blue, sz: 7.0pt) = block(
    width: 100%,
    height: 16.5pt,
    inset: 0pt,
    radius: 1.2pt,
    fill: fill,
    stroke: 0.4pt + o-rule,
  )[#align(center + horizon)[#text(
    font: "DejaVu Sans",
    size: sz,
    weight: "bold",
    fill: tc,
  )[#txt]]]
  let cells = ()
  cells.push(lab("#", fill: o-blue-soft, tc: o-muted))
  for j in range(n) {
    let i = start + j
    cells.push(cell(str(i + 1), fill: o-blue-soft, tc: o-muted, sz: 7.2pt))
  }
  cells.push(lab("page", fill: o-blue-soft))
  for j in range(n) {
    let i = start + j
    cells.push(cell(
      str(seq.at(i)),
      fill: o-blue-soft,
      tc: o-blue,
      bold: true,
      sz: 8.3pt,
    ))
  }
  for f in range(nf) {
    cells.push(lab("F" + str(f + 1)))
    for j in range(n) {
      let i = start + j
      let v = frames.at(f).at(i)
      let isnew = faults.at(i) and v != none and v == seq.at(i)
      let carried = j == 0 and start > 0 and v != none
      cells.push(cell(
        if v == none { "·" } else { str(v) },
        fill: if isnew { o-warm } else { white },
        tc: if isnew { o-rust } else { o-ink },
        bold: isnew or carried,
        sz: 8.0pt,
      ))
    }
  }
  cells.push(lab("F/H", fill: o-blue-soft, tc: o-blue))
  for j in range(n) {
    let i = start + j
    let fl = faults.at(i)
    cells.push(cell(
      if fl { "F" } else { "H" },
      fill: if fl { o-warm } else { o-green-soft },
      tc: if fl { o-rust } else { o-green },
      bold: true,
      sz: 7.8pt,
    ))
  }
  if victims.len() > 0 {
    cells.push(lab("evict", tc: o-muted, sz: 6.7pt))
    for j in range(n) {
      let i = start + j
      let v = victims.at(i)
      cells.push(cell(
        if v == "" { "" } else { "×" + v },
        tc: o-rust,
        sz: 7.3pt,
      ))
    }
  }
  let carry = if start > 0 {
    let parts = ()
    for f in range(nf) {
      let v = frames.at(f).at(start - 1)
      parts.push(
        "F" + str(f + 1) + "=" + (if v == none { "·" } else { str(v) }),
      )
    }
    [ · carry-in: #parts.join(", ")]
  } else {
    [ · frames initially empty]
  }
  block(width: 100%, breakable: false)[
    #text(
      font: "DejaVu Sans",
      size: 7.7pt,
      weight: "bold",
      fill: o-blue,
    )[#tag#carry] \
    #v(2pt)
    #grid(columns: (24pt,) + (1fr,) * n, gutter: 1.1pt, ..cells)
  ]
}

// =============================================================================
== 9.1 Background

Chapter 8 assumed that the instructions a process executes must be in physical memory. The simplest way to satisfy that rule is to load the *entire* program: every instruction, every array, every error handler. The rule works, but it imposes a hard ceiling — a process can never be larger than physical memory — and it wastes frames on code and data that may never be touched.

Real programs are unevenly used. Error-handling routines rarely run, large tables are often allocated far bigger than they are filled (the book's assembler reserves 3,000 symbol-table entries for a program that averages fewer than 200), optional features may never execute, and even necessary code is needed in *phases* rather than all at once. *Dynamic loading* addresses this a little, but it requires the programmer to manage the loading. We want the operating system and hardware to do it automatically.

#definition(title: "Virtual memory")[
  *Virtual memory* separates the *logical memory* a process sees from *physical memory*. Only the part of a program currently needed has to be resident, so the logical address space can be far larger than physical memory. Virtual memory also lets address spaces share pages and makes process creation efficient. It is implemented by *demand paging* (the main route in this chapter) or by *demand segmentation*.
]

Three practical gains follow from partial residency: a program is no longer limited by the size of RAM; *more processes fit at once*, which raises CPU utilization and throughput; and less I/O is spent loading or swapping whole programs. The logical view is called the process's *virtual address space*: addresses run from `0` to some `Max`, yet the physical frames behind those pages may be scattered anywhere. The heap grows upward, the stack grows downward, and the large gap between them is a *sparse hole* that occupies virtual addresses but no physical frames until it is touched. Read-only code and shared libraries can be mapped into many address spaces at once, with one physical copy behind them.

@fig-roadmap shows the arc of the chapter. Each section removes one obstacle: first *speed and space* (demand paging), then *fast process creation* (copy-on-write), then *what to do when frames run out* (page replacement), then *how many frames each process gets* (allocation), and finally *what happens when the allocation still cannot hold a process's active pages* (thrashing and the working-set model).

#fig(
  caption: [The chapter in one map. The old rule "the whole program must be resident" is relaxed one step at a time. Every later section depends on the vocabulary introduced in §9.2 or §9.4.],
  lbl: "fig-roadmap",
)[
  #let step(title, sub, fill: o-blue-soft, sc: o-blue) = block(
    width: 100%,
    inset: (x: 5pt, y: 6pt),
    radius: 3pt,
    fill: fill,
    stroke: 0.8pt + sc,
  )[
    #align(center)[
      #text(
        font: "DejaVu Sans",
        size: 8.0pt,
        weight: "bold",
        fill: sc,
      )[#title] \
      #v(2pt)
      #text(font: "DejaVu Sans", size: 7.6pt)[#sub]
    ]
  ]
  #grid(
    columns: (1fr, 16pt, 1fr, 16pt, 1fr),
    row-gutter: 9pt,
    column-gutter: 2pt,
    step(
      "§9.1 · Background",
      [process larger than RAM; only part of it is needed],
      fill: c-soft,
      sc: o-muted,
    ),
    align(center + horizon)[#text(size: 12pt, fill: o-muted)[→]],
    step(
      "§9.2 · Demand Paging",
      [load a page on first touch; fault → load → restart],
      fill: o-blue-soft,
      sc: o-blue,
    ),
    align(center + horizon)[#text(size: 12pt, fill: o-muted)[→]],
    step(
      "§9.3 · Copy-on-Write",
      [share pages after `fork()`; copy only on a write],
      fill: c-teal-soft,
      sc: c-teal,
    ),

    step(
      "§9.6 · Thrashing",
      [too few frames → fault storm → CPU starves; fix with working set / PFF],
      fill: o-warm,
      sc: o-rust,
    ),
    align(center + horizon)[#text(size: 12pt, fill: o-muted)[←]],
    step(
      "§9.5 · Allocation",
      [how many frames does each process get? equal vs proportional; local vs global],
      fill: c-data,
      sc: rgb("#5b4780"),
    ),
    align(center + horizon)[#text(size: 12pt, fill: o-muted)[←]],
    step(
      "§9.4 · Page Replacement",
      [no free frame? choose a victim; FIFO / OPT / LRU / clock],
      fill: o-warm,
      sc: o-rust,
    ),
  )
]

#pagebreak()
=== Read a virtual address space

@fig-address-space shows three views of the same process. On the left, stack and heap occupy regions of the virtual address space. In the middle, the page table records where the resident pages are. On the right, the frames holding A's pages sit alongside frames for the OS, process B and the shared library. Unmapped addresses in the gap occupy address space without using any physical frames.

#fig(
  caption: [One process's virtual address space, its page table, and physical memory. Virtual pages are contiguous; frames are not. The shared library appears once in physical memory but is mapped into more than one address space; the hole between stack and heap has no mapping at all.],
  lbl: "fig-address-space",
)[
  #let seg(name, note, fill, sc, ht: 22pt, dashed: false) = block(
    width: 100%,
    height: ht,
    inset: (x: 5pt, y: 2pt),
    radius: 2pt,
    fill: fill,
    stroke: if dashed {
      (paint: sc, thickness: 0.7pt, dash: "dashed")
    } else {
      0.75pt + sc
    },
  )[
    #align(left + horizon)[
      #text(font: "DejaVu Sans", size: 7.7pt, weight: "bold", fill: sc)[#name]
      #h(3pt)#text(font: "DejaVu Sans", size: 7.1pt, fill: o-muted)[#note]
    ]
  ]
  #let frm(
    name,
    fill: white,
    sc: o-muted,
    tc: o-ink,
    ht: 25pt,
    dashed: false,
  ) = block(
    width: 100%,
    height: ht,
    inset: (x: 2pt, y: 2pt),
    radius: 2pt,
    fill: fill,
    stroke: if dashed {
      (paint: sc, thickness: 0.65pt, dash: "dashed")
    } else {
      0.65pt + sc
    },
  )[#align(center + horizon)[#text(
    font: "DejaVu Sans",
    size: 7.4pt,
    fill: tc,
  )[#name]]]
  #grid(
    columns: (1fr, 0.9fr, 1fr),
    column-gutter: 10pt,
    [
      #text(
        font: "DejaVu Sans",
        size: 7.8pt,
        weight: "bold",
        fill: o-blue,
      )[VIRTUAL SPACE · process A] \
      #v(3pt)
      #grid(
        columns: (13pt, 1fr),
        column-gutter: 2pt,
        row-gutter: 1.5pt,
        [#align(right + horizon)[#dtxt(size: 7.4pt, fill: o-muted)[Max]]],
        seg("stack", "grows down ↓", o-blue-soft, o-blue, ht: 25pt),

        [],
        seg(
          "unmapped gap",
          "no frames",
          white,
          o-muted,
          ht: 25pt,
          dashed: true,
        ),

        [], seg("shared library", "also in B", c-teal-soft, c-teal, ht: 23pt),
        [], seg("heap", "grows up · malloc / new", o-warm, o-rust, ht: 24pt),
        [], seg("data", "globals, statics", o-blue-soft, o-blue, ht: 20pt),
        [#align(right + horizon)[#dtxt(size: 7.4pt, fill: o-muted)[0]]],
        seg("code", "instructions", o-blue-soft, o-blue, ht: 22pt),
      )
    ],
    [
      #text(
        font: "DejaVu Sans",
        size: 7.8pt,
        weight: "bold",
        fill: o-blue,
      )[PAGE TABLE] \
      #v(3pt)
      #grid(
        columns: (1fr, 18pt, 1fr),
        column-gutter: 2pt,
        row-gutter: 3.5pt,
        text(font: "DejaVu Sans", size: 7.0pt, fill: o-muted)[virtual page],
        [],
        text(font: "DejaVu Sans", size: 7.0pt, fill: o-muted)[frame],

        cellblk("P0 code", fill: o-blue-soft, sc: o-blue, size: 7.4pt),
        align(center)[#text(size: 8pt)[→]],
        cellblk("F1", fill: white, sc: o-blue, size: 7.8pt, weight: "bold"),

        cellblk("P1 data", fill: o-blue-soft, sc: o-blue, size: 7.4pt),
        align(center)[#text(size: 8pt)[→]],
        cellblk("F6", fill: white, sc: o-blue, size: 7.8pt, weight: "bold"),

        cellblk("P2 heap", fill: o-warm, sc: o-rust, size: 7.4pt),
        align(center)[#text(size: 8pt)[→]],
        cellblk("F4", fill: white, sc: o-rust, size: 7.8pt, weight: "bold"),

        cellblk("P3 library", fill: c-teal-soft, sc: c-teal, size: 7.4pt),
        align(center)[#text(size: 8pt)[→]],
        cellblk(
          "F3",
          fill: c-teal-soft,
          sc: c-teal,
          size: 7.8pt,
          weight: "bold",
        ),

        cellblk("P4 stack", fill: o-blue-soft, sc: o-blue, size: 7.4pt),
        align(center)[#text(size: 8pt)[→]],
        cellblk("F7", fill: white, sc: o-blue, size: 7.8pt, weight: "bold"),

        cellblk(
          "gap · not mapped",
          fill: white,
          sc: o-muted,
          size: 7.1pt,
          dashed: true,
        ),
        [],
        cellblk("—", fill: white, sc: o-muted, size: 7.4pt),
      )
      #v(4pt)
      #block(
        width: 100%,
        fill: c-soft,
        stroke: 0.5pt + o-rule,
        radius: 2pt,
        inset: (x: 5pt, y: 4pt),
      )[
        #dtxt(
          size: 7.8pt,
        )[The *MMU* translates using the mapping. A TLB can cache it. A missing mapping requires OS handling (§9.2).]
      ]
    ],
    [
      #text(
        font: "DejaVu Sans",
        size: 7.8pt,
        weight: "bold",
        fill: o-blue,
      )[PHYSICAL FRAMES] \
      #v(3pt)
      #grid(
        columns: (1fr, 1fr, 1fr),
        column-gutter: 2.5pt,
        row-gutter: 2.5pt,
        frm("F0 OS kernel", fill: c-os, sc: o-muted),
        frm("F1 A.code", fill: o-blue-soft, sc: o-blue),
        frm("F2 free", fill: white, sc: o-muted, dashed: true, tc: o-muted),

        frm("F3 library", fill: c-teal-soft, sc: c-teal),
        frm("F4 A.heap", fill: o-warm, sc: o-rust),
        frm("F5 B.heap", fill: c-data, sc: rgb("#5b4780")),

        frm("F6 A.data", fill: o-blue-soft, sc: o-blue),
        frm("F7 A.stack", fill: o-blue-soft, sc: o-blue),
        frm("F8 free", fill: white, sc: o-muted, dashed: true, tc: o-muted),
      )
      #v(4pt)
      #grid(
        columns: (1fr,),
        [
          #block(
            width: 100%,
            fill: c-tab,
            stroke: 0.5pt + o-rule,
            radius: 2pt,
            inset: (x: 5pt, y: 4pt),
          )[
            #dtxt(
              size: 7.4pt,
            )[*Other address space (B)* maps the same library frame F3 at its own virtual page, and owns F5.]
          ]
        ],
      )
      #v(3pt)
      #dtxt(
        size: 7.2pt,
        fill: o-muted,
      )[Physical memory is a pool of page frames; it holds OS code, resident pages of every process, and shared pages at once.]
    ],
  )
]

#example(title: "Translate one address without moving any pages")[
  Suppose the illustrated pages and frames are each 1,024 bytes. A reads virtual byte 2,088: divide by 1,024 to get page 2 with remainder 40. A's table maps P2 to F4, so the physical address is $4 times 1,024 + 40 = 4,136$. The frame number changed; the offset stayed 40. A different process can translate the same virtual address through a different table and reach a different frame.
]

#keypoint[
  Virtual memory separates naming from residency. A virtual page can be resident, recoverable from a file or swap, or created on first use. An unmapped address is different: a process must obtain a legal mapping before it can use it.
]

#source-note[Sources: Silberschatz 9e §9.1 pp. 397–400 (Figures 9.1–9.3) · Lecture 07 slides 4–7 · Lab 6 slides 35–36.]

#pagebreak()
== 9.2 Demand Paging

#definition(title: "Demand paging")[
  Bring a page into physical memory when it is first needed. A *pager* moves individual pages; a traditional *swapper* moves whole processes. The lecture's *lazy swapper* is a pager that waits until a page is needed.
]

In *pure* demand paging, no pages start resident. Even fetching the first instruction can fault; fetching its operands can fault again. Fortunately, programs tend to reuse recently touched pages. Once that group is resident, many accesses can go by without another fault. Pages that are never touched need never be loaded.

=== Read the page table first

In the course's valid–invalid notation, `v` means the mapping is resident and has a frame number. `i` tells the MMU it cannot finish the translation. It does not say why: the address may be legal but nonresident, or there may be no legal mapping. The OS checks the process's address-space and backing information to tell the cases apart. Follow three addresses starting at the left of @fig-demand-table.

#fig(
  caption: [Same hardware result for B and C; different outcomes after the OS checks the address. A legal anonymous page may be supplied as zeros rather than read from disk.],
  lbl: "fig-demand-table",
)[
  #grid(
    columns: (0.7fr, 16pt, 1.1fr, 16pt, 2fr),
    align: horizon,
    row-gutter: 7pt,
    dtitle[Reference], [], dtitle[Page-table entry], [], dtitle[What happens],
    cellblk([Page A]),
    harr(),
    cellblk([`v` · frame 4], fill: o-green-soft, sc: o-green),
    harr(),
    cellblk(
      [Access frame 4 at the original offset],
      fill: o-green-soft,
      sc: o-green,
    ),

    cellblk([Page B]),
    harr(),
    cellblk([`i` · no frame], fill: o-warm, sc: o-rust),
    harr(),
    cellblk([Trap → legal mapping → fetch B], fill: o-warm, sc: o-rust),

    cellblk([Page C]),
    harr(),
    cellblk([`i` · no frame], fill: c-soft),
    harr(),
    cellblk([Trap → illegal address → reject access], fill: c-soft),
  )
]

=== Four fields, four different questions

@fig-pte is a schematic, independent of any particular architecture. The reference bit will guide clock in §9.4; the dirty bit will help decide whether eviction needs a write.

#fig(
  caption: [Conceptual page-table entry. Field widths and bit positions are unspecified.],
  lbl: "fig-pte",
)[
  #field-row((
    ("Resident?", "V", 1),
    ("Modified?", "D", 1),
    ("Accessed?", "R", 1),
    ("Access allowed?", "Permissions", 2),
    ("Where in RAM?", "Frame number", 2),
  ))
  #v(7pt)
  #dtxt[An access can set *R* (including a read); a write can set *D*. Permission bits can forbid a write even when the page is resident. The frame field is usable only with a resident mapping.]
]

#pitfall[A TLB miss only means a cached translation is absent; a page-table lookup may still find a resident page. A protection exception on a resident page is different from a demand page-in (see COW).]

#pagebreak()
=== From trap to retry

The fault happens in the middle of a memory access. The kernel has to preserve enough state to make the access succeed later as if the needed page had been resident all along. @fig-fault walks the `i` path from @fig-demand-table.

#fig(
  caption: [Page-fault decision path. Both legal branches converge on supplying the page; an illegal access never reaches that step.],
  lbl: "fig-fault",
)[
  #node(
    [1 · Trap],
    [Save the process state; identify the faulting address and access.],
  )
  #varr()
  #node(
    [2 · Is the access legal?],
    [Check the process's mappings and permissions.],
  )
  #grid(
    columns: (1fr, 2fr),
    column-gutter: 9pt,
    [#varr(label: [No]) #node(
        [Reject access],
        [Typically terminate the process.],
        fill: o-warm,
        sc: o-rust,
      )],
    [
      #varr(label: [Yes · page absent])
      #node(
        [3 · Obtain a frame],
        [Use a free frame; if none is available, free an eligible frame (§9.4).],
      )
      #varr()
      #node(
        [4 · Supply the page],
        [Read it from backing storage or initialize it as needed. The process may block during I/O.],
      )
      #varr()
      #node(
        [5 · Install mapping],
        [Record the frame, mark the page resident and keep cached translations consistent.],
      )
      #varr()
      #node(
        [6 · Restart],
        [Restore execution state and retry the faulting instruction.],
        fill: o-green-soft,
        sc: o-green,
      )
    ],
  )
]

If the page read blocks the process, a ready process can use the CPU. The trap itself is a transition into kernel mode; a context switch only occurs if the CPU switches processes. Later, when the faulting process is scheduled again, it retries the instruction.

=== Why the restart must be precise

Suppose `ADD [A], [B] → [C]` fetches its instruction and A successfully, then faults on B. After B arrives, fetch the instruction and operands again and complete the store. A more difficult instruction, such as an overlapping block move, may already have overwritten bytes it still needs to read. The two textbook solutions in @fig-retry ensure the retry starts from usable data.

#fig(
  caption: [Two ways to make a multi-location instruction restartable (textbook §9.2.1).],
  lbl: "fig-retry",
)[
  #grid(
    columns: (1fr, 1fr),
    gutter: 8pt,
    panel(
      title: [Check first],
      fill: o-blue-soft,
    )[Probe required pages before the first write. If a probe faults, memory has not changed.],
    panel(
      title: [Undo first],
      fill: o-green-soft,
    )[Save the original values of overwritten locations. On fault, restore them before handing control to the OS.],
  )
]

#pagebreak()
=== Effective access time: when rare faults matter

#definition(title: "Effective access time (EAT)")[
  The average elapsed time per memory reference across the no-fault and fault paths. Let $p$ be the probability of a fault, $m_a$ the time for a no-fault reference and $T_f$ the average *total* time on the fault path, including the eventual completion of the reference.
]

Each reference takes exactly one of the two paths in @fig-eat. Weight each time by its probability and add. If an exercise gives only *extra* fault overhead $C$ (excluding the completed access), use $T_f = m_a + C$; then $"EAT" = m_a + p C$.

#fig(
  caption: [Deriving EAT from mutually exclusive paths. For a disk-backed fault, waiting for I/O often dominates the fault-side cost.],
  lbl: "fig-eat",
)[
  #grid(
    columns: (1fr, 1fr),
    gutter: 8pt,
    node(
      [No fault · probability 1 − p],
      [Translate and access memory: $m_a$.],
      fill: o-green-soft,
      sc: o-green,
    ),
    node(
      [Fault · probability p],
      [Trap, service the fault, resume and complete: $T_f$.],
      fill: o-warm,
      sc: o-rust,
    ),
  )
  #varr()
  #align(center)[$ "EAT" = (1 - p) m_a + p T_f = m_a + p (T_f - m_a) $]
]

#example(title: "200 ns memory; 8 ms average fault path")[
  + Convert first: $8 "ms" = 8,000,000 "ns"$.
  + Substitute: $"EAT" = 200 + 7,999,800 p$ ns. At one fault in 1,000 references, $p = 0.001$, so EAT is about *8.20 μs*, roughly *41 times* the no-fault access time.
  + To stay within 10% of 200 ns, require $"EAT" <= 220$ ns. This gives $p <= 20 / 7,999,800 approx 2.50006 times 10^(-6)$, about one fault in 400,000 references.
]

@tab-eat shows how quickly the cost rises. The middle column is a probability per reference, not the number of faults per instruction.

#dtable(
  caption: [Sensitivity to fault probability with the same 8 ms fault-path time.],
  lbl: "tab-eat",
  columns: (1.4fr, 1fr, 1fr),
  header: ([Fault pattern], [$p$], [EAT (ns)]),
  rows: (
    ([None], [0], [200.0]),
    ([One in a million], [$10^(-6)$], [208.0]),
    ([One in ten thousand], [$10^(-4)$], [1,000.0]),
    ([One in a thousand], [$10^(-3)$], [8,199.8]),
  ),
)

#keypoint[If a fault evicts a dirty page, its write can add I/O time to $T_f$. Add the write cost stated in the problem. The fault path only roughly doubles if the write and read take similar time and dominate the other costs.]

#source-note[Sources: Silberschatz 9e §9.2 pp. 401–408 · Lecture 07 deck labels 9.10–9.22 · Lab 6 demand-paging material.]

#pagebreak()
== 9.3 Copy-on-Write

When `fork()` creates a child, each process must see its own private data: a child that edits a stack variable cannot change its parent's stack. Copying every private page immediately would achieve that isolation, but it would also copy pages both processes only read. If the child calls `exec()`, it may discard the old address space almost immediately.

#definition(title: "Copy-on-write (COW)")[
  Share the same physical contents while both processes only read. Mark formerly writable private mappings so a write traps. The OS gives the writer a private writable copy when the frame is still shared; the other process keeps the original contents.
]

In @fig-cow, both processes initially see the value 10 on page B. The child stores 99. That write faults on permissions even though B is resident. The kernel recognizes the COW mapping, copies the old page to F7, updates the child's mapping and retries the store. Page A is unaffected throughout.

#fig(
  caption: [Private mappings after fork. The child's write splits one shared frame into two versions of page B. Unchanged page A still has one physical copy.],
  lbl: "fig-cow",
)[
  #grid(
    columns: (1fr, 1fr),
    gutter: 12pt,
    panel(title: [BEFORE · both can read B])[
      #grid(
        columns: (1fr, 1fr),
        gutter: 4pt,
        cellblk([Parent B], fill: o-blue-soft),
        cellblk([Child B], fill: o-blue-soft),

        align(center)[↘], align(center)[↙],
      )
      #cellblk([F4 · B contains 10], fill: o-green-soft, sc: o-green)
      #v(4pt)
      Both B mappings are read-only with COW metadata.
    ],
    panel(title: [AFTER · child has written B])[
      #grid(
        columns: (1fr, 1fr),
        gutter: 4pt,
        cellblk([Parent B], fill: o-blue-soft),
        cellblk([Child B], fill: o-warm),

        varr(), varr(),
        cellblk([F4 · B = 10], fill: o-green-soft, sc: o-green),
        cellblk([F7 · B = 99], fill: o-warm, sc: o-rust),
      )
      #v(4pt)
      The child can now write F7 directly.
    ],
  )
  #v(8pt)
  #align(center)[#opill(
    [Page A: parent and child still map F2],
    fill: o-green-soft,
    sc: o-green,
  )]
]

#example(title: "Count pages copied, not stores")[
  A parent has 200 resident private writable pages. After `fork()`, the child writes to pages 6, 6, 18 and 40 before `exec()`; the parent does not write. Eager copying would copy 200 pages. COW copies *three*: the second write to 6 already hits the child's own writable copy.
]

=== Two related mechanisms

*Zero-fill-on-demand* supplies a fresh zeroed page when an anonymous mapping first needs contents; clearing frames prevents old data from being exposed. In the textbook's *vfork()* model, the parent is suspended while the child temporarily uses the parent's address space, typically to call `exec()` immediately. This is direct sharing rather than COW.

#pitfall[A genuinely read-only page (for example, executable code) can stay shared. A forbidden write to it does not create a writable private copy unless the mapping actually authorizes COW.]

#source-note[Sources: Silberschatz 9e §9.3 pp. 408–409 · Lecture 07 deck labels 9.23–9.25.]

#pagebreak()
== 9.4 Page Replacement

The fault handler needs a frame before it can load the missing page. If the free list is empty, it normally takes a frame back from a resident page. Two questions follow: *can the old contents be recovered later?* and *which page should leave?* The dirty bit helps answer the first; the replacement algorithm answers the second.

#definition(title: "Page replacement")[
  Evict a resident page (the *victim*) to make a frame available. Preserve modified contents as needed, invalidate the victim's mapping and reuse the frame for the requested page.
]

In @fig-replacement a clean page can be discarded because its contents can already be recovered or recreated. A dirty victim usually requires a write to its backing store before the frame can be overwritten. With a disk read for the incoming page, this can mean two transfers instead of one.

#fig(
  caption: [What changes when the page-fault handler cannot find a free frame. The eviction branches rejoin before the incoming page takes ownership.],
  lbl: "fig-replacement",
)[
  #node([A legal page fault needs a frame], [Free frame available?])
  #grid(
    columns: (1fr, 2fr),
    gutter: 8pt,
    [#varr(label: [Yes]) #node(
        [Use it],
        [No victim or write-back.],
        fill: o-green-soft,
        sc: o-green,
      )],
    [
      #varr(label: [No])
      #node(
        [Choose an eligible victim],
        [Does it have unpreserved modifications?],
      )
      #grid(
        columns: (1fr, 1fr),
        gutter: 5pt,
        [#varr(label: [Dirty]) #cellblk(
            [Write back],
            fill: o-warm,
            sc: o-rust,
          )],
        [#varr(label: [Clean]) #cellblk([Discard], fill: c-soft)],
      )
      #varr()
      #cellblk([Remove the old translation and reclaim the frame.])
    ],
  )
  #varr()
  #node(
    [Supply the requested page],
    [Install the new mapping, then restart the instruction.],
    fill: o-green-soft,
    sc: o-green,
  )
]

=== Set up a trace

A *reference string* lists pages in access order. For fixed-size paging, divide each byte address by the page size and take the integer quotient. For example, with 100-byte pages, addresses 103, 119, 410 and 106 map to pages 1, 1, 4 and 1. In an isolated FIFO/LRU/OPT fault-count exercise, you can collapse consecutive references to the same page without changing the number of faults.

#keypoint[
  A *hit* leaves physical frame contents unchanged. A *fault* loads the missing page. A *replacement* is a fault that also evicts a resident page. Load into an empty frame when possible; the first occurrence of each of the first three distinct pages fills one empty frame in a three-frame trace.
]

The next traces use the 22 references printed in Finals 2023 and 2024, with three initially empty frames. Each column shows the contents *after* processing that reference; warm cells mark loads, `F` marks a fault, `H` a hit and `×` marks the victim. A second panel starts from the first panel's final state.

#pagebreak()
=== FIFO: use arrival order

Keep a queue with the oldest load at the front. A hit leaves the queue unchanged. When a fault finds full memory, evict the front and append the new page at the back. Physical frame rows stay in place; keep the queue as separate scratch work.

#example(title: "References 4–7: why a recent hit cannot protect page 0")[
  + Ref. 4 requests 2. The load order is `7, 0, 1`; evict 7 and append 2.
  + Ref. 5 requests 0. It's a hit, so the load order is still `0, 1, 2`.
  + Ref. 6 requests 3. Evict 0, the oldest load, despite its hit one step earlier.
  + Ref. 7 requests 0 again. It is now absent: evict 1 and bring 0 back.
]

Check these four columns in @tab-fifo. At the break after ref. 11, the physical frames are `(0, 2, 3)` but the queue is `2, 3, 0` from oldest to newest. Both are needed if you pick up the trace by hand.

#tfig(
  caption: [FIFO on the 22-reference exam string: 10 + 5 = 15 faults, including 3 empty-frame loads; 12 evictions.],
  lbl: "tab-fifo",
)[
  #trace-panel(
    exam-ref,
    exam-fifo-frames,
    exam-fifo-faults,
    exam-fifo-victims,
    0,
    11,
    [References 1–11],
  )
  #v(8pt)
  #trace-panel(
    exam-ref,
    exam-fifo-frames,
    exam-fifo-faults,
    exam-fifo-victims,
    11,
    11,
    [References 12–22],
  )
]

#exam-note[Final 2023 Q3(69) asks for *replacements*. Count the entries in the eviction row: 12. Final 2024 Q2(3)(b) asks for *faults*: count the `F` entries, including empty-frame loads, to get 15.]

#pagebreak()
=== Belady's anomaly: when more frames cause more faults

We expect extra frames to help. FIFO can break that expectation because extra capacity changes the queue history. A page that is resident in a smaller FIFO allocation is not guaranteed to be resident in a larger one at the same point.

@tab-belady uses one 12-reference string and two independent FIFO runs. Each starts empty. Watch the first seven references: with four frames, 1 and 2 hit at refs. 5 and 6, so their load times stay old. With three frames, those same pages have just been reloaded.

#tfig(
  caption: [Belady's anomaly under FIFO: 9 faults with three frames, 10 with four on exactly the same sequence.],
  lbl: "tab-belady",
)[
  #trace-panel(
    bel-ref,
    bel3-frames,
    bel3-faults,
    bel3-victims,
    0,
    12,
    [Three frames],
  )
  #v(8pt)
  #trace-panel(
    bel-ref,
    bel4-frames,
    bel4-faults,
    bel4-victims,
    0,
    12,
    [Four frames],
  )
]

#example(title: "Compare the resident sets after reference 7")[
  Request 5 evicts 4 in the three-frame run and 1 in the four-frame run. The three-frame set is now {1, 2, 5}; the four-frame set is {2, 3, 4, 5}. Page 1 is only in the smaller set. Consequently ref. 8 hits with three frames and faults with four; that fault also evicts 2, so ref. 9 repeats the pattern.
]

#keypoint[With a *stack algorithm*, the resident set with $n$ frames is contained in the resident set with $n+1$ frames after the same prefix, with consistent tie-breaking. LRU and OPT have this property; extra frames cannot increase their fault counts. FIFO has no such guarantee.]

#pagebreak()
=== OPT: look right for the next use

On a fault with all frames occupied, find the *next* reference to each resident page. Evict the page whose next use is farthest away. A page that never appears again is an ideal victim; if several never appear again, any one can be evicted.

#example(title: "Reference 6: request page 3")[
  Immediately before ref. 6 the residents are 2, 0 and 1. Look only at references *after* ref. 6. Page 0 is next at 7, page 2 at 9 and page 1 at 16. Evict 1 and retain the two pages needed sooner.
]

The same decision rule explains ref. 11 in @tab-opt. The residents are 2, 4 and 3 when page 0 returns. The last 4 was at ref. 8, and 4 never occurs again, so its next-use distance is effectively infinite. The warm 0 in F2 shows where the replacement lands.

#tfig(
  caption: [OPT on the 22-reference exam string: 7 + 2 = 9 faults, of which 6 evict a resident page.],
  lbl: "tab-opt",
)[
  #trace-panel(
    exam-ref,
    exam-opt-frames,
    exam-opt-faults,
    exam-opt-victims,
    0,
    11,
    [References 1–11],
  )
  #v(8pt)
  #trace-panel(
    exam-ref,
    exam-opt-frames,
    exam-opt-faults,
    exam-opt-victims,
    11,
    11,
    [References 12–22],
  )
]

Why farthest next use? If you evict a page needed sooner, you may have to fetch it back before the better victim would be used at all. Exchanging that earlier-needed victim for the later-needed page can defer the first forced reload without increasing the minimum total. OPT uses this rule at each step and gives a lower bound on faults for the same reference string and frame count.

#pitfall[The trace is available in a paper problem. A real OS does not know future references, so OPT is a benchmark.]

#pagebreak()
=== LRU: look left for the last use

On a fault with no free frame, evict the resident page whose *last reference* was longest ago. A hit updates recency, even though nothing changes in the physical frame rows. LRU can exploit locality without knowing the future.

#example(title: "Reference 6 again: same victim as OPT, different evidence")[
  The last references to 2, 0 and 1 were at 4, 5 and 3 respectively. Ref. 3 is oldest, so evict 1. Unlike FIFO, LRU has counted the hit to 0 at ref. 5. Ref. 7 is therefore a hit for LRU and a fault for FIFO.
]

In @tab-lru ref. 8 evicts 2 instead. The last uses are 2 at ref. 4, 3 at ref. 6 and 0 at ref. 7. OPT sees the next 2 at ref. 9 and keeps it; LRU has no way to see that reference.

#tfig(
  caption: [LRU on the 22-reference exam string: 9 + 3 = 12 faults, of which 9 evict a resident page.],
  lbl: "tab-lru",
)[
  #trace-panel(
    exam-ref,
    exam-lru-frames,
    exam-lru-faults,
    exam-lru-victims,
    0,
    11,
    [References 1–11],
  )
  #v(8pt)
  #trace-panel(
    exam-ref,
    exam-lru-frames,
    exam-lru-faults,
    exam-lru-victims,
    11,
    11,
    [References 12–22],
  )
]

Exact LRU can keep a last-use timestamp per page and search for the smallest one on replacement. Or it can maintain an order with most recently used at the top and least recently used at the bottom. In either case every access, including a hit, must update the bookkeeping. That cost motivates approximations such as clock.

#pagebreak()
=== Second chance and the clock hand

Second chance starts with FIFO order and uses a *reference bit* to avoid immediately evicting a page that was recently accessed. Hardware sets the bit on access. The clock implementation keeps frames in a circular order and tests the frame under the hand:

+ If `R = 0`, replace this page and advance the hand.
+ If `R = 1`, clear it, leave the page in place and advance. Repeat the test.

Follow the hand in @fig-clock. A gets one pass of protection; B is the first zero. The faulting access to X sets its reference bit once retried. If every bit starts at 1 and no reference sets any bit during the scan, one revolution clears them and the original candidate is then replaced.

#fig(
  caption: [Clock on a fault for X: start at A, skip A and clear its bit, replace B, and leave the hand at C. D was not inspected.],
  lbl: "fig-clock",
)[
  #let clock-view(top-page, right-page, bottom-page, left-page, hand) = grid(
    columns: (1fr, 1fr, 1fr),
    gutter: 3pt,
    align: center + horizon,
    dtxt[↗], cellblk(top-page, fill: o-blue-soft), dtxt[↘],
    cellblk(left-page, fill: c-soft),
    opill(hand, fill: o-warm, sc: o-rust),
    cellblk(right-page, fill: o-green-soft),

    dtxt[↖], cellblk(bottom-page, fill: o-blue-soft), dtxt[↙],
  )
  #grid(
    columns: (1fr, 1fr),
    gutter: 12pt,
    panel(title: [BEFORE · inspect A first])[
      #clock-view([A · R=1], [B · R=0], [C · R=1], [D · R=0], [Hand: A])
    ],
    panel(title: [AFTER · X has been accessed])[
      #clock-view([A · R=0], [X · R=1], [C · R=1], [D · R=0], [Hand: C])
    ],
  )
]

=== Enhanced second chance

The enhanced policy considers both reference and modify (dirty) bits. Prefer the lowest available class in @tab-enhanced; when several candidates qualify, the circular scan supplies their order. A clean page is cheaper to evict than a dirty page of the same reference class. Finding a victim can require more than one pass.

#dtable(
  caption: [Enhanced second-chance preference, with R first and D second.],
  lbl: "tab-enhanced",
  columns: (1fr, 1.5fr, 2.3fr),
  header: ([Pair (R, D)], [Class], [Reason]),
  rows: (
    ([`(0, 0)`], [Not recently used, clean], [Best candidate: no write-back]),
    ([`(0, 1)`], [Not recently used, dirty], [May need write-back]),
    ([`(1, 0)`], [Recently used, clean], [Prefer to keep a recently used page]),
    ([`(1, 1)`], [Recently used, dirty], [Least attractive to evict]),
  ),
)

#pitfall[Clock approximates LRU. The bit records whether a page has been referenced since it was cleared, not the exact time or the number of references.]

#example(title: "Enhanced clock: why the first zero need not win")[
  Suppose the hand points at A(0, 1), followed by B(1, 0) and C(0, 0). Basic clock stops at A because its reference bit is zero. The enhanced policy prefers C: it was also unreferenced and costs no write-back.
]

#pagebreak()
=== Compare the policies before tracing

The place to look for evidence changes with the algorithm. @tab-policy compares the three full traces; the counts belong to this specific string and frame count. Only OPT is guaranteed to beat or tie each other policy on every fixed string.

#dtable(
  caption: [Same 22 references and three frames; three different victim rules.],
  lbl: "tab-policy",
  columns: (1fr, 2.3fr, 0.8fr, 1fr, 1fr),
  header: (
    [Policy],
    [What to check on a full-frame fault],
    [Faults],
    [Evictions],
    [Belady?],
  ),
  rows: (
    ([FIFO], [Oldest load, ignoring hits], [15], [12], [Possible]),
    ([OPT], [Farthest next reference], [9], [6], [No]),
    ([LRU], [Oldest last reference], [12], [9], [No]),
  ),
)

Use the same skeleton for each trace. Write the result and victim separately so you can answer either type of counting question.

#code-block(
  "for each requested page:\n    if resident: mark H; update policy state if needed\n    otherwise:\n        mark F\n        if a frame is empty: use it\n        else: choose a victim and record the eviction\n        load the requested page into that frame\n        update the policy state\n    record all frame contents",
)

=== Counting policies and page buffering

The textbook also describes policies based on reference counts and mechanisms that move work off the fault's critical path. @tab-other separates what each one tracks or does.

#dtable(
  caption: [Counting policies and buffering in textbook §§9.4.6–9.4.7.],
  lbl: "tab-other",
  columns: (1fr, 2fr, 2fr),
  header: ([Approach], [Rule or mechanism], [Why it matters]),
  rows: (
    (
      [LFU],
      [Evict the page with the smallest reference count.],
      [An old hot page may retain a high count long after its last use. Aging the counts can reduce that effect.],
    ),
    (
      [MFU],
      [Evict the page with the largest reference count.],
      [A low count may mean a page is new and has yet to be used heavily.],
    ),
    (
      [Page buffering],
      [Use a spare frame for the incoming page; return the victim to the pool after any necessary write.],
      [A pool can reduce waiting. With retained page identity, an untouched victim frame can sometimes be reclaimed without a disk read.],
    ),
  ),
)

Page buffering can also clean modified pages during idle I/O time, increasing the chance that a later eviction needs no write. The textbook's application example (§9.4.8) is a database with its own buffer: a second copy in an OS-managed buffer may consume memory without helping the database's own replacement decisions.

#source-note[Sources: Silberschatz 9e §9.4 pp. 409–421 · Lecture 07 deck labels 9.26–9.45 · Lab 6 replacement exercises. The 22-reference traces here use the Final 2023 and Final 2024 strings; the textbook example uses 20 references.]

#pagebreak()
== 9.5 Allocation of Frames

Replacement asks *which* page to evict. Allocation asks *how many* frames each process gets to use. A process needs at least the architecture's minimum so a single instruction can finish. If a load instruction is on page 16, its pointer is on page 0 and the data is on page 23, the simple restart model requires three frames to hold all three pages together. Below the minimum, repeated retries could evict a page the same instruction still needs. The physical budget sets the upper bound.

=== Equal and proportional shares

Let $m$ be the frames available to the processes after any reserved frames are taken out, and $n$ be the number of processes. With *equal allocation*, each receives $floor(m/n)$ frames; any remainder can stay in a free pool. For 93 frames and five processes, that is *18 each, 3 left over*. Equal allocation is easy to compute, but a small process may have fewer virtual pages than the number of frames assigned to it.

*Proportional allocation* starts with the process sizes $s_i$ (in pages) and their total $S = sum_i s_i$. The raw share is $a_i = (s_i / S) times m$. Adjust the shares to integers, respect minimum allocations and check that their sum does not exceed $m$. @fig-shares shows why process size can change the division significantly.

#fig(
  caption: [Same 120 frames; equal shares ignore size, while proportional shares follow virtual sizes of 20, 50 and 130 pages. Each bar represents the entire pool.],
  lbl: "fig-shares",
)[
  #dtitle[Equal · split 120 into three equal shares]
  #v(4pt)
  #membar(
    (
      ("P1 · 40", 40, o-blue-soft),
      ("P2 · 40", 40, o-green-soft),
      ("P3 · 40", 40, c-data),
    ),
    h: 26pt,
  )
  #v(10pt)
  #dtitle[Proportional · 120 × each process's share of 200 pages]
  #v(4pt)
  #membar(
    (
      ("P1 · 12", 12, o-blue-soft),
      ("P2 · 30", 30, o-green-soft),
      ("P3 · 78", 78, c-data),
    ),
    h: 26pt,
  )
]

#example(title: "Final 2024 Q1(37): turn fractional shares into integers")[
  + Total size: $30 + 215 = 245$ pages. Budget: 128 frames.
  + Raw shares: $128 times 30/245 approx 15.67$ and $128 times 215/245 approx 112.33$.
  + Round both down as directed: 15 + 112 = 127. Give the remaining frame to the larger fractional remainder, 0.67. Final split: *16 and 112*.
]

#keypoint[Equal shares measure process count; proportional shares measure process size. Neither directly measures the pages being used right now. The working set in §9.6 addresses that question.]

#pagebreak()
=== Local and global replacement

The allocation policy provides a budget; the replacement scope decides which frames a faulting process may consider. Suppose P1 faults with no free frame. @fig-scope shows how the same occupied frames give two different sets of candidates.

#fig(
  caption: [P1 is the faulting process. Under local replacement its victims must be among its own eligible frames. Global replacement can also select an eligible frame allocated to P2.],
  lbl: "fig-scope",
)[
  #let pool(first, second, third, fourth) = grid(
    columns: (1fr,) * 4, gutter: 4pt,
    ..(
      (first, [F1 · P1]),
      (second, [F2 · P1]),
      (third, [F3 · P2]),
      (fourth, [F4 · P2]),
    ).map(
      ((eligible, frame)) => cellblk(
        frame,
        fill: if eligible { o-green-soft } else { c-soft },
        sc: if eligible { o-green } else { o-muted },
        dashed: not eligible,
      ),
    ),
  )
  #dtitle[Local · P1 may select F1 or F2]
  #v(4pt)
  #pool(true, true, false, false)
  #v(12pt)
  #dtitle[Global · P1 may select any of the four eligible frames]
  #v(4pt)
  #pool(true, true, true, true)
]

#example(title: "Follow ownership after a global eviction")[
  Both processes start with two frames. P1 faults, and the global policy chooses P2's F3. P1 installs its missing page in F3. P1 now has three frames and P2 has one, so P2 may fault on its next access to the displaced page. A local policy would have kept ownership at two frames each by evicting one of P1's pages.
]

@tab-scope summarizes the trade-off. In both cases eligibility still matters: a frame pinned for I/O, for example, is not a candidate until it can be reclaimed safely.

#dtable(
  caption: [Allocation can change under global replacement; local replacement alone preserves the current ownership split.],
  lbl: "tab-scope",
  columns: (1fr, 2fr, 2fr),
  header: ([Scope], [Advantage], [Cost]),
  rows: (
    (
      [Local],
      [Frame stealing cannot pass pressure directly to another process.],
      [A process may remain short of frames even while another process could spare one.],
    ),
    (
      [Global],
      [Frames can move to where they are needed, often improving throughput.],
      [A process's fault rate can depend on other processes' behavior.],
    ),
  ),
)

#pitfall[Global and local specify *where to look for a victim*. FIFO, LRU and clock specify *how to pick* within the eligible set. Priority can also influence frame allocation or which processes may lose a frame.]

On a *NUMA* machine, placement matters too: a CPU can access memory attached to its own node faster than memory attached to another node. A frame can be eligible yet costly to access. Keeping a process near the memory it uses helps avoid that extra latency.

#source-note[Sources: Silberschatz 9e §9.5 pp. 421–425 · Lecture 07 deck labels 9.47–9.50 · Final 2024 Q1(37).]

#pagebreak()
== 9.6 Thrashing

Consider a loop that repeatedly touches pages A, B, C and D. With four frames it can load them once and then hit on each pass. With only three frames, both FIFO and LRU evict the page needed next: the fault for D removes A, the fault for A removes B, and so on. Each individual replacement completes; collectively the process makes little progress.

#definition(title: "Thrashing")[
  A process thrashes when it spends more time paging than executing. Its allocation is too small for the pages it actively needs, so it repeatedly evicts and reloads useful pages.
]

@fig-thrash shows how this can affect the whole system. Processes waiting for page I/O leave fewer ready to run. If the OS reads low CPU utilization as a signal to admit more processes, it increases competition for the same frames. Global replacement can spread the pressure when one process takes another's frames. Local replacement limits that spread, but all processes may still share a busy paging device.

#fig(
  caption: [The admission feedback loop and two ways to break it. A transient burst while a new locality loads is not by itself sustained thrashing.],
  lbl: "fig-thrash",
)[
  #grid(
    columns: (1fr, auto, 1fr, auto, 1fr),
    gutter: 4pt,
    align: horizon,
    node(
      [RAM pressure],
      [Active pages cannot all stay resident.],
      fill: o-warm,
      sc: o-rust,
    ),
    harr(),
    node(
      [More faults],
      [Useful pages repeatedly leave and return.],
      fill: o-warm,
      sc: o-rust,
    ),
    harr(),
    node(
      [CPU waits],
      [Fewer processes ready while paging I/O queues.],
      fill: o-warm,
      sc: o-rust,
    ),
  )
  #v(6pt)
  #align(center)[#opill(
    [Admitting more processes feeds back into RAM pressure],
    fill: o-warm,
    sc: o-rust,
  )]
  #varr()
  #grid(
    columns: (1fr, 1fr),
    gutter: 8pt,
    node(
      [Working set],
      [Estimate active pages. If total demand exceeds the frame budget, suspend a process.],
      fill: o-green-soft,
      sc: o-green,
    ),
    node(
      [Page-fault frequency],
      [Measure the fault rate. Add frames when it stays too high.],
      fill: o-blue-soft,
      sc: o-blue,
    ),
  )
]

=== Locality and the working-set window

A *locality* is a group of pages used together during one phase. A program can move to a different locality when it enters another loop or procedure. To estimate the current locality, take the last $Delta$ references through time $t$ and discard duplicates. The resulting set is $"WS"(t)$; its number of distinct pages is the working-set size, $"WSS"(t)$.

@fig-window uses the same window length at three endpoints. Read the last eight positions at each endpoint, then write each page only once. The middle window straddles a transition and temporarily contains pages from both phases.

#fig(
  caption: [Three snapshots of an eight-reference window. Blue and green separate the two access phases.],
  lbl: "fig-window",
)[
  #let window-row(t, refs, first-phase, summary) = (
    dtitle(t),
    ..refs
      .enumerate()
      .map(((j, p)) => cellblk(
        str(p),
        fill: if j < first-phase { o-blue-soft } else { o-green-soft },
        size: 9pt,
      )),
    dtxt(summary, size: 8.6pt),
  )
  #grid(
    columns: (35pt,) + (1fr,) * 8 + (1.95fr,), gutter: 3pt, align: horizon,
    ..window-row(
      [t = 8],
      (1, 5, 1, 2, 3, 1, 5, 2),
      8,
      [\{1, 2, 3, 5\} · size 4],
    ),
    ..window-row(
      [t = 16],
      (3, 5, 1, 2, 4, 0, 4, 6),
      4,
      [\{0, 1, 2, 3, 4, 5, 6\} · size 7],
    ),
    ..window-row([t = 22], (4, 6, 4, 0, 6, 4, 0, 4), 0, [\{0, 4, 6\} · size 3]),
  )
]

#pagebreak()
=== Use the working set to decide admission

If $Delta$ is too small, the window may miss pages a locality still needs. A very large $Delta$ can lump several localities together. For example, changing the window in @fig-window to length 16 at $t = 22$ reaches back to ref. 7 and includes both phases, increasing the estimate from 3 to 7.

The model sums the current working-set sizes: $D = sum_i "WSS"_i$. Compare that demand with the $m$ frames available to the processes. If $D > m$, those working sets cannot all fit under the model. Suspend a process and redistribute its frames; if $D <= m$, the estimated active demand fits. Tracking the exact window on every memory reference is costly; reference bits sampled by a timer can provide an approximation.

#example(title: "Working-set demand: 14 frames needed, 12 available")[
  Four processes have working-set sizes 4, 3, 5 and 2. Thus $D = 4 + 3 + 5 + 2 = 14 > 12$. Suspending the process with a working-set size of 5 reduces the estimated active demand to 9, which fits. The sizes estimate demand; the frames actually released depend on the suspended process's current allocation.
]

=== Page-fault frequency (PFF): use the measured rate

The working set estimates what a process is using. PFF observes the result directly: how often does it fault? Choose an upper and lower threshold and adjust allocations over time. @fig-pff is the control rule, including the case where the system cannot supply another frame.

#fig(
  caption: [PFF feedback. Respect the architecture's minimum when reclaiming frames.],
  lbl: "fig-pff",
)[
  #node(
    [Measure a process's page-fault rate],
    [Compare the measured rate with the two bounds.],
  )
  #varr()
  #grid(
    columns: (1fr, 1fr, 1.25fr),
    gutter: 6pt,
    [
      #node(
        [Below lower],
        [Reclaim a frame if possible.],
        fill: o-green-soft,
        sc: o-green,
      )
    ],
    [
      #node([Within bounds], [Keep the allocation.])
    ],
    [
      #node(
        [Above upper],
        [An additional frame is needed.],
        fill: o-warm,
        sc: o-rust,
      )
      #varr(label: [Free frame?])
      #panel(title: [If yes])[Give it to this process.]
      #v(4pt)
      #panel(title: [If no])[Suspend a process and redistribute its frames.]
    ],
  )
]

When the process changes locality the fault rate can spike until the new pages arrive, then fall again. Interpret a high rate over time: chronically insufficient frames cause repeat faults in the same locality. Swapping out a process can relieve that pressure; *swapping* is the mechanism, while *thrashing* is the condition.

#source-note[Sources: Silberschatz 9e §9.6 pp. 425–430 · Lecture 07 deck labels 9.52–9.60.]

#pagebreak()
== Exam focus

=== Trace the string on your paper

The 22-reference runs in @tab-fifo, @tab-opt and @tab-lru cover Finals 2023 and 2024. Final 2025's second printed Q3 has 20 references. It shares the first 12, then goes directly from `… 0, 3` to `2, 1, 2, 0, 1, 7, 0, 1`. Its totals happen to match the longer string for FIFO and LRU.

@tab-final25 completes the separate 20-reference run. Use columns 1–12 of @tab-lru and @tab-fifo for the common prefix, then switch to the corresponding panel below. The carry-in is the frame state after reference 12.

// After independently tracing Final 2025, its FIFO/LRU frame contents
// and outcomes match the longer trace with positions 13 and 14 removed.
#let final25-columns = range(12) + range(14, 22)
#let final25(row) = final25-columns.map(i => row.at(i))
#tfig(
  caption: [Final 2025, references 13–20. Prefix plus suffix: LRU 9 + 3 = 12 faults; FIFO 10 + 5 = 15 faults.],
  lbl: "tab-final25",
)[
  #trace-panel(
    final25(exam-ref),
    exam-lru-frames.map(final25),
    final25(exam-lru-faults),
    final25(exam-lru-victims),
    12,
    8,
    [LRU · final eight references],
  )
  #v(8pt)
  #trace-panel(
    final25(exam-ref),
    exam-fifo-frames.map(final25),
    final25(exam-fifo-faults),
    final25(exam-fifo-victims),
    12,
    8,
    [FIFO · final eight references],
  )
]

#exam-note[
  *How to show your method.* Keep frame rows fixed. Check for a hit before choosing a victim; on a hit, copy the frame state across, updating recency for LRU. On a fault, fill an empty frame or overwrite only the victim's row. Use a fresh table for each policy. Finish with the requested unit: *page faults* or *evictions*.
]

#pitfall[Only subtract filled empty frames from faults to obtain evictions in this kind of isolated trace. With three initially empty frames, subtract three only if the string fills all three.]

#pagebreak()
=== Past-paper map

Start with the written problems, then use @tab-exam to rehearse what each group of concept questions actually tests. References follow the printed question numbers and the OS exam index.

#dtable(
  caption: [Chapter 9 revision map from the OS question bank and exam index.],
  lbl: "tab-exam",
  columns: (1.35fr, 2.8fr),
  header: ([Paper and item], [What to practise]),
  rows: (
    (
      [Final 2023 · Q3(68)–(70)],
      [Three 1.5-mark MCQs. Give 12 LRU faults, 12 FIFO *evictions*, 9 OPT faults. Rework the traces in §9.4.],
    ),
    (
      [Final 2024 · Q2(3)(b)],
      [5 marks. Give all three *fault* counts on the same 22 references: LRU 12, FIFO 15, OPT 9.],
    ),
    (
      [Final 2025 · second printed Q3],
      [10 marks. Fill LRU and FIFO frame tables for the 20-reference string. Use @tab-final25.],
    ),
    (
      [Final 2023 · Q1(1)–(11)],
      [T/F: page-fault trap, possible context switch, EAT, zero-fill and dirty-bit use; equal allocation, second chance and what causes thrashing.],
    ),
    (
      [Final 2023 · Q2(50), Q2(52)–(57)],
      [MCQs: local/global scope, thrashing vs swapping, virtual memory, valid vs dirty, demand paging, Belady and the working set. Q2(51) covers the Chapter 8 TLB.],
    ),
    (
      [Final 2024 · Q1(24)–(37)],
      [MCQs: fault terminology and backing storage, COW, EAT, replacement/clock, local/global, working sets and thrashing. Q1(37) is the proportional split worked in §9.5.],
    ),
    (
      [Final 2025 · Q1(2), (3), (9); Q2(22), (39), (40)],
      [T/F and MCQs: partial residency, Belady's anomaly, working-set prevention, thrashing, and the dirty bit's role in eviction.],
    ),
    (
      [Midterm 2022 · Q1(5)],
      [Revise whether full residency is *required*. The bank rephrases the printed “allows” wording to match the concept tested.],
    ),
  ),
)

#keypoint[
  Before you finish, check three separate decisions: *Does the page exist here now?* (residency and the fault path); *which frame can leave?* (scope and victim policy); *can active demand fit?* (working sets or measured fault frequency). Keeping those questions separate helps when an exam statement mixes the terms.
]

=== Quick checks before the paper

+ *A read sets the reference bit.* Does that require write-back? No. The modify bit answers a separate question: whether the contents changed.
+ *A loop is faulting on nearly every access.* Would admitting another process help? If active demand already exceeds available frames, that adds pressure. Free up frames by suspending a process or reduce the active workload.
+ *An EAT problem gives a 2 ms fault path and a 100 ns ordinary access.* What units should you use? Convert 2 ms to 2,000,000 ns before taking the weighted average.

#source-note[Exam alignment: OS question bank (Chapter 9) and OS exam index. Trace totals are worked calculations; the Final 2025 index records no official answer key.]
