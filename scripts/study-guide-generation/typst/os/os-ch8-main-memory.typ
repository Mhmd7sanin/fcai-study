#import "../lib/os.typ": *

#show: os-guide-doc.with(
  chapter-label: "Chapter 8",
  title: "Main Memory",
  range: "Sections 8.1–8.6",
  description: "Where a running program lives, who may touch it, and how the address the CPU emits becomes the address memory sees: base/limit protection and address binding, swapping, contiguous allocation with first-fit, best-fit and worst-fit, segmentation, paging with the TLB and effective access time, and hierarchical, hashed and inverted page tables — with worked numbers, diagrams and the exam drawing recipes.",
  lectures: "Lecture 06",
  exam-matters: "The big drawing question appears on Final 2023 Q5 (9 marks) and Final 2024 Q2.2 (10 marks): illustrate, by drawing only, the logical-to-physical address translation for contiguous allocation, paging and segmentation. Final 2025 adds objective items (Q1 #5–6, #8; Q2 #33–38) and a 5-mark TLB effective-access-time calculation in printed Q3. Other coverage includes Final 2023 paging arithmetic (Q3.65–67: page size, offset bits and maximum resident pages with a 12 KB kernel) and conceptual MCQ / true-false items on logical vs physical addresses, base/limit and relocation registers, dynamic loading and dynamic linking, fragmentation, segmentation vs paging, the TLB and effective access time, and hierarchical / hashed / inverted page tables. The labs practise first-fit, best-fit, worst-fit and paging/segmentation translation with the same recipes as the exam.",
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

// Captioned diagram with an optional label for in-text references.
#let fig(caption: none, lbl: none, body) = {
  let f = diagram(caption: caption)[
    #set par(justify: false)
    #set text(hyphenate: false)
    #body
  ]
  if lbl != none { [#f #label(lbl)] } else { f }
}

// Palette reused across memory diagrams.
#let c-os = rgb("#e7e3da")
#let c-proc = o-blue-soft
#let c-new = o-warm
#let c-share = o-green-soft
#let c-data = rgb("#efeaf7")
#let c-tab = rgb("#f3efe0")
#let c-soft = rgb("#f7f5f0")

// Diagram typography.
#let dtxt(body, size: 8.4pt, fill: o-ink, weight: "regular") = text(
  font: "DejaVu Sans",
  size: size,
  fill: fill,
  weight: weight,
  body,
)
#let dtitle(body, size: 7.9pt, fill: o-blue) = text(
  font: "DejaVu Sans",
  size: size,
  weight: "bold",
  fill: fill,
  body,
)
#let mono(body, size: 8.4pt, weight: "medium", fill: o-ink) = text(
  font: "DejaVu Sans Mono",
  size: size,
  weight: weight,
  fill: fill,
  body,
)

// Generic diagram cell.
#let cellblk(
  txt,
  fill: white,
  sc: o-muted,
  tc: o-ink,
  dashed: false,
  size: 8.2pt,
  weight: "regular",
  h: none,
  inset: (x: 4pt, y: 4pt),
  radius: 2pt,
) = block(
  width: 100%,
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
  pad: 5pt,
  size: 8.4pt,
) = block(
  width: 100%,
  fill: fill,
  stroke: 0.75pt + sc,
  radius: 3pt,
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
      #v(1pt)
    ]
    #text(font: "DejaVu Sans", size: size)[#body]
  ]
]

// Register chip.
#let reg(name, val, sc: o-blue, fill: o-blue-soft, size: 9.6pt) = block(
  width: 100%,
  inset: (x: 5pt, y: 3pt),
  radius: 2.5pt,
  stroke: 0.75pt + sc,
  fill: fill,
)[
  #align(center)[
    #text(font: "DejaVu Sans", size: 7.4pt, weight: "bold", fill: sc)[#name] \
    #text(font: "DejaVu Sans Mono", size: size, weight: "bold")[#val]
  ]
]

// Rounded panel used to group sub-parts of a figure.
#let panel(
  title: none,
  fill: white,
  sc: o-rule,
  title-sc: o-blue,
  pad: 6pt,
  size: 8.4pt,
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

// Bit-field row with readable labels.
#let bits(fields, sc: o-blue, fill: white, mono-size: 9.8pt) = grid(
  columns: fields.map(f => f.at(2) * 1fr),
  gutter: 3pt,
  ..fields.map(f => block(
    width: 100%,
    stroke: 0.8pt + sc,
    radius: 2.5pt,
    inset: (x: 3pt, y: 5pt),
    fill: fill,
  )[
    #align(center)[
      #text(font: "DejaVu Sans", size: 7.6pt, fill: o-muted)[#f.at(0)] \
      #text(
        font: "DejaVu Sans Mono",
        size: mono-size,
        weight: "bold",
        fill: sc,
      )[#f.at(1)]
    ]
  ]),
)

// Small circled step number.
#let stepnum(n, fill: o-blue, tc: white, d: 15pt) = box(
  width: d,
  height: d,
  radius: d / 2,
  fill: fill,
)[#align(center + horizon)[#text(
  font: "DejaVu Sans",
  size: 8pt,
  weight: "bold",
  fill: tc,
)[#n]]]

// Horizontal memory strip; parts are dictionaries:
// (label: "OS", sub: "20 KB", w: 20, fill: c-os, sc: o-muted, dashed: false)
#let strip(parts, h: 28pt, gap: 2pt) = {
  let parts = if type(parts) == dictionary { (parts,) } else { parts }
  grid(
    columns: parts.map(p => p.at("w", default: 1) * 1fr),
    gutter: gap,
    ..parts.map(p => {
      let dashed = p.at("dashed", default: false)
      let sc = p.at("sc", default: o-muted)
      block(
        width: 100%,
        height: h,
        fill: p.at("fill", default: white),
        stroke: if dashed {
          (paint: sc, thickness: 0.7pt, dash: "dashed")
        } else {
          0.7pt + sc
        },
        radius: 2pt,
        inset: (x: 2pt, y: 2pt),
      )[
        #align(center + horizon)[
          #text(
            font: "DejaVu Sans",
            size: p.at("size", default: 8pt),
            weight: p.at("weight", default: "medium"),
            fill: p.at("tc", default: o-ink),
          )[#p.at("label", default: "")]
          #if p.at("sub", default: none) != none [
            \ #text(
              font: "DejaVu Sans",
              size: p.at("size", default: 8pt) - 0.7pt,
              fill: o-muted,
            )[#p.at("sub")]
          ]
        ]
      ]
    }),
  )
}

// Horizontal arrow with optional label, sized for dotted flows.
#let farr(label: none) = box(inset: (x: 2pt))[
  #if label != none [#text(
      font: "DejaVu Sans",
      size: 7.6pt,
      fill: o-muted,
    )[#label] #h(1.5pt)]
  #text(size: 12pt, fill: o-muted)[→]
]

// =============================================================================
== 8.1 Background

Every instruction a CPU executes and every operand it reads or writes must be
reachable through an address the CPU can place on the memory bus. Main memory is
a linear array of bytes, each with a unique *physical address*. A running process
also sees a linear array of bytes, but its bytes are numbered from 0 in its own
*logical address space*. The operating system's job is to let many processes share
one physical memory safely and efficiently: it must decide *where* each process
lives, *who* may touch which bytes, and *how* the address a program knows
becomes the address memory understands.

Three ideas recur in this chapter. *Translation* turns a logical address into a
physical one. *Protection* rejects an address a process has no right to use.
*Placement* chooses where in physical memory a process's bytes reside. Section
8.1 builds the hardware tools for translation and protection; §8.2 adds swapping
as a first answer to memory pressure; §§8.3–8.5 present the three placement
schemes — contiguous allocation, segmentation and paging; §8.6 shows how to keep
page tables small when address spaces become huge.

Use @fig-roadmap to see how placement, translation and protection fit together.

#fig(
  caption: [The chapter in one map. Each section answers one question, building on the tools of the previous ones.],
  lbl: "fig-roadmap",
)[
  #let rcard(num, title, q, fill, sc) = panel(
    title: [#num · #title],
    fill: fill,
    sc: sc,
    title-sc: sc,
    pad: 6pt,
  )[#q]
  #grid(
    columns: (1fr, 1fr, 1fr),
    column-gutter: 7pt,
    row-gutter: 7pt,
    rcard(
      "8.1",
      "Background",
      [Who may touch memory, and when does an address become final? Base/limit, binding times, MMU, dynamic loading and linking.],
      c-proc,
      o-blue,
    ),
    rcard(
      "8.2",
      "Swapping",
      [Can the total memory of all processes exceed physical RAM? Whole processes move to a backing store.],
      c-new,
      o-rust,
    ),
    rcard(
      "8.3",
      "Contiguous allocation",
      [One consecutive slice per process. Holes, first/best/worst-fit, external and internal fragmentation, compaction.],
      o-green-soft,
      o-green,
    ),

    rcard(
      "8.4",
      "Segmentation",
      [Variable-sized pieces that match how programmers think: code, data, stack, library.],
      c-data,
      rgb("#5b4a86"),
    ),
    rcard(
      "8.5",
      "Paging",
      [Fixed-size pages placed in any free frames: page table, TLB, effective access time, sharing.],
      c-tab,
      o-rust,
    ),
    rcard(
      "8.6",
      "Page-table structures",
      [Single-level tables get huge: hierarchical, hashed and inverted tables scale paging.],
      c-soft,
      o-blue,
    ),
  )
]

=== 8.1.1 Basic hardware and memory protection

Only two kinds of storage are directly addressable by machine instructions:
*registers* built into the CPU and *main memory*. No machine instruction takes a
disk address. Therefore any program or data a process is about to use must be
brought from disk into main memory first.

#grid(
  columns: (1fr, 1fr, 1fr),
  column-gutter: 8pt,
  row-gutter: 5pt,
  panel(
    title: [REGISTERS],
    fill: c-proc,
    sc: o-blue,
    title-sc: o-blue,
    pad: 5pt,
  )[Accessible within one CPU clock cycle or less. Small and explicitly named by instructions.],
  panel(
    title: [MAIN MEMORY],
    fill: o-green-soft,
    sc: o-green,
    title-sc: o-green,
    pad: 5pt,
  )[Reached across the memory bus; an access can take many CPU cycles, so the processor *stalls* waiting. A hardware-managed *cache* sits between CPU and memory.],
  panel(
    title: [DISK / FLASH],
    fill: c-new,
    sc: o-rust,
    title-sc: o-rust,
    pad: 5pt,
  )[Not directly addressable by the CPU. Data must be transferred into memory through device controllers and the OS first.],
)

The memory unit itself is oblivious to meaning. It sees only a stream of
(address, read) or (address, data, write) requests; it cannot tell whether an
address came from the program counter, a stack pointer, an indexed load or a
literal, nor whether the bytes belong to instructions or data. Protection
therefore cannot rely on the memory unit guessing intent. The OS must also be
protected from user processes, and on multiuser systems user processes from one
another. Checking every access in software would be far too slow, so the check
is made in hardware, on *every* address generated in user mode.

#definition(title: "Base and limit registers")[
  *Base register* — holds the smallest legal physical memory address of the process. *Limit register* — holds the *size* of the range of legal addresses (not the last address). Together they bound the process's legal address space. The hardware compares every logical address `A` generated in user mode with the limit: the reference is legal only if `A < limit`; then the MMU adds the base to form the physical address `base + A`. Any other reference traps to the operating system as a fatal addressing error. The base and limit registers can be loaded only by the OS using a privileged instruction, and the dispatcher reloads them on a context switch. In kernel mode the OS has unrestricted access to both OS and user memory.
]

Trace the rejected address in @fig-baselimit: it never reaches the adder.

#fig(
  caption: [Hardware address protection with base and limit registers (after Figure 8.2). A user-mode logical address `A` is checked against the *limit register* first. If `A < limit`, the *base register* is added and the sum goes to memory; otherwise the CPU traps to the OS. The textbook values are base = 300,040 and limit = 120,900, so the legal physical range is 300,040 … 420,939.],
  lbl: "fig-baselimit",
)[
  #grid(
    columns: (0.82fr, auto, 1.7fr, auto, 1.5fr, auto, 1.05fr),
    column-gutter: 4pt,
    align: horizon,
    node(
      "CPU",
      [Logical `A` \ User mode],
      fill: c-proc,
      sc: o-blue,
      size: 8.2pt,
    ),
    farr(),
    node(
      "COMPARE",
      [*A < limit?* \ Limit = 120,900 \ *No → trap to OS*],
      fill: c-new,
      sc: o-rust,
    ),
    farr(label: [yes]),
    node(
      "ADD BASE",
      [physical address = *A + base* \ base register = 300,040],
      fill: o-green-soft,
      sc: o-green,
      size: 8.4pt,
    ),
    farr(),
    node(
      "MEMORY",
      [Use the physical sum],
      fill: c-proc,
      sc: o-blue,
      size: 8.2pt,
    ),
  )
  #v(6pt)
  #grid(
    columns: (1fr, auto, 1fr),
    column-gutter: 6pt,
    align: horizon,
    strip((
      label: "logical A: 0 … 120,899",
      sub: "120,900 legal addresses (= limit)",
      w: 1,
      fill: c-proc,
      sc: o-blue,
    )),
    farr(label: [add 300,040]),
    strip((
      label: "physical: 300,040 … 420,939",
      sub: "last = base + limit − 1",
      w: 1,
      fill: o-green-soft,
      sc: o-green,
    )),
  )
]

#example(title: "Base and limit arithmetic")[
  With base = 300,040 and limit = 120,900, the legal logical addresses are
  `0 … 120,899`. Check the limit first, then add the base:
  - `A = 0`: $0 < 120900$ → legal, physical $300040 + 0 = 300040$.
  - `A = 120,899`: $120899 < 120900$ → legal, physical $300040 + 120899 = 420939$ — the *last legal physical address* $= "base" + "limit" - 1$.
  - `A = 120,900`: $120900 < 120900$ is false → *trap*; no memory access occurs.

  *Check yourself.* If base = 200,000 and limit = 80,000, legal logical addresses are 0 … 79,999. Logical 79,999 maps to $200000 + 79999 = 279999$; logical 80,000 and 90,000 both trap. The limit is a *length*, not an end address, and the comparison is against the *logical* address *before* adding the base.
]

=== 8.1.2 Address binding

An address in a program is not born as a physical memory location. At different
stages of a program's life, the same item is named in different ways:

- In the *source program*, addresses are generally *symbolic* — a variable name such as `count`.
- A *compiler* binds symbolic addresses to *relocatable* addresses, for example "the byte 14 bytes from the beginning of this module".
- A *linkage editor or loader* binds relocatable addresses to *absolute* addresses, for example 74014.
- At *run time*, if execution-time binding is used, the MMU translates the logical address the program uses into a physical address on every reference.

Each step is a mapping from one address space to another. Programs waiting on
disk to be brought into memory form the *input queue*. Most systems let a user
process reside in any part of physical memory, so its first address need not be
00000 — but that freedom depends on *when* the final binding is made.

The names change along the path in @fig-binding. @tab-binding compares the
three possible moments for binding the final address.

#fig(
  caption: [From source to object module to execution. The last two rows show alternative binding paths for relocatable code.],
  lbl: "fig-binding",
)[
  #grid(
    columns: (1fr, auto, 1.5fr),
    gutter: 5pt,
    align: horizon,
    node("SOURCE", [symbolic name `count`]),
    farr(label: [compile]),
    node("OBJECT MODULE", [relocatable: 14 bytes from module start]),

    node("LOAD-TIME PATH", [loader chooses location]),
    farr(label: [bind]),
    node(
      "BEFORE EXECUTION",
      [fixed physical address `74014`],
      fill: c-new,
      sc: o-rust,
    ),

    node("EXECUTION-TIME PATH", [program uses logical addresses]),
    farr(label: [run]),
    node(
      "DURING EXECUTION",
      [MMU translates each reference],
      fill: c-share,
      sc: o-green,
    ),
  )
]

#dtable(
  caption: [The three binding times. The later the binding, the more freedom the OS has to move a process — and the more hardware support translation needs.],
  columns: (0.8fr, 1.35fr, 1.1fr, 0.7fr, 1.0fr, 1.05fr),
  header: (
    "Binding",
    "What is decided, and when",
    "If the start location changes",
    "Logical = physical?",
    "Hardware needed",
    "Typical case",
  ),
  rows: (
    (
      [*Compile time*],
      [The compiler knows the process will reside at a fixed address and emits *absolute code*.],
      [Must *recompile* the program.],
      [yes],
      [none],
      [MS-DOS `.COM` programs],
    ),
    (
      [*Load time*],
      [The compiler produces *relocatable code*; the loader binds it to an absolute address when loading.],
      [Must *reload* the program at the new address.],
      [yes],
      [none beyond the loader],
      [program location unknown at compile time],
    ),
    (
      [*Execution time*],
      [Binding is delayed until run time because the process may move while executing; the CPU emits logical addresses and the MMU translates each one.],
      [The process can be *moved*; update the base register.],
      [*no* (logical is then called *virtual*)],
      [address map: base/limit, MMU],
      [*most general-purpose OSs*],
    ),
  ),
  lbl: "tab-binding",
)

=== 8.1.3 Logical versus physical address space

An address generated by the CPU is a *logical address*; an address seen by the
memory unit — the value loaded into the memory-address register — is a *physical
address*. The set of all logical addresses generated by a program is its *logical
address space*; the set of all corresponding physical addresses is its *physical
address space*. Under compile-time and load-time binding the two are identical.
Under execution-time binding they differ, and the logical address is usually
called a *virtual address*.

The run-time mapping is performed by a hardware device called the
*memory-management unit (MMU)*. One simple MMU generalizes the base-register
scheme: the base register is now called a *relocation register*, and its value is
added to every address generated by a user process at the moment the address is
sent to memory. The user program deals only with logical addresses: it may
compute, store and compare them, but it never sees the real physical addresses.

In @fig-mmu, the same offset reaches a different byte after a context switch.

#fig(
  caption: [Dynamic relocation through an MMU (after Figure 8.4). Left: the process's logical address space. Right: physical memory. The MMU adds the relocation register (14,000) to every logical address. Bottom: after a context switch the same logical address 346 produces a different physical address because the process's relocation value changed.],
  lbl: "fig-mmu",
)[
  #grid(
    columns: (1fr, auto, 1.35fr, auto, 1fr),
    column-gutter: 5pt,
    align: horizon,
    block(width: 100%)[
      #align(center)[#dtitle[LOGICAL ADDRESS SPACE — CPU VIEW]]
      #v(3pt)
      #strip(
        (label: "0", sub: "start", w: 1, fill: c-proc, sc: o-blue),
        h: 30pt,
      )
      #v(2pt)
      #strip(
        (label: "346", sub: "the reference", w: 1, fill: c-new, sc: o-rust),
        h: 30pt,
      )
      #v(2pt)
      #strip(
        (label: "max", sub: "end", w: 1, fill: c-proc, sc: o-blue),
        h: 30pt,
      )
    ],
    farr(label: [346]),
    block(
      width: 100%,
      fill: o-green-soft,
      stroke: 0.8pt + o-green,
      radius: 3pt,
      inset: (x: 8pt, y: 8pt),
    )[
      #align(center)[
        #dtitle(fill: o-green)[MMU — ADDER]
        #v(3pt)
        #reg("relocation register (base)", "14000", sc: o-green, fill: white)
        #v(4pt)
        #dtxt(size: 8.4pt)[physical = logical + relocation]
        #v(1pt)
        #dtxt(size: 8.4pt)[346 + 14,000 = *14,346*]
      ]
    ],
    farr(label: [14,346]),
    block(width: 100%)[
      #align(center)[#dtitle[PHYSICAL MEMORY — MEMORY VIEW]]
      #v(3pt)
      #strip(
        (
          label: "14,000",
          sub: "relocation",
          w: 1,
          fill: o-green-soft,
          sc: o-green,
        ),
        h: 30pt,
      )
      #v(2pt)
      #strip(
        (label: "14,346", sub: "14,000 + 346", w: 1, fill: c-new, sc: o-rust),
        h: 30pt,
      )
      #v(2pt)
      #strip(
        (
          label: "14,000 + max",
          sub: "end",
          w: 1,
          fill: o-green-soft,
          sc: o-green,
        ),
        h: 30pt,
      )
    ],
  )
  #v(6pt)
  #block(
    width: 100%,
    fill: c-soft,
    stroke: 0.6pt + o-rule,
    radius: 3pt,
    inset: (x: 7pt, y: 5pt),
  )[
    #grid(
      columns: (auto, 1fr, 1fr),
      column-gutter: 8pt,
      align: horizon,
      dtitle[AFTER A CONTEXT SWITCH],
      panel(
        fill: white,
        sc: o-blue,
        pad: 4pt,
        size: 8.2pt,
      )[P1 · relocation = 14,000: logical 346 → physical *14,346*],
      panel(
        fill: white,
        sc: o-rust,
        pad: 4pt,
        size: 8.2pt,
      )[P2 · relocation = 28,000: logical 346 → physical *28,346*],
    )
  ]
]

#keypoint[
  *Do not confuse the two directions.* Logical (virtual) addresses are what the CPU emits; physical addresses are what the memory unit receives. Under compile- or load-time binding the numbers happen to be equal, so no MMU is needed. Under execution-time binding they differ and the *relocation register* supplies the difference; the dispatcher reloads it when switching processes.
]

=== 8.1.4 Dynamic loading

So far we assumed that a process's entire program and data must be in physical
memory before it can execute. That limits a process to the size of physical
memory and ignores the fact that many routines — especially error handlers and
rarely used options — may never be called during a particular run.

*Dynamic loading* delays loading until a routine is actually called. All routines
are kept on disk in a *relocatable load format*; only the main program is loaded
first. When the main program calls a routine, it first checks whether that
routine has already been loaded. If it has not, a *relocatable linking loader*
is called to load the desired routine into memory and update the program's
address tables; control then passes to the newly loaded routine.

The benefit is better memory-space utilization: an unused routine is never
loaded, so the portion of the program actually in memory can be much smaller
than the total program. Dynamic loading requires *no special support from the
operating system*; the program's designers implement it (the OS may help by
providing library routines). Note the exam nuance: dynamic loading lets a
program begin execution without being *completely* loaded. Without a mechanism
to unload routines, it does not by itself let a program's live footprint exceed
physical memory.

Compare what is resident after the same calls in @fig-dynload.

#fig(
  caption: [Dynamic loading. Left: without it, every routine — including a large, rarely used error handler — is resident as soon as the program starts. Right: with it, only called routines are loaded; the error routine stays on disk in relocatable load format until the first call invokes the linking loader. Sizes are illustrative.],
  lbl: "fig-dynload",
)[
  #grid(
    columns: (1fr, 1fr),
    column-gutter: 12pt,
    [
      #align(center)[#dtitle[WITHOUT DYNAMIC LOADING]]
      #v(3pt)
      #strip(
        (
          (label: "main 30 KB", w: 30, fill: c-proc, sc: o-blue),
          (label: "routine A 20 KB", w: 20, fill: c-proc, sc: o-blue),
          (label: "routine B 10 KB", w: 10, fill: c-proc, sc: o-blue),
          (label: "error handler 40 KB", w: 40, fill: c-new, sc: o-rust),
        ),
        h: 36pt,
      )
      #v(3pt)
      #align(center)[#dtxt(size: 8.2pt)[all 100 KB resident from the start]]
    ],
    [
      #align(center)[#dtitle[WITH DYNAMIC LOADING]]
      #v(3pt)
      #strip(
        (
          (label: "main 30 KB", w: 30, fill: c-proc, sc: o-blue),
          (label: "routine A 20 KB", w: 20, fill: c-proc, sc: o-blue),
          (label: "routine B 10 KB", w: 10, fill: c-proc, sc: o-blue),
          (label: "free", w: 40, fill: white, sc: o-muted, dashed: true),
        ),
        h: 36pt,
      )
      #v(3pt)
      #align(center)[#dtxt(
        size: 8.2pt,
      )[60 KB resident — error handler still on disk]]
    ],
  )
  #v(7pt)
  #grid(
    columns: (1fr, auto, 1.25fr, auto, 1.25fr, auto, 1.25fr),
    column-gutter: 4pt,
    align: horizon,
    node("CALL", [main calls routine R], fill: c-proc, sc: o-blue, size: 8.2pt),
    farr(),
    node(
      "IS R LOADED?",
      [check program's address table],
      fill: c-new,
      sc: o-rust,
      size: 8.2pt,
    ),
    farr(label: [no]),
    node(
      "LINKING LOADER",
      [load R from disk; update address tables],
      fill: o-green-soft,
      sc: o-green,
      size: 8.2pt,
    ),
    farr(),
    node(
      "RUN R",
      [control passes to the routine],
      fill: c-proc,
      sc: o-blue,
      size: 8.2pt,
    ),
  )
]

=== 8.1.5 Dynamic linking and shared libraries

*Static linking* treats system libraries like any other object module: the loader
combines the library routines into the binary program image. Every program then
carries its own copy of the routines it references, wasting both disk space and
main memory when many programs use the same library.

*Dynamic linking* postpones the linking of system libraries until execution time.
A small piece of code called a *stub* is included in the image for each
library-routine reference. When the stub is executed, it checks whether the
needed routine is already in memory; if not, it loads the routine into the
process's address space. Either way, the stub then *replaces itself* with the
address of the routine and executes it, so the next time that piece of code is
reached the library routine is called directly with no further linking cost. All
processes that use a library therefore execute only *one copy* of the library
code — these libraries are called *shared libraries*.

Dynamic linking also simplifies library maintenance: a library can be replaced
by a new version and programs automatically use it. To avoid incompatible
versions, version information is kept in both the program and the library; a
minor change keeps the same version number, a major change increments it, and
several versions may be loaded at the same time. When processes are protected,
the OS must help: it checks whether the routine is in the process's memory
address space and, if not, adds it, and it allows several processes to access the
same physical library code.

Follow the first call and the subsequent call in @fig-stub.

#fig(
  caption: [How a stub resolves a shared-library call. Step 1: the program calls the stub in its own image. Step 2: on the first call the stub locates and loads the library routine (one physical copy shared by all users), then patches itself to jump straight to the routine. Step 3: later calls go directly to the shared routine.],
  lbl: "fig-stub",
)[
  #grid(
    columns: (1fr, auto, 1fr, auto, 1fr),
    column-gutter: 4pt,
    align: horizon,
    panel(
      title: [1 · FIRST CALL],
      fill: c-proc,
      sc: o-blue,
      title-sc: o-blue,
      pad: 6pt,
    )[program calls #mono("stub_for_printf()") inside its own code],
    farr(),
    panel(
      title: [2 · STUB RESOLVES],
      fill: c-new,
      sc: o-rust,
      title-sc: o-rust,
      pad: 6pt,
    )[routine not yet in memory → load shared library; overwrite the stub with the routine's real address],
    farr(),
    panel(
      title: [3 · LATER CALLS],
      fill: o-green-soft,
      sc: o-green,
      title-sc: o-green,
      pad: 6pt,
    )[stub jumps directly to #mono("printf") in the shared library — no lookup, no linking],
  )
  #v(7pt)
  #align(center)[#dtitle[ONE PHYSICAL COPY OF THE LIBRARY CODE IN MEMORY]]
  #v(3pt)
  #grid(
    columns: (1fr, 1fr, 1fr, auto, 1.4fr),
    column-gutter: 6pt,
    align: horizon,
    panel(
      title: [PROCESS P1],
      fill: c-proc,
      sc: o-blue,
      title-sc: o-blue,
      pad: 4pt,
      size: 8.2pt,
    )[page table entry → shared frame],
    panel(
      title: [PROCESS P2],
      fill: c-proc,
      sc: o-blue,
      title-sc: o-blue,
      pad: 4pt,
      size: 8.2pt,
    )[page table entry → shared frame],
    panel(
      title: [PROCESS P3],
      fill: c-proc,
      sc: o-blue,
      title-sc: o-blue,
      pad: 4pt,
      size: 8.2pt,
    )[page table entry → shared frame],
    farr(),
    strip(
      (
        (
          label: "shared library",
          sub: "printf, malloc, …",
          w: 1,
          fill: c-share,
          sc: o-green,
        ),
      ),
      h: 42pt,
    ),
  )
]

Use @tab-dyncompare to distinguish what each technique defers.

#dtable(
  caption: [Dynamic loading versus dynamic linking — the distinction objective questions return to every year.],
  columns: (0.9fr, 1.45fr, 1.45fr),
  header: ("Aspect", "Dynamic loading", "Dynamic linking"),
  rows: (
    (
      [What is deferred],
      [Loading a routine into memory until the routine is called],
      [Linking library routines into the program image until execution time],
    ),
    (
      [Mechanism],
      [Program checks whether the routine is present; if not, a relocatable linking loader loads it and updates address tables],
      [A *stub* per library reference locates/loads the routine, replaces itself with the routine's address, then executes it],
    ),
    (
      [OS support],
      [*None required* — implemented by program design (OS may provide library routines)],
      [Generally *requires OS help* when processes are protected: check the routine is in memory, add it, share the code],
    ),
    (
      [Main benefit],
      [Unused routines never loaded; smaller resident footprint (useful for large, rarely used code such as error handlers)],
      [One copy of library code shared by all processes (saves disk and memory); library updates easier with versioning],
    ),
  ),
  lbl: "tab-dyncompare",
)

#keypoint[
  *Loading is about entering memory; linking is about resolving references.* Dynamic loading asks "must this routine be in memory yet?" and needs no OS support. Dynamic linking asks "when is this library call bound to its routine?" and uses stubs; shared libraries need OS support once processes are protected.
]

#pitfall[
  *Three confusions about binding and registers.* (1) The base (relocation) register is *added*; the limit register is *compared* and is a *size*, so the test is `A < limit`, never `A < base + limit`. (2) A user program never sees physical addresses; under execution-time binding logical and physical addresses differ, while under compile/load-time binding they are the same numbers. (3) Dynamic loading needs no special OS support; dynamic linking / shared libraries generally do.
]

#source-note[Sources: Silberschatz 9e §8.1 pp. 351–358 (Figures 8.1–8.4; dynamic loading and linking pp. 357–358) · Lecture 06 slides 4–14.]

// =============================================================================
== 8.2 Swapping

What if the processes that want to run need more memory than the machine has?
The first and coarsest answer is *swapping*: temporarily move an entire process
out of main memory to a *backing store* on disk, and later bring it back to
continue execution. Swapping lets the total address space of all processes
exceed the real physical memory and increases the *degree of multiprogramming* —
the number of processes kept in memory and ready to run.

The backing store is commonly a fast disk. It must be large enough to hold
copies of the memory images of all users, and it must provide *direct access* to
those images so a process can be written out and read back page by page or as a
whole.

=== 8.2.1 Standard swapping

*Standard swapping* moves *whole processes* between main memory and the backing
store. The system keeps a ready queue of all ready-to-run processes, whether
their memory image is currently in memory or on the backing store. When the CPU
scheduler selects a process, the dispatcher checks whether it is in memory. If
it is not, and there is no free memory region, the dispatcher swaps out a process
currently in memory and swaps in the desired process; it then reloads the
registers and transfers control to the selected process. In priority-based
scheduling a variant called *roll out, roll in* swaps out a lower-priority
process so a higher-priority process can be loaded and executed.

Follow the two images in @fig-swap: P1 leaves RAM and P4 enters it.

#fig(
  caption: [Standard swapping (after Figure 8.5). Left: whole process images move between main memory and a backing store on disk. Right: the dispatcher's procedure when the selected process is not in memory. Read the steps from top to bottom.],
  lbl: "fig-swap",
)[
  #grid(
    columns: (1fr, 1.15fr),
    column-gutter: 12pt,
    [
      #align(center)[#dtitle[MAIN MEMORY]]
      #strip((
        (label: "OS", fill: c-os),
        (label: "P1", fill: c-new),
        (label: "P2", fill: c-proc),
      ))
      #align(center)[#dtxt[P1 ↓ swap out #h(12pt) P4 ↑ swap in]]
      #strip(((label: "P3", fill: c-proc), (label: "P4", fill: c-share)))
      #align(center)[#dtitle[BACKING STORE]]
      #v(5pt)
      #panel(
        fill: c-soft,
        sc: o-rule,
        pad: 5pt,
        size: 8.2pt,
      )[Whole processes move; P4 takes P1's freed space. A swapped-out process need not return to the same addresses if binding is execution-time (dynamic relocation); compile- or load-time absolute code must return to its original addresses.]
    ],
    [
      #let pstep(n, text) = grid(
        columns: (auto, 1fr),
        column-gutter: 6pt,
        align: (top, top),
        stepnum(n, fill: o-blue, d: 14pt), text,
      )
      #panel(
        title: [WHAT THE DISPATCHER DOES],
        fill: white,
        sc: o-blue,
        pad: 7pt,
        size: 8.3pt,
      )[
        #pstep(1)[CPU scheduler selects a process from the ready queue.]
        #v(3pt)
        #pstep(
          2,
        )[Is its memory image already in memory? If yes, skip to step 5.]
        #v(3pt)
        #pstep(
          3,
        )[If there is no room, choose a resident process and *swap it out* (roll out).]
        #v(3pt)
        #pstep(
          4,
        )[*Swap in* the selected process from the backing store into the free region (roll in).]
        #v(3pt)
        #pstep(5)[Reload the process's registers and transfer control to it.]
      ]
    ],
  )
]

The context-switch time in a swapping system is high. The major part is *transfer
time*, and total transfer time is directly proportional to the amount of memory
swapped:

$
  "transfer time" = ("amount of memory swapped") / ("transfer rate of backing store") .
$

If the next process is on disk and there is no room for it, the dispatcher
must make room before bringing it in. In the two-transfer case below, the
swapping component of the context switch is the sum of both transfers.

When both transfers are needed, add their times as in @fig-swaptime.

#fig(
  caption: [Transfer time for the textbook's example. A 100 MB process on a 50 MB/s backing store takes 2 s (2,000 ms) to swap out and another 2 s to swap in a same-size process: 4,000 ms (4 s) of swapping in one context switch. A maximum-size 3 GB process on a 4 GB machine (1 GB resident OS) takes 60 s each way — 120 s round trip. The two rows are not drawn to the same time scale.],
  lbl: "fig-swaptime",
)[
  #let tbar(label, left-text, right-text, total-text) = grid(
    columns: (1.25fr, 1fr, 1fr, 1fr),
    column-gutter: 5pt,
    align: horizon,
    panel(fill: c-soft, sc: o-rule, pad: 4pt, size: 8.2pt)[#label],
    strip((label: left-text, w: 1, fill: c-new, sc: o-rust), h: 26pt),
    strip((label: right-text, w: 1, fill: c-proc, sc: o-blue), h: 26pt),
    text(font: "DejaVu Sans", size: 8.2pt)[#total-text],
  )
  #grid(
    columns: (1.25fr, 1fr, 1fr, 1fr),
    gutter: 5pt,
    align: center,
    dtitle[IMAGE AND RATE], dtitle[SWAP-OUT], dtitle[SWAP-IN], dtitle[TOTAL],
  )
  #v(3pt)
  #tbar([100 MB @ 50 MB/s], [2,000 ms], [2,000 ms], [total *4,000 ms* = 4 s])
  #v(5pt)
  #tbar([3 GB @ 50 MB/s], [60 s], [60 s], [total *120 s* = 2 min])
  #v(5pt)
  #block(
    width: 100%,
    fill: o-blue-soft,
    stroke: 0.7pt + o-blue,
    radius: 3pt,
    inset: (x: 7pt, y: 5pt),
  )[
    #align(center)[
      #dtxt(
        size: 8.6pt,
      )[*Swapping time can be reduced by swapping only the memory actually in use.* System calls #mono("request_memory()") and #mono("release_memory()") let a process inform the OS how much memory it really needs, instead of always swapping its maximum possible size.]
    ]
  ]
]

#example(title: "Swap-time arithmetic")[
  *One-way transfer time = process size ÷ transfer rate.*
  - 100 MB at 50 MB/s: $100 slash 50 = 2$ s $= 2000$ ms each way; swap out + swap in $= 4000$ ms.
  - 3 GB at 50 MB/s: $3000 slash 50 = 60$ s each way; round trip $= 120$ s.
  - *Check yourself:* an 80 MB process at 40 MB/s takes $80 slash 40 = 2$ s out; swapping out an 80 MB process and swapping in an equal-size one costs $2 + 2 = 4$ s total. A 200 MB process at 40 MB/s takes $200 slash 40 = 5$ s each way, 10 s round trip.

  The lesson is to swap only what is actually used, not the process's maximum possible size. The extracted 9e text's "200 milliseconds" is a typographical error: the arithmetic and Lecture 06 slide 18 both give 2,000 ms one way and 4,000 ms round trip.
]

Swapping is constrained by more than transfer time. A process being swapped out
must be completely idle — and *pending I/O* breaks that requirement. A process may
be waiting for an I/O operation whose buffer lies in its user memory. If the I/O
is asynchronous and the process is swapped out, the device controller may later
write into the physical frame that has since been given to another process. Two
solutions exist:

- *Never swap a process with pending I/O.* Keep it in memory until the transfer finishes (latch the job in memory).
- *Route I/O through operating-system buffers.* Perform the device transfer into kernel space, then copy the data between the OS buffer and process memory only when the process is swapped back in. This *double buffering* adds copying overhead.

@fig-pendingio shows why the danger persists even when the process is waiting.

#fig(
  caption: [The pending-I/O hazard and its two fixes. Top: asynchronous I/O writes into a process's buffer; if the process is swapped out and its frame reused, the completed transfer corrupts the new owner. Bottom: either delay the swap until I/O finishes, or perform DMA into an OS kernel buffer and copy later (double buffering).],
  lbl: "fig-pendingio",
)[
  #grid(
    columns: (1fr, auto, 1fr, auto, 1fr),
    column-gutter: 4pt,
    align: horizon,
    panel(
      title: [1 · ASYNC I/O STARTS],
      fill: c-proc,
      sc: o-blue,
      title-sc: o-blue,
      pad: 5pt,
      size: 8.2pt,
    )[P waits for a disk read into its buffer at physical frame 3],
    farr(),
    panel(
      title: [2 · P IS SWAPPED OUT],
      fill: c-new,
      sc: o-rust,
      title-sc: o-rust,
      pad: 5pt,
      size: 8.2pt,
    )[frame 3 is reassigned to process Q],
    farr(),
    panel(
      title: [3 · I/O COMPLETES],
      fill: white,
      sc: o-rust,
      title-sc: o-rust,
      pad: 5pt,
      size: 8.2pt,
    )[device writes into frame 3 — now Q's memory is corrupted],
  )
  #v(6pt)
  #grid(
    columns: (1fr, 1fr),
    column-gutter: 8pt,
    panel(
      title: [FIX A · LATCH THE JOB],
      fill: o-green-soft,
      sc: o-green,
      title-sc: o-green,
      pad: 5pt,
      size: 8.2pt,
    )[Never swap a process that has pending I/O; wait until its transfer completes before swapping it out.],
    panel(
      title: [FIX B · DOUBLE BUFFERING],
      fill: o-green-soft,
      sc: o-green,
      title-sc: o-green,
      pad: 5pt,
      size: 8.2pt,
    )[Do I/O only into OS kernel buffers; when P is swapped in, copy from the kernel buffer into P's memory. Correct, but adds a copy.],
  )
]

Routine whole-process swapping is uncommon because transfers are expensive. Modified
versions appear on many systems, including UNIX, Linux and Windows. In one common
variation swapping is normally disabled and starts only when the amount of free
memory falls below a threshold; it stops again when free memory rises. Another
variation swaps *portions* of processes rather than whole processes, reducing
transfer time. These modified forms work together with virtual memory
(Chapter 9).

=== 8.2.2 Swapping on mobile systems

The textbook's mobile examples avoid standard whole-process swapping. They
use flash storage, where space is
tight; flash also tolerates only a limited number of writes before becoming
unreliable, and throughput between main memory and flash is poor. Instead they
use different strategies when free memory runs low.

@tab-mobile summarizes the memory-pressure responses described in §8.2.2.

#dtable(
  caption: [Memory pressure on mobile systems: neither iOS nor Android swaps whole processes, but both still support paging (§8.5).],
  columns: (0.75fr, 1.35fr, 1.55fr),
  header: ("System", "iOS", "Android"),
  rows: (
    (
      [Standard whole-process swapping?],
      [Not used in the textbook's account],
      [Not used in the textbook's account],
    ),
    (
      [When memory is low],
      [Asks applications to *voluntarily relinquish* allocated memory],
      [May *terminate* a process when insufficient free memory is available],
    ),
    (
      [Read-only data / code],
      [Removed from the system; reloaded from flash later if needed],
      [Similar reclaim strategy; app state can be saved before termination],
    ),
    (
      [Modified data],
      [Cannot simply be discarded and reloaded from the original image],
      [Application state can be saved so the app can restart quickly],
    ),
    (
      [If an app co-operates poorly],
      [Application that fails to free enough memory may be *terminated* by the OS],
      [Process may be terminated after state is saved],
    ),
    ([Paging], [Supported], [Supported]),
  ),
  lbl: "tab-mobile",
)

Because of these restrictions, mobile developers must allocate and release memory
carefully so applications neither use too much memory nor suffer from memory
leaks.

#pitfall[
  *Swapping facts that trip objective questions.* (1) 100 MB at 50 MB/s is *2,000 ms* one way and *4,000 ms* round trip — not 200 ms. (2) Transfer time is directly proportional to the amount of memory swapped. (3) A process with pending asynchronous I/O must not be swapped unless I/O goes through OS buffers. (4) Operating systems can reduce transfer cost by swapping smaller units or swapping only under pressure. (5) Mobile systems do *not* swap whole processes, although they do support paging. (6) Swapping moves whole processes between memory and a backing store; paging (§8.5) is a finer-grained mechanism.
]

#source-note[Sources: Silberschatz 9e §8.2 pp. 358–360 (Figure 8.5; §8.2.1–8.2.2) · Lecture 06 slides 15–19 (deck labels 8.15–8.19: swapping 8.15, schematic 8.16, transfer time 8.17, context switch time 8.18, constraints and mobile 8.19; slide 27 adds the I/O constraints on compaction) · Lab 5 — Memory Management p. 3 (swapping handout).]

// =============================================================================
== 8.3 Contiguous Memory Allocation

The simplest placement rule is: give each process *one consecutive slice* of
physical memory. Main memory must hold both the resident operating system and the
user processes. Under *contiguous memory allocation*, each process is contained in
a single section of memory that is contiguous with the section holding the next
process. Memory is usually divided into two partitions: one for the resident OS
and one for user processes. The OS is usually placed in *low* memory (with the
interrupt vector), and user processes in *high* memory; the opposite arrangement
is similar.

Contiguous allocation is easy to picture — and its weakness is equally easy to
picture: a process needs a *single hole big enough to hold it*, like a bus that
needs one continuous parking space rather than several gaps.

=== 8.3.1 Memory protection

Protection combines the two ideas from §8.1: a *relocation register* and a *limit
register* (Figure 8.6 in the textbook). The relocation register holds the smallest
physical address of the process; the limit register holds the *range of logical
addresses* — its size. Every logical address must be less than the limit register;
the MMU then adds the relocation register dynamically and sends the result to
memory:

$
  "logical address" < "limit register" quad ==> quad "physical address" = "logical address" + "relocation register" .
$

For example, relocation = 100,040 and limit = 74,600. The legal logical addresses
are 0 … 74,599; the legal physical addresses are 100,040 … 174,639. When the CPU
scheduler selects a process, the dispatcher loads the relocation and limit
registers with that process's values as part of the context switch. Because every
address generated by the CPU is checked against these registers, the OS and other
users' programs and data are protected from modification by the running process.
The relocation-register scheme also lets the OS size change dynamically: rarely
used OS code and buffer space (for example, a device driver that is seldom used)
can be *transient*, coming and going as needed.

Read the base as the left boundary and the limit as a length in @fig-contig-protect.

#fig(
  caption: [Contiguous allocation with relocation and limit registers (after Figure 8.6). The OS sits in low memory; the process occupies one contiguous block from relocation = 100,040 for limit = 74,600 bytes. Every logical address `A` is checked against the limit *before* the relocation value is added. Legal physical range: 100,040 … 174,639.],
  lbl: "fig-contig-protect",
)[
  #grid(
    columns: (1fr, 1.15fr),
    column-gutter: 12pt,
    [
      #align(center)[#dtitle[PHYSICAL MEMORY]]
      #v(3pt)
      #strip(
        (
          (
            label: "OS + resident data",
            sub: "low memory: 0 … 100,039",
            w: 1000,
            fill: c-os,
            sc: o-muted,
            size: 8.2pt,
          ),
          (
            label: "process block",
            sub: "100,040 … 174,639 (74,600 bytes)",
            w: 746,
            fill: c-proc,
            sc: o-blue,
            size: 8.2pt,
          ),
          (
            label: "other memory",
            w: 380,
            fill: white,
            sc: o-muted,
            dashed: true,
            size: 8.2pt,
          ),
        ),
        h: 46pt,
      )
      #v(2pt)
      #grid(
        columns: (1000fr, 746fr, 380fr),
        column-gutter: 2pt,
        [#align(left)[#text(
          font: "DejaVu Sans Mono",
          size: 7.6pt,
          fill: o-muted,
        )[0]]],
        [#align(center)[#text(
          font: "DejaVu Sans Mono",
          size: 7.8pt,
          fill: o-blue,
        )[100,040]]],
        [#align(right)[#text(
          font: "DejaVu Sans Mono",
          size: 7.8pt,
          fill: o-muted,
        )[174,639]]],
      )
      #v(4pt)
      #dtxt(
        size: 8.2pt,
      )[The interrupt vector lives in low memory with the OS; user processes occupy the high-memory partition.]
    ],
    [
      #grid(
        columns: (1fr, 1fr),
        column-gutter: 6pt,
        reg("relocation register", "100,040", sc: o-blue),
        reg("limit register", "74,600", sc: o-rust, fill: c-new),
      )
      #v(5pt)
      #panel(
        title: [TRANSLATION RULE],
        fill: c-soft,
        sc: o-rule,
        pad: 6pt,
        size: 8.3pt,
      )[
        *1.* Check `A < limit`: is `A < 74,600`? If no → *trap*.
        #v(2pt)
        *2.* If yes → physical = `A` + relocation.
        #v(3pt)
        `A = 0` → 100,040 \
        `A = 74,599` → 174,639 (last legal byte) \
        `A = 74,600` → trap to the OS
      ]
    ],
  )
]

#keypoint[
  Every access in user mode takes the same two-step path: *compare* with the limit (a size), then *add* the relocation (a base). The dispatcher changes both registers when it switches processes, so the same logical address in another process translates to a different physical address.
]

=== 8.3.2 Memory allocation

The earliest multipartition scheme divided memory into several *fixed-sized
partitions*, each holding exactly one process. The degree of multiprogramming was
limited by the number of partitions, and the scheme is no longer in use. The
*variable-partition* scheme generalizes it and leads to the allocation algorithms
used in practice. Here the OS keeps a table of which parts of memory are free and
which are occupied, and processes are placed in *holes* — blocks of available
memory.

@tab-fixedvar compares the two ways of dividing the user partition.

#dtable(
  caption: [Fixed partitions versus variable partitions. Variable partitions size each allocation to the process, so leftover space becomes reusable holes.],
  columns: (0.85fr, 1.3fr, 1.25fr, 1.05fr),
  header: (
    "Scheme",
    "How memory is divided",
    "Multiprogramming limit",
    "Fragmentation",
  ),
  rows: (
    (
      [*Fixed partitions*],
      [Memory is divided in advance into several fixed partitions, each holding exactly one process (IBM OS/360 MFT).],
      [Limited by the *number of partitions* — a small process still occupies a whole partition.],
      [Internal fragmentation: space left over inside a partition is wasted; a large process may not fit any partition.],
    ),
    (
      [*Variable partitions*],
      [Partition size is chosen to fit each process; processes come and go, leaving holes of various sizes that are split and merged (MVT).],
      [Limited only by total available memory and hole sizes.],
      [External fragmentation: total free space may suffice but be scattered in holes too small for the next process.],
    ),
  ),
  lbl: "tab-fixedvar",
)

The variable-partition life cycle is simple but worth tracing carefully:

- Initially all memory is one large available block — a single *hole*.
- When a process arrives from the input queue, it is allocated space from a hole large enough for it. If the hole is too large, it is *split* into two parts: one allocated to the process, the other returned to the set of holes.
- When a process terminates, it releases its block, which is returned to the set of holes. If the new hole is adjacent to other holes, they are *merged* into one larger hole; the OS then checks whether waiting processes can now be satisfied.
- If no hole is large enough for the next process, the OS can wait until a large enough block becomes available, or *skip down the input queue* to see whether a smaller process can be satisfied.

The *dynamic storage-allocation problem* asks how to satisfy a request of size
$n$ from a list of free holes. Three strategies are commonly used — they differ
only in *which* adequate hole they pick.

@tab-strategies separates selection rules from their search and placement costs.

#dtable(
  caption: [The three dynamic storage-allocation strategies (book §8.3.2). First-fit and best-fit are better than worst-fit in both speed and storage utilization; first-fit is generally faster, and neither first-fit nor best-fit is clearly better in utilization.],
  columns: (0.72fr, 1.35fr, 1.15fr, 1.15fr),
  header: ("Strategy", "Rule", "Leftover hole", "Strength / weakness"),
  rows: (
    (
      [*First-fit*],
      [Allocate the *first* hole that is big enough. Search may start at the beginning of the list or where the previous first-fit search ended; it stops as soon as a fitting hole is found.],
      [Whatever remains in that hole.],
      [*Fast*: often stops early; tends to fill low-address holes first. Utilization is comparable to best-fit.],
    ),
    (
      [*Best-fit*],
      [Allocate the *smallest* hole that is big enough. The entire list must be searched unless it is kept ordered by size.],
      [The *smallest* leftover — often too small to be useful later.],
      [Good utilization, but slow search and it creates many tiny unusable holes.],
    ),
    (
      [*Worst-fit*],
      [Allocate the *largest* hole. The entire list must be searched unless it is sorted by size.],
      [The *largest* leftover, which may still be useful.],
      [Worse in speed and storage utilization than first-fit and best-fit, because it destroys large holes.],
    ),
  ),
  lbl: "tab-strategies",
)

#example(title: "First-fit, best-fit and worst-fit on a five-hole memory")[
  Five holes lie in address order (all sizes in KB): *H0 = 120, H1 = 450, H2 = 180, H3 = 250, H4 = 520* — total free *1,520 KB*. Four requests arrive in order: *P1 = 180, P2 = 360, P3 = 95, P4 = 410* (total 1,045 KB). A request placed in a larger hole goes at the low-address end and leaves the remainder as a free hole; if two holes tie, the lower address wins.

  Work through each policy one request at a time. The chosen hole and leftover are recorded in @tab-fit-trace, and the resulting hole-by-hole memory maps are drawn in @fig-fit-maps.
  - *First-fit:* P1 → H1 (450 − 180 = 270 left); P2 → H4 (520 − 360 = 160 left); P3 → H0 (120 − 95 = 25 left); P4 (410) finds no hole ≥ 410 → *waits*. Total free is still 885 KB, but the largest hole is 270 KB.
  - *Best-fit:* P1 → H2 (180 exact, 0 left); P2 → H1 (450 − 360 = 90 left); P3 → H0 (120 − 95 = 25 left); P4 → H4 (520 − 410 = 110 left). *All four requests are placed*; 475 KB remains in holes of 25, 90, 250 and 110 KB.
  - *Worst-fit:* P1 → H4 (520 − 180 = 340 left); P2 → H1 (450 − 360 = 90 left); P3 → H4's remainder (340 − 95 = 245 left); P4 finds largest hole 250 < 410 → *waits*. Total free is 885 KB, largest hole 250 KB.

  The surprise is the punchline: *all four requests total 1,045 KB and the memory has 1,520 KB free*, yet first-fit and worst-fit leave P4 waiting because free memory is fragmented.
]

#dtable(
  caption: [Step-by-step trace for the five-hole example. Each cell names the chosen hole (original size), an arrow, and the leftover size. A dash means the request waits while later requests are still tried.],
  columns: (0.68fr, 1.05fr, 1.05fr, 1.03fr, 1.0fr, 1.15fr),
  header: (
    "Policy",
    "P1 = 180 KB",
    "P2 = 360 KB",
    "P3 = 95 KB",
    "P4 = 410 KB",
    "Free after",
  ),
  rows: (
    (
      [*First-fit*],
      [H1 (450) \ → 270 left],
      [H4 (520) \ → 160 left],
      [H0 (120) \ → 25 left],
      [— *waits* \ largest 270],
      [885 KB \ largest hole 270],
    ),
    (
      [*Best-fit*],
      [H2 (180) \ → 0 left (exact)],
      [H1 (450) \ → 90 left],
      [H0 (120) \ → 25 left],
      [H4 (520) \ → 110 left],
      [475 KB \ largest hole 250 \ (H3 untouched)],
    ),
    (
      [*Worst-fit*],
      [H4 (520) \ → 340 left],
      [H1 (450) \ → 90 left],
      [H4 rem. (340) \ → 245 left],
      [— *waits* \ largest 250],
      [885 KB \ largest hole 250],
    ),
  ),
  lbl: "tab-fit-trace",
)

#fig(
  caption: [Initial holes and the outcome under each policy. Orange shows placed requests; dashed cells show the remaining free KB. First-fit and worst-fit both leave 885 KB free, but neither leaves a 410 KB hole.],
  lbl: "fig-fit-maps",
)[
  #let hscale = 520
  #let hrow(name, size, segs) = {
    let cols = segs.map(s => s.w * 1fr)
    let sz = int(size)
    grid(
      columns: (42pt, 1fr),
      column-gutter: 5pt,
      align: (right + horizon, left),
      text(
        font: "DejaVu Sans",
        size: 7.8pt,
        weight: "bold",
        fill: o-blue,
      )[#name #h(2pt) #text(fill: o-muted, weight: "regular")[#size]],
      block(width: sz / hscale * 100%)[
        #grid(
          columns: cols,
          gutter: 1.5pt,
          ..segs.map(s => block(
            width: 100%,
            height: 16pt,
            fill: s.at("fill", default: white),
            stroke: if s.at("dashed", default: false) {
              (paint: o-muted, thickness: 0.65pt, dash: "dashed")
            } else {
              0.65pt + s.at("sc", default: o-muted)
            },
            radius: 2pt,
            inset: (x: 1pt, y: 1pt),
          )[
            #align(center + horizon)[#text(
              font: "DejaVu Sans",
              size: 7.6pt,
              weight: "medium",
              fill: s.at("tc", default: o-ink),
            )[#s.label]]
          ])
        )
      ],
    )
  }
  #let free(w) = (label: str(w), w: w, fill: white, sc: o-muted, dashed: true)
  #let newp(label, w) = (label: label, w: w, fill: c-new, sc: o-rust)
  #let pblock(title, rows) = panel(
    title: title,
    fill: white,
    sc: o-rule,
    title-sc: o-blue,
    pad: 5pt,
    size: 8pt,
  )[#rows]
  #dtxt[Original hole sizes (KB): H0 = 120, H1 = 450, H2 = 180, H3 = 250, H4 = 520.]
  #v(4pt)
  #pblock(
    "FIRST-FIT — P4 (410 KB) WAITS; 885 KB FREE IN HOLES 25, 270, 180, 250, 160",
    [
      #hrow("H0", "120", (newp("P3 95", 95), free(25)))
      #v(1.5pt)
      #hrow("H1", "450", (newp("P1 180", 180), free(270)))
      #v(1.5pt)
      #hrow("H2", "180", (free(180),))
      #v(1.5pt)
      #hrow("H3", "250", (free(250),))
      #v(1.5pt)
      #hrow("H4", "520", (newp("P2 360", 360), free(160)))
    ],
  )
  #v(5pt)
  #pblock(
    "BEST-FIT — ALL FOUR PLACED; 475 KB FREE IN HOLES 25, 90, 0, 250, 110",
    [
      #hrow("H0", "120", (newp("P3 95", 95), free(25)))
      #v(1.5pt)
      #hrow("H1", "450", (newp("P2 360", 360), free(90)))
      #v(1.5pt)
      #hrow("H2", "180", (newp("P1 180", 180),))
      #v(1.5pt)
      #hrow("H3", "250", (free(250),))
      #v(1.5pt)
      #hrow("H4", "520", (newp("P4 410", 410), free(110)))
    ],
  )
  #v(5pt)
  #pblock(
    "WORST-FIT — P4 (410 KB) WAITS; 885 KB FREE IN HOLES 120, 90, 180, 250, 245",
    [
      #hrow("H0", "120", (free(120),))
      #v(1.5pt)
      #hrow("H1", "450", (newp("P2 360", 360), free(90)))
      #v(1.5pt)
      #hrow("H2", "180", (free(180),))
      #v(1.5pt)
      #hrow("H3", "250", (free(250),))
      #v(1.5pt)
      #hrow("H4", "520", (newp("P1 180", 180), newp("P3 95", 95), free(245)))
    ],
  )
]

=== 8.3.3 Fragmentation

Both first-fit and best-fit suffer from *external fragmentation*: as processes are
loaded and removed, free memory is broken into many small pieces. External
fragmentation exists when there is *enough total* memory to satisfy a request but
the available space is *not contiguous*. In the worst case a free block sits
between every two processes; if all those pieces were one large block, several
more processes could run. Which end of a free block is allocated, and which
policy is used, can affect how much fragmentation occurs — but no allocation
algorithm removes it.

The textbook's *50-percent rule* is a statistical rule of thumb for first-fit:
about $0.5N$ blocks are lost to fragmentation for every $N$ allocated blocks.
That is about one-third of the combined block count, $0.5N / (N + 0.5N)$.
The textbook describes roughly one-third of memory as potentially unusable;
treat this as an estimate, not an exact byte fraction for unequal-sized holes.

*Compaction* is the direct remedy: shuffle the contents of memory to place all
free memory together in one large block. It is possible only if relocation is
dynamic and done at execution time — moving a process means copying its bytes and
then changing its base register to the new base address. Compaction is expensive
(it copies memory); it cannot help code bound at compile or load time; and it
conflicts with I/O, so a job must either be latched in memory while involved in
I/O or I/O must go only into OS buffers.

In @fig-compaction, track the free space and the two base registers that change.

#fig(
  caption: [External fragmentation and compaction. Before: 100 KB of memory with 43 KB free in three gaps (5 + 10 + 28 KB), yet a 35 KB request D cannot fit because no single hole is large enough. After compaction: the same processes are packed together into one 43 KB free block, D fits, and the base registers of moved processes change accordingly (B: 35 → 30, C: 60 → 45). Compaction needs execution-time dynamic relocation.],
  lbl: "fig-compaction",
)[
  #align(center)[#dtitle[BEFORE COMPACTION — 43 KB FREE, BUT NO HOLE ≥ 35 KB]]
  #v(3pt)
  #strip(
    (
      (label: "OS", sub: "10 KB", w: 10, fill: c-os, sc: o-muted),
      (label: "A", sub: "20 KB", w: 20, fill: c-proc, sc: o-blue),
      (
        label: "free 5",
        w: 5,
        fill: white,
        sc: o-muted,
        dashed: true,
        size: 7.8pt,
      ),
      (label: "B", sub: "15 KB", w: 15, fill: c-proc, sc: o-blue),
      (
        label: "free 10",
        w: 10,
        fill: white,
        sc: o-muted,
        dashed: true,
        size: 7.8pt,
      ),
      (label: "C", sub: "12 KB", w: 12, fill: c-proc, sc: o-blue),
      (label: "free 28", w: 28, fill: white, sc: o-muted, dashed: true),
    ),
    h: 38pt,
  )
  #v(2pt)
  #grid(
    columns: (10fr, 20fr, 5fr, 15fr, 10fr, 12fr, 28fr),
    column-gutter: 2pt,
    [#align(left)[#text(size: 7.6pt, font: "DejaVu Sans", fill: o-muted)[0]]],
    [],
    [],
    [#align(center)[#text(
      size: 7.6pt,
      font: "DejaVu Sans",
      fill: o-muted,
    )[35]]],
    [],
    [#align(center)[#text(
      size: 7.6pt,
      font: "DejaVu Sans",
      fill: o-muted,
    )[60]]],
    [#align(right)[#text(
      size: 7.6pt,
      font: "DejaVu Sans",
      fill: o-muted,
    )[100 KB]]],
  )
  #v(3pt)
  #panel(
    fill: c-new,
    sc: o-rust,
    pad: 4pt,
    size: 8.2pt,
  )[D (35 KB) waits. Base registers: B = 35, C = 60.]
  #v(6pt)
  #align(center)[#dtitle(
    fill: o-green,
  )[AFTER COMPACTION — ONE 43 KB HOLE; D FITS]]
  #v(3pt)
  #strip(
    (
      (label: "OS", sub: "10 KB", w: 10, fill: c-os, sc: o-muted),
      (label: "A", sub: "20 KB", w: 20, fill: c-proc, sc: o-blue),
      (label: "B", sub: "15 KB", w: 15, fill: c-proc, sc: o-blue),
      (label: "C", sub: "12 KB", w: 12, fill: c-proc, sc: o-blue),
      (label: "D", sub: "35 KB", w: 35, fill: c-new, sc: o-rust),
      (label: "free 8", w: 8, fill: white, sc: o-muted, dashed: true),
    ),
    h: 38pt,
  )
  #v(2pt)
  #grid(
    columns: (10fr, 20fr, 15fr, 12fr, 35fr, 8fr),
    column-gutter: 2pt,
    [#align(left)[#text(size: 7.6pt, font: "DejaVu Sans", fill: o-muted)[0]]],
    [],
    [#align(center)[#text(
      size: 7.6pt,
      font: "DejaVu Sans",
      fill: o-muted,
    )[30]]],
    [#align(center)[#text(
      size: 7.6pt,
      font: "DejaVu Sans",
      fill: o-muted,
    )[45]]],
    [#align(center)[#text(
      size: 7.6pt,
      font: "DejaVu Sans",
      fill: o-muted,
    )[57]]],
    [#align(right)[#text(
      size: 7.6pt,
      font: "DejaVu Sans",
      fill: o-muted,
    )[100 KB]]],
  )
  #v(3pt)
  #panel(
    fill: o-green-soft,
    sc: o-green,
    pad: 4pt,
    size: 8.2pt,
  )[Moved processes get new bases: B = 30, C = 45; D starts at 57 and leaves 8 KB free.]
]

*Internal fragmentation* is different: a fixed-size block is allocated, and the
memory given to a process is slightly *larger* than the memory requested. The
difference is unused memory *internal* to the partition, so it cannot be given to
another process. Suppose a hole is 18,464 bytes and the request is 18,462 bytes.
Splitting off a 2-byte hole may cost more in bookkeeping than it saves. Giving
the process the whole hole avoids tracking it, at the cost of 2 bytes of
internal fragmentation. Paging deliberately allocates whole frames: this
eliminates external fragmentation, but can waste space in the last frame.

In @fig-internal, the orange bytes already belong to an allocation.

#fig(
  caption: [Internal fragmentation in a fixed partition (left) and in the last frame of a paged allocation (right).],
  lbl: "fig-internal",
)[
  #grid(
    columns: (1fr, 1fr),
    column-gutter: 12pt,
    [
      #align(center)[#dtitle[FIXED PARTITION]]
      #v(3pt)
      #strip(
        (
          (label: "process uses 26 KB", w: 26, fill: c-proc, sc: o-blue),
          (label: "4 KB", w: 4, fill: c-new, sc: o-rust, size: 8pt),
        ),
        h: 36pt,
      )
      #v(3pt)
      #panel(
        fill: c-soft,
        sc: o-rule,
        pad: 5pt,
        size: 8.2pt,
      )[The process was given a 30 KB partition but needs only 26 KB. The 4 KB gap is *inside* the allocation.]
    ],
    [
      #align(center)[#dtitle[PAGING — LAST FRAME ONLY]]
      #v(3pt)
      #strip(
        (
          (label: "used 1,086", w: 1086, fill: c-proc, sc: o-blue, size: 7.8pt),
          (label: "waste 962", w: 962, fill: c-new, sc: o-rust, size: 7.8pt),
        ),
        h: 36pt,
      )
      #v(3pt)
      #panel(
        fill: c-soft,
        sc: o-rule,
        pad: 5pt,
        size: 8.2pt,
      )[A 72,766-byte process needs $ceil(72766 \/ 2048) = 36$ frames: 35 full frames and a last frame with 1,086 bytes used and $2048 - 1086 = 962$ bytes wasted.]
    ],
  )
  #v(5pt)
  #panel(
    fill: o-blue-soft,
    sc: o-blue,
    pad: 5pt,
    size: 8.3pt,
  )[*Worst case:* a process of $n$ pages plus 1 byte needs $n + 1$ frames, so up to *one frame − 1 byte* is wasted. *Average:* about half a frame. Smaller frames reduce internal waste but require more page-table entries.]
]

#example(title: "Internal fragmentation arithmetic")[
  - A fixed 30 KB partition holds a 26 KB process → internal waste $= 30 - 26 = 4$ KB.
  - A paging system uses 2,048-byte pages. A process of 72,766 bytes needs $floor(72766 \/ 2048) = 35$ full pages plus $72766 - 35 times 2048 = 1086$ bytes on page 35, so it occupies 36 frames. Internal fragmentation $= 2048 - 1086 = 962$ bytes.
  - *Worst case:* $2048 - 1 = 2047$ bytes wasted (last page has 1 byte). *Average:* about half a frame, roughly 1,024 bytes.
]

When identifying waste, first ask where the wasted bytes sit (@tab-fragcompare).

#dtable(
  caption: [External versus internal fragmentation — where the wasted space sits and which schemes suffer from it.],
  columns: (0.8fr, 1.35fr, 1.35fr),
  header: ("", "External fragmentation", "Internal fragmentation"),
  rows: (
    (
      [Where is the waste?],
      [*Between* allocated blocks: free memory is split into non-adjacent holes],
      [*Inside* an allocated block: the block is larger than the request],
    ),
    (
      [Why does it happen?],
      [Variable-size allocations are created and released, leaving scattered holes],
      [Allocation is rounded up to a fixed partition or frame size],
    ),
    (
      [Symptom],
      [Enough total free memory exists, but no single hole is large enough],
      [The process cannot use the extra bytes, and no other process can use them either],
    ),
    (
      [Schemes affected],
      [Contiguous allocation (variable partitions), segmentation],
      [Fixed partitions, paging (last frame only), segmentation? no — segments fit contents exactly],
    ),
    (
      [Remedy / note],
      [Compaction (execution-time relocation only) or paging; the 50-percent rule predicts about one-third of memory may be unusable],
      [Use smaller fixed blocks/frames (but more page-table entries); paging wastes at most one frame − 1 byte],
    ),
  ),
  lbl: "tab-fragcompare",
)

#exam-note[
  *Drawing contiguous allocation (Final 2023 Q5a · Final 2024 Q2.2a).* Draw a CPU box emitting a logical address `A`; a comparator box testing `A < limit` against the *limit register*; a `no → trap to OS` branch; and a `yes → add relocation/base register` box leading to the physical address and a memory rectangle. Label *both* registers, show both address spaces (logical 0 … max; physical base … base + max), and do not draw a page table or segment table in this part.
]

#pitfall[
  *Contiguous allocation traps.* (1) First-fit = first hole big enough (fastest); best-fit = smallest adequate hole (smallest leftover); worst-fit = largest hole (largest leftover). (2) External fragmentation = enough *total* free memory but not contiguous; internal fragmentation = waste *inside* an allocation. (3) The 50-percent rule loses $0.5N$ blocks for $N$ allocated, which is *one-third* of memory, not one-half. (4) Compaction requires dynamic relocation at execution time; it cannot fix compile- or load-time bound code. (5) A request can wait even when total free memory is large — in the worked example 885 KB is free and a 410 KB request still waits.
]

#source-note[Sources: Silberschatz 9e §8.3 pp. 360–364 (Figure 8.6; 50-percent rule and compaction pp. 363–364) · Lecture 06 slides 20–27 (deck labels 8.20–8.27: contiguous allocation, dynamic storage allocation, fragmentation and compaction) · Lab 5 — Memory Management pp. 4–6 (first/best/worst-fit handout) · Lab 6 — Memory Management slides 10–19 (allocation policies and fragmentation; worked numbers here are the guide's own, aligned with the Chapter 8 practice bank).]

// =============================================================================
== 8.4 Segmentation

Contiguous allocation forces a whole process into one slice that has no relation
to how the program is organised. *Segmentation* fixes that mismatch by giving the
programmer — and the compiler — a memory view made of *variable-sized segments*:
the main program, each procedure or function, the stack, the global variables,
the heap, the symbol table, and so on. A process's logical address space is thus
a collection of segments with no required ordering between them; each segment has
a name (a *segment number*) and a length that is meaningful to the programmer.

In @fig-seg-view, segment numbers identify logical units; their physical order is different.

#fig(
  caption: [The programmer names separate logical segments; the segment table records where each starts. The list on the right is in physical address order. See @fig-seg-placement for the gaps.],
  lbl: "fig-seg-view",
)[
  #grid(
    columns: (1fr, auto, 1.22fr, auto, 1.1fr),
    column-gutter: 5pt,
    align: horizon,
    [
      #align(center)[#dtitle[PROGRAMMER'S VIEW — LOGICAL]]
      #v(3pt)
      #grid(
        columns: 1,
        gutter: 2pt,
        cellblk([0 · code], fill: c-proc),
        cellblk([1 · library], fill: c-share),
        cellblk([2 · data], fill: c-data),
        cellblk([3 · stack], fill: c-new),
        cellblk([4 · heap], fill: c-tab),
      )
    ],
    farr(label: [(s, d)]),
    [
      #align(center)[#dtitle[SEGMENT TABLE]] \ #v(2pt)
      #grid(
        columns: (24pt, 1fr, 1fr),
        gutter: 2.5pt,
        ..(
          ([*s*], [*limit*], [*base*]),
          ([0], [1,000], [1,400]),
          ([1], [400], [6,300]),
          ([2], [400], [4,300]),
          ([3], [1,100], [3,200]),
          ([4], [1,000], [4,700]),
        )
          .map(r => r.map(c => cellblk(
            c,
            fill: if r == ([0], [1,000], [1,400]) { c-tab } else { white },
            size: 8pt,
            h: 17pt,
          )))
          .flatten()
      )
    ],
    farr(label: [base + d]),
    [
      #align(center)[#dtitle[PHYSICAL MEMORY]] \ #v(2pt)
      #grid(
        columns: 1,
        gutter: 2pt,
        cellblk([0 · starts at 1,400], fill: c-proc),
        cellblk([3 · starts at 3,200], fill: c-new),
        cellblk([2 · starts at 4,300], fill: c-data),
        cellblk([4 · starts at 4,700], fill: c-tab),
        cellblk([1 · starts at 6,300], fill: c-share),
      )
    ],
  )
]

=== 8.4.1 Segment table hardware

The mapping from a two-dimensional logical address `(s, d)` to a
one-dimensional physical address is done by a *segment table*. Each entry holds:

- *base* — the starting physical address of the segment;
- *limit* — the *length* of the segment (so legal offsets are `0 … limit − 1`).

Two registers make the table work. The *segment-table base register (STBR)*
points to the segment table's location in memory. The *segment-table length
register (STLR)* gives the number of segments used by the program — the
*size of the table*, not a base address. A segment number `s` is legal only if
`s < STLR`. Hardware checks that first, then uses `s` as an index into the
segment table, where the offset `d` must satisfy `d < limit`; if both checks pass,
the physical address is `base + d`.

Follow the two independent checks in @fig-seg-hardware.

#fig(
  caption: [Segmentation hardware (after Figure 8.8). Two bounds checks guard the translation: the segment number `s` is compared with `STLR` (the table size), and the offset `d` is compared with the selected entry's `limit`. Either failure traps to the OS. Only after both pass is the base added. `STBR` tells the hardware where the segment table starts.],
  lbl: "fig-seg-hardware",
)[
  #grid(
    columns: (0.8fr, auto, 1.15fr, auto, 1.2fr, auto, 1.15fr, auto, 1.2fr),
    column-gutter: 3.5pt,
    align: horizon,
    node("CPU", [logical \ #mono("(s, d)")], fill: c-proc, sc: o-blue),
    farr(),
    node("s < STLR?", [Check `s` \ *No → trap*], fill: c-new, sc: o-rust),
    farr(label: [yes]),
    node("TABLE", [Entry `s` gives base and limit], fill: c-tab, sc: o-rust),
    farr(),
    node("d < limit?", [Check offset \ *No → trap*], fill: c-new, sc: o-rust),
    farr(label: [yes]),
    node("MEMORY", [Use #mono("base + d")], fill: o-green-soft, sc: o-green),
  )
  #v(5pt)
  #grid(
    columns: (1fr, 1fr, 1fr, 1fr),
    column-gutter: 6pt,
    reg("STBR", "→ table start", sc: o-blue, size: 8.4pt),
    reg("STLR", "5 segments", sc: o-rust, fill: c-new, size: 8.4pt),
    panel(
      title: [SEGMENT TABLE ENTRY],
      fill: c-soft,
      sc: o-rule,
      pad: 4pt,
      size: 7.8pt,
    )[base · limit · protection bits],
    panel(
      title: [CHECK ORDER],
      fill: o-blue-soft,
      sc: o-blue,
      pad: 4pt,
      size: 7.8pt,
    )[segment number first, then offset],
  )
]

=== 8.4.2 Worked example: the textbook segment table

The textbook's example has *STLR = 5*, so the only legal segment numbers are
`0, 1, 2, 3, 4`. The table itself is shown in @tab-seg-table. Notice that
segments can be much larger than many holes around them: segment 3 has 1,100
bytes, while segment 1 and segment 2 have only 400 each.

#dtable(
  caption: [The textbook's segment table (STLR = 5). A reference is legal only when `s < 5` *and* `d < limit`; the physical address is `base + d`.],
  columns: (0.45fr, 0.7fr, 0.7fr, 1.0fr, 1.2fr),
  header: (
    "s",
    "limit",
    "base",
    "legal offset range",
    "example physical range",
  ),
  rows: (
    ([0], [1000], [1400], [0 … 999], [1400 … 2399]),
    ([1], [400], [6300], [0 … 399], [6300 … 6699]),
    ([2], [400], [4300], [0 … 399], [4300 … 4699]),
    ([3], [1100], [3200], [0 … 1099], [3200 … 4299]),
    ([4], [1000], [4700], [0 … 999], [4700 … 5699]),
  ),
  lbl: "tab-seg-table",
)

#example(title: "Translate these logical addresses")[
  Use the table in @tab-seg-table. The pattern is always the same: *check `s` against STLR = 5*, then *check `d` against that segment's limit*, then add the base.
  - `(2, 53)`: $2 < 5$ ✓; segment 2 has limit 400, and $53 < 400$ ✓ → physical $4300 + 53 = 4353$.
  - `(3, 852)`: $3 < 5$ ✓; limit 1100, $852 < 1100$ ✓ → physical $3200 + 852 = 4052$.
  - `(4, 999)`: $4 < 5$ ✓; limit 1000, $999 < 1000$ ✓ → physical $4700 + 999 = 5699$ (last byte of segment 4).
  - `(1, 399)`: $1 < 5$ ✓; limit 400, $399 < 400$ ✓ → physical $6300 + 399 = 6699$ (last byte of segment 1).
  - `(0, 0)`: $0 < 5$ ✓; limit 1000, $0 < 1000$ ✓ → physical $1400 + 0 = 1400$.
  - `(2, 400)`: $2 < 5$ ✓ but offset $400 < 400$ is *false* → *offset trap* (the offset equals the limit).
  - `(0, 1222)`: $0 < 5$ ✓ but $1222 < 1000$ is *false* → *offset trap*.
  - `(5, 0)`: $5 < 5$ is *false* → *segment-number trap*; the hardware never reads entry 5.
]

@fig-seg-outcomes contrasts a successful translation with the two ways it can fail.

#fig(
  caption: [Three outcomes of the same translation path. Left: `(2, 53)` passes both checks and lands at 4353. Middle: `(2, 400)` passes the segment check but fails the offset check because offset = limit. Right: `(5, 0)` fails the segment check because STLR = 5; no offset check is performed.],
  lbl: "fig-seg-outcomes",
)[
  #let lane(title, tl, mid, res, fill, sc) = panel(
    title: title,
    fill: fill,
    sc: sc,
    title-sc: sc,
    pad: 5pt,
    size: 8.2pt,
  )[
    #align(center)[
      #mono(tl, size: 9pt) \ #v(2pt)
      #dtxt(size: 8pt)[#mid] \ #v(2pt)
      #text(font: "DejaVu Sans", size: 8pt, weight: "bold", fill: sc)[#res]
    ]
  ]
  #grid(
    columns: (1fr, 1fr, 1fr),
    column-gutter: 8pt,
    lane(
      "✓ LEGAL",
      "(2, 53)",
      [s = 2 < 5 ✓ \ d = 53 < 400 ✓ \ 4300 + 53],
      [→ physical 4353],
      o-green-soft,
      o-green,
    ),
    lane(
      "✗ OFFSET TRAP",
      "(2, 400)",
      [s = 2 < 5 ✓ \ d = 400 < 400 ✗ \ limit is a length],
      [→ trap to OS],
      c-new,
      o-rust,
    ),
    lane(
      "✗ SEGMENT TRAP",
      "(5, 0)",
      [s = 5 < 5 ✗ \ don't read table],
      [→ trap to OS],
      c-new,
      o-rust,
    ),
  )
]

=== 8.4.3 Where five segments go: a placement snapshot

Suppose the five segments of @tab-seg-table are placed in *6,800 bytes* of physical
memory as shown in @fig-seg-placement. Each segment is contiguous, but the
segments themselves are scattered; the free space is broken into four holes of
1,400, 800, 600 and 100 bytes — *2,900 bytes free in total*, yet no single hole is
large enough for a new 1,500-byte segment.

#fig(
  caption: [Physical memory after placing five segments in 6,800 bytes. Blocks are schematic; ranges give their exact sizes. The four holes total 2,900 bytes, but the largest is only 1,400 bytes.],
  lbl: "fig-seg-placement",
)[
  #let mblock(label, sub, ht, fill, sc, dashed: false) = block(
    width: 100%,
    height: ht,
    fill: fill,
    stroke: if dashed {
      (paint: sc, thickness: 0.7pt, dash: "dashed")
    } else {
      0.7pt + sc
    },
    radius: 2pt,
    inset: (x: 4pt, y: 1pt),
  )[
    #align(left + horizon)[
      #text(font: "DejaVu Sans", size: 8pt, weight: "medium")[#label] #h(
        3pt,
      ) #text(font: "DejaVu Sans Mono", size: 7.6pt, fill: o-muted)[#sub]
    ]
  ]
  #grid(
    columns: (36pt, 1fr),
    column-gutter: 6pt,
    ..(
      (
        [0],
        mblock("free", "0–1,399 · 1,400 B", 28pt, white, o-muted, dashed: true),
      ),
      (
        [1,400],
        mblock("segment 0", "1400–2399 · 1,000 B", 23pt, c-proc, o-blue),
      ),
      (
        [2,400],
        mblock("free", "2400–3199 · 800 B", 19pt, white, o-muted, dashed: true),
      ),
      (
        [3,200],
        mblock("segment 3", "3200–4299 · 1,100 B", 25pt, c-new, o-rust),
      ),
      (
        [4,300],
        mblock("segment 2", "4300–4699 · 400 B", 14pt, c-data, rgb("#5b4a86")),
      ),
      (
        [4,700],
        mblock("segment 4", "4700–5699 · 1,000 B", 23pt, c-tab, o-rust),
      ),
      (
        [5,700],
        mblock("free", "5700–6299 · 600 B", 17pt, white, o-muted, dashed: true),
      ),
      (
        [6,300],
        mblock("segment 1", "6300–6699 · 400 B", 14pt, c-share, o-green),
      ),
      (
        [6,700],
        mblock("free", "6700–6799 · 100 B", 14pt, white, o-muted, dashed: true),
      ),
    )
      .map(((addr, blk)) => (
        text(
          font: "DejaVu Sans Mono",
          size: 7.6pt,
          fill: o-muted,
          style: "italic",
        )[#addr],
        blk,
      ))
      .flatten(),
  )
]

=== 8.4.4 Protection, sharing and fragmentation

Because segments correspond to logical units, *protection* can be attached to each
segment rather than to the whole process: the segment-table entry carries
protection bits — for example *read-only* for code, *read/write* for data, or
*execute-only* for a library — and a *valid bit* (or the STLR bound) marks unused
segments. The memory-management hardware checks these bits on every reference.

Segments also make *sharing* natural. If two processes run the same editor, they
can point their segment tables at the same physical copy of the reentrant code
segment while keeping separate data segments. Each process has its own segment
table, so each has its own view and its own protections.

Allocation remains the hard part. The OS must satisfy variable-size requests,
usually with *first-fit* or *best-fit* (worst-fit is generally worse); when
segments are created and deleted, memory suffers from *external fragmentation*.
Compaction is possible if relocation is done at execution time, but moving
segments is expensive. Another option is to page the segments so each one can
occupy several non-adjacent frames.

@fig-seg-share traces the private and shared mappings separately.

#fig(
  caption: [Segmentation supports per-segment protection and sharing. The two processes have separate segment tables; both code entries point to the same physical code copy (read-only/execute), while their data segments point to separate physical regions (read/write).],
  lbl: "fig-seg-share",
)[
  #grid(
    columns: (1fr, 11pt, 1fr, 11pt, 1fr),
    column-gutter: 4pt,
    align: horizon,
    [
      #align(center)[#dtitle[PROCESS P1 · SEGMENT TABLE]] \ #v(2pt)
      #grid(
        columns: (1fr, 1fr, 1fr),
        gutter: 2pt,
        cellblk("seg", fill: c-soft, size: 7.4pt),
        cellblk("base", fill: c-soft, size: 7.4pt),
        cellblk("prot", fill: c-soft, size: 7.4pt),

        cellblk("0 code", fill: c-share, size: 7.6pt),
        cellblk("→ 9000", fill: c-share, size: 7.6pt),
        cellblk("R/X", fill: c-share, size: 7.6pt),

        cellblk("1 data", fill: c-proc, size: 7.6pt),
        cellblk("→ 2000", fill: c-proc, size: 7.6pt),
        cellblk("R/W", fill: c-proc, size: 7.6pt),
      )
    ],
    text(size: 13pt, fill: o-muted)[→],
    [
      #align(center)[#dtitle[PHYSICAL MEMORY]] \ #v(2pt)
      #strip(
        (
          (label: "P1 data", sub: "2000", w: 1, fill: c-proc, sc: o-blue),
          (label: "shared code", sub: "9000", w: 1, fill: c-share, sc: o-green),
          (
            label: "P2 data",
            sub: "5000",
            w: 1,
            fill: c-data,
            sc: rgb("#5b4a86"),
          ),
        ),
        h: 46pt,
      )
    ],
    text(size: 13pt, fill: o-muted)[←],
    [
      #align(center)[#dtitle[PROCESS P2 · SEGMENT TABLE]] \ #v(2pt)
      #grid(
        columns: (1fr, 1fr, 1fr),
        gutter: 2pt,
        cellblk("seg", fill: c-soft, size: 7.4pt),
        cellblk("base", fill: c-soft, size: 7.4pt),
        cellblk("prot", fill: c-soft, size: 7.4pt),

        cellblk("0 code", fill: c-share, size: 7.6pt),
        cellblk("→ 9000", fill: c-share, size: 7.6pt),
        cellblk("R/X", fill: c-share, size: 7.6pt),

        cellblk("1 data", fill: c-data, size: 7.6pt),
        cellblk("→ 5000", fill: c-data, size: 7.6pt),
        cellblk("R/W", fill: c-data, size: 7.6pt),
      )
    ],
  )
]

#exam-note[
  *Drawing segmentation (Final 2023 Q5c · Final 2024 Q2.2c).* Start with a CPU box emitting `(s, d)`. Draw a comparator that checks `s < STLR`; branch to *trap* if it fails. From there, show the *STBR* pointing to the segment table; index the table with `s` to fetch `base` and `limit`. Draw a second comparator testing `d < limit` (trap on failure), then an adder producing `base + d` and an arrow to physical memory. Label *STLR as the table length* and *STBR as the table's base pointer*. No page table, no fixed-size blocks — segment sizes are variable.
]

#pitfall[
  *Segmentation traps.* (1) A logical address is a pair `(s, d)`; `s` is the segment number and `d` is the offset — never add `s` to `base`. (2) `STLR` is the *number* of segments, so a zero-based segment number is legal only when `s < STLR`; segment `s = STLR` traps. (3) `limit` is a *length*: offset `d = limit` is already illegal. (4) A valid segment number does not guarantee a valid offset — both checks are required. (5) Segmentation suffers from *external* fragmentation because segments are variable-sized; protection bits are per segment. (6) Do not confuse the segment table with a page table: segment-table entries have both a base *and* a limit; page-table entries just name a frame, because every page has the same size.
]

#source-note[Sources: Silberschatz 9e §8.4 pp. 364–366 (Figures 8.7–8.9; segment table and STBR/STLR) · Lecture 06 slides 28–34 (segmentation concept, hardware, example and fragmentation) · Lab 5 — Memory Management p. 7 (segmentation handout) · Lab 6 — Memory Management slides 25 and 31 (segmentation worked example and drawing recipe).]

// =============================================================================
== 8.5 Paging

Contiguous allocation needs one unbroken region per process; segmentation
needs one per segment. Both can leave free holes too small for a new allocation.
*Paging* lets equally sized units fit into any free slot. Physical memory is
divided into fixed-size blocks called *frames*;
logical memory is divided into blocks of the same size called *pages*. A page can
be placed in *any free frame* — physical memory need not be contiguous for a
process to be contiguous logically.

Every address generated by the CPU is split into two parts:

- a *page number* `p`, which is an index into the process's *page table*;
- a *page offset* `d`, which is the byte's position inside the page.

Because page and frame sizes are equal, the offset needs no translation: the page
table entry for `p` gives the *frame number* `f`, and the physical address is
`f × frame size + d` — equivalently, concatenate `f` with the unchanged `d`.
Frames and pages are powers of two in size (normally 512 bytes to 16 MB), which
makes the split a simple bit-field extraction.

Two ideas make paging work in practice. The OS keeps a list of free frames; to run
a program of $N$ pages it finds $N$ free frames, loads the pages into them, and
builds the page table. The backing store is likewise split into page-sized blocks
so a page can be swapped independently. The cost of this flexibility is *internal
fragmentation*: only the last page of a process may be partly unused (§8.3.3), and
there is *no external fragmentation*.

=== 8.5.1 Basic method and paging hardware

@fig-paging-hw shows the translation path. The *page-table base register (PTBR)*
points to the page table in main memory. The *page-table length register (PTLR)*
holds the number of entries, so the hardware first checks `p < PTLR` (or checks
the selected entry's valid bit, §8.5.4); a violation traps. If the page number is
legal, the hardware indexes the table with `p`, reads frame number `f`, and
combines `f` with the offset `d`:

$ "physical address" = f times "page size" + d . $

The page table lives in main memory, so reading it *costs a memory access*: a
pointer access without a TLB requires one access for the page-table entry and a
second access for the data itself. That "two memory accesses per reference"
problem is solved by the TLB in §8.5.2.

#fig(
  caption: [Paging hardware. The CPU emits a logical address `(p, d)`. The page number `p` is checked against `PTLR`, then indexes the page table (whose base is in `PTBR`) to fetch frame `f`. The offset `d` bypasses the table completely and is joined to `f`; physical address = `f × page size + d`. A `p ≥ PTLR` or invalid entry traps.],
  lbl: "fig-paging-hw",
)[
  #grid(
    columns: (0.82fr, auto, 1.3fr, auto, 0.95fr, auto, 1.05fr, auto, 0.82fr),
    column-gutter: 3pt,
    align: horizon,
    node(
      "CPU",
      [logical address \ #mono("(p, d)")],
      fill: c-proc,
      sc: o-blue,
      size: 8.2pt,
    ),
    farr(),
    block(width: 100%)[
      #block(
        width: 100%,
        fill: c-new,
        stroke: 0.75pt + o-rust,
        radius: 3pt,
        inset: (x: 4pt, y: 4pt),
      )[
        #align(center)[#text(
          font: "DejaVu Sans",
          size: 7.8pt,
          weight: "bold",
          fill: o-rust,
        )[CHECK p < PTLR?]]
        #v(1pt)
        #align(center)[#text(
          font: "DejaVu Sans",
          size: 7.4pt,
          fill: o-rust,
        )[no → trap]]
      ]
      #v(3pt)
      #block(
        width: 100%,
        fill: c-tab,
        stroke: 0.75pt + o-rust,
        radius: 3pt,
        inset: (x: 4pt, y: 4pt),
      )[
        #align(center)[#text(
          font: "DejaVu Sans",
          size: 7.6pt,
          weight: "bold",
          fill: o-blue,
        )[PAGE TABLE · PTBR → base]]
        #v(2pt)
        #grid(
          columns: (1fr, 1fr),
          column-gutter: 2pt,
          cellblk("index", fill: white, size: 7.2pt, h: 13pt),
          cellblk("frame", fill: white, size: 7.2pt, h: 13pt),

          cellblk("…", fill: white, size: 7.4pt, h: 13pt),
          cellblk("…", fill: white, size: 7.4pt, h: 13pt),

          cellblk(
            "p",
            fill: c-new,
            sc: o-rust,
            tc: o-rust,
            size: 7.6pt,
            weight: "bold",
            h: 14pt,
          ),
          cellblk(
            "f",
            fill: c-new,
            sc: o-rust,
            tc: o-rust,
            size: 7.6pt,
            weight: "bold",
            h: 14pt,
          ),

          cellblk("…", fill: white, size: 7.4pt, h: 13pt),
          cellblk("…", fill: white, size: 7.4pt, h: 13pt),
        )
      ]
    ],
    farr(label: [f]),
    node(
      "FRAME f",
      [physical frame \ number #mono("f")],
      fill: o-green-soft,
      sc: o-green,
      size: 8.2pt,
    ),
    farr(),
    node(
      "JOIN",
      [physical = \ #mono("f × page size + d")],
      fill: o-green-soft,
      sc: o-green,
      size: 8pt,
    ),
    farr(),
    node("MEMORY", [physical \ address], fill: c-proc, sc: o-blue, size: 8.2pt),
  )
  #v(4pt)
  #block(
    width: 100%,
    fill: o-blue-soft,
    stroke: 0.7pt + o-blue,
    radius: 3pt,
    inset: (x: 7pt, y: 4pt),
  )[
    #align(center)[#dtxt(
      size: 8.2pt,
    )[*offset d is never translated* — it flows straight from the logical address into the low-order bits of the physical address]]
  ]
]

#example(title: "A 64 KB memory with 1 KB pages — the running example")[
  A physical memory of *64 KB* divided into *1 KB pages* has
  $64 "KB" slash 1 "KB" = 64$ frames. A frame number therefore needs
  $log_2 64 = 6$ bits. A *12 KB* process occupies $12$ pages, so its page table has
  12 entries. Two consequences for addresses:
  - The *offset* is the position within a 1 KB page, so it needs $log_2 1024 = 10$ bits.
  - A *16-bit* logical address splits into *6 page-number bits* (values 0–63) and *10 offset bits*. The process only has pages 0–11, so page numbers 12–63 are outside its page table (`PTLR = 12`) and trap.

  Suppose pages 0–11 are mapped to frames *5, 9, 2, 14, 7, 19, 26, 3, 33, 12, 41, 8*. To translate logical address *11,000*: divide by 1,024 —
  $p = floor(11000 slash 1024) = 10, quad d = 11000 - 10 times 1024 = 760.$
  Page 10 maps to frame 41, so physical $= 41 times 1024 + 760 = 41984 + 760 = bold(42744)$. Check: 11,000 has 6-bit page number `10` and 10-bit offset `760`; frame `41` replaces page `10` and the offset stays 760.
]

Compare the last valid byte and the first invalid byte in @tab-paging-example.

#dtable(
  caption: [Step-by-step translation of the 64 KB / 1 KB example. The last three rows show traps: the process has only 12 pages (0–11), so a page number ≥ 12 is illegal even if the physical frame number itself exists in the 64-frame memory.],
  columns: (0.62fr, 0.45fr, 0.52fr, 0.58fr, 0.78fr, 1.25fr),
  header: ("logical", "p", "d", "frame", "physical", "reason / check"),
  rows: (
    ([0], [0], [0], [5], [5,120], [p 0 legal; offset 0]),
    (
      [1,030],
      [1],
      [6],
      [9],
      [9,222],
      [$1 times 1024 = 1024$; $1030 - 1024 = 6$],
    ),
    ([4,100], [4], [4], [7], [7,172], [$4 times 1024 = 4096$; remainder 4]),
    ([11,000], [10], [760], [41], [42,744], [the walkthrough above]),
    ([12,287], [11], [1,023], [8], [9,215], [last legal byte of page 11]),
    (
      [12,288],
      [12],
      [0],
      [—],
      [*TRAP*],
      [$12 < 12$ false: page number ≥ PTLR; first illegal byte],
    ),
    ([40,000], [39], [64], [—], [*TRAP*], [$p = 39$ not in the 12-entry table]),
    (
      [65,535],
      [63],
      [1,023],
      [—],
      [*TRAP*],
      [$p = 63$ equals max frame number but has no table entry],
    ),
  ),
  lbl: "tab-paging-example",
)

Find page 10 in @fig-frame-map: frame 41 is far from the frame holding page 11.

#fig(
  caption: [The 12 pages of the process placed in the 64 frames of the 64 KB example. Each cell shows its frame number `f` and the page `p` stored there; white dashed cells are free frames. Page 10 lives at frame 41, so logical address 11,000 (`p = 10`, `d = 760`) becomes physical 42,744. Frames are numbered 0–63 (reading left to right, top to bottom).],
  lbl: "fig-frame-map",
)[
  #let used = (
    "5": 0,
    "9": 1,
    "2": 2,
    "14": 3,
    "7": 4,
    "19": 5,
    "26": 6,
    "3": 7,
    "33": 8,
    "12": 9,
    "41": 10,
    "8": 11,
  )
  #grid(
    columns: (1fr,) * 8,
    gutter: 2.5pt,
    ..range(64).map(i => {
      let p = used.at(str(i), default: none)
      if p != none {
        block(
          width: 100%,
          height: 23pt,
          fill: if p == 10 { c-new } else { c-proc },
          stroke: 0.65pt + if p == 10 { o-rust } else { o-blue },
          radius: 2pt,
          inset: (x: 2pt, y: 1pt),
        )[
          #align(center + horizon)[
            #text(font: "DejaVu Sans Mono", size: 7pt, fill: if p == 10 {
              o-rust
            } else {
              o-blue
            })[#i] \
            #text(font: "DejaVu Sans", size: 7.8pt, weight: "bold")[p#p]
          ]
        ]
      } else {
        block(
          width: 100%,
          height: 23pt,
          fill: white,
          stroke: (paint: o-muted, thickness: 0.6pt, dash: "dashed"),
          radius: 2pt,
          inset: (x: 2pt, y: 1pt),
        )[
          #align(center + horizon)[
            #text(font: "DejaVu Sans Mono", size: 7pt, fill: o-muted)[#i] \
            #text(font: "DejaVu Sans", size: 6.9pt, fill: o-muted)[free]
          ]
        ]
      }
    })
  )
]

@fig-bit-split shows exactly which bits the translation replaces.

#fig(
  caption: [Bit-level view of the same translation. The 16-bit logical address 11,000 is `0010 1010 1111 1000`: the high 6 bits are page number `10`, the low 10 bits are offset `760`. The page table replaces page `10` with frame `41` (`101001`); the offset is copied bit for bit, giving `1010 0110 1111 1000` = 42,744 = `0xA6F8`.],
  lbl: "fig-bit-split",
)[
  #align(center)[#dtitle[LOGICAL ADDRESS = 11,000 (16 bits)]]
  #v(3pt)
  #bits(
    (
      ("page number p · 6 bits (15–10)", "10  (001010)", 6),
      ("offset d · 10 bits (9–0)", "760  (1011111000)", 10),
    ),
    sc: o-blue,
    fill: c-proc,
  )
  #v(4pt)
  #grid(
    columns: (1fr, auto, 1fr),
    column-gutter: 8pt,
    align: horizon,
    [
      #align(center)[#dtxt(
        size: 8.2pt,
      )[#mono("p = 10") → page table[10] → #mono("f = 41")]]
      #v(2pt)
      #bits((("frame f · 6 bits", "41  (101001)", 6),), sc: o-rust, fill: c-new)
    ],
    text(size: 13pt, fill: o-muted)[+],
    [
      #align(center)[#dtxt(size: 8.2pt)[offset copied *unchanged*]]
      #v(2pt)
      #bits(
        (("offset d · 10 bits", "760  (1011111000)", 10),),
        sc: o-green,
        fill: c-share,
      )
    ],
  )
  #v(4pt)
  #align(center)[#dtitle[PHYSICAL ADDRESS = 42,744 = 0xA6F8 (16 bits)]]
  #v(2pt)
  #bits(
    (
      ("frame f · 6 bits (15–10)", "41  (101001)", 6),
      ("offset d · 10 bits (9–0)", "760  (1011111000)", 10),
    ),
    sc: o-rust,
    fill: c-new,
  )
]

#example(title: "The textbook's small example — 32 bytes of memory")[
  A tiny machine has *32 bytes* of physical memory and 4-byte frames: $32 slash 4 = 8$ frames, numbered 0–7, so $n = log_2 4 = 2$ offset bits and 3 frame bits. Its logical space is 16 bytes with 4-byte pages: $16 / 4 = 4$ pages (2 page-number bits). The page table is `0 → 5`, `1 → 6`, `2 → 1`, `3 → 2`. Then:
  - logical 0 → `p = 0, d = 0` → frame 5 → $5 times 4 + 0 = 20$;
  - logical 3 → `p = 0, d = 3` → frame 5 → $5 times 4 + 3 = 23$;
  - logical 4 → `p = 1, d = 0` → frame 6 → $6 times 4 + 0 = 24$;
  - logical 9 → `p = 2, d = 1` → frame 1 → $1 times 4 + 1 = 5$;
  - logical 13 → `p = 3, d = 1` → frame 2 → $2 times 4 + 1 = 9$.

  In every row the offset is unchanged and only the page number is translated.
]

=== 8.5.2 Hardware support: the translation look-aside buffer (TLB)

If the page table sits in main memory, every memory reference costs *two*
memory accesses: one to read the page-table entry and a second to read the data.
That doubles the access time in this simplified model. The hardware fix is a small, fast,
*associative* cache inside the MMU called the *translation look-aside buffer
(TLB)*. Each TLB entry holds a *key* — the page number, with an ASID when used — and a *value* — the
frame number (plus permission/valid bits).

On every reference the TLB compares `p` with *all* stored keys in parallel. If a
match is found (a *TLB hit*), the frame number is available immediately and only
the data access touches memory. If `p` is absent (a *TLB miss*), the hardware
reads the entry from the page table, loads `(p → f)` into the TLB for next time,
and then performs the data access. Typical TLBs hold 32–1,024 entries. When the
TLB is full, a replacement policy (often LRU, sometimes random) picks an entry to
evict; some entries, such as those for the kernel, may be *wired down* and never
evicted. Since the TLB is per-core state that belongs to a process, a context
switch either *flushes* it or relies on address-space identifiers (ASIDs) stored
in each entry so entries from different processes do not collide.

Use @fig-tlb-flow to count memory accesses on the two paths.

#fig(
  caption: [TLB hit and miss paths. The CPU sends `(p, d)`. The TLB searches all tags in parallel. On a *hit*, frame `f` comes straight from the TLB and the only memory access is for the data (`t_TLB + t_mem`). On a *miss*, the table entry is read from memory (using `PTBR`), the pair is inserted into the TLB, and the data is fetched (`t_TLB + 2t_mem`). An invalid entry traps.],
  lbl: "fig-tlb-flow",
)[
  #align(center)[#node(
    "CPU",
    [Logical address `p | d`: page number `p`, byte offset `d`],
    fill: c-proc,
    sc: o-blue,
    pad: 4pt,
    size: 8.4pt,
  )]
  #v(3pt)
  #align(center)[#text(size: 12pt, fill: o-muted)[↓]]
  #v(1pt)
  #block(width: 100%, fill: c-tab, stroke: 0.8pt + o-rust, radius: 3pt, inset: (
    x: 6pt,
    y: 5pt,
  ))[
    #grid(
      columns: (1fr, 1.2fr),
      column-gutter: 8pt,
      align: horizon,
      [
        #align(center)[#text(
          font: "DejaVu Sans",
          size: 8pt,
          weight: "bold",
          fill: o-rust,
        )[TLB — ASSOCIATIVE SEARCH]] \
        #v(2pt)
        #align(center)[#dtxt(
          size: 8.2pt,
        )[compare #mono("p") with *every tag* at once]]
        #v(4pt)
        #grid(
          columns: (1fr, 1fr),
          gutter: 2pt,
          cellblk("tag", fill: white, size: 7.2pt, h: 14pt),
          cellblk("frame", fill: white, size: 7.2pt, h: 14pt),

          cellblk(
            "p",
            fill: c-new,
            sc: o-rust,
            tc: o-rust,
            size: 7.8pt,
            weight: "bold",
            h: 15pt,
          ),
          cellblk(
            "f",
            fill: c-new,
            sc: o-rust,
            tc: o-rust,
            size: 7.8pt,
            weight: "bold",
            h: 15pt,
          ),

          cellblk("…", fill: white, size: 7.4pt, h: 14pt),
          cellblk("…", fill: white, size: 7.4pt, h: 14pt),
        )
      ],
      [
        #grid(
          columns: (1fr, 1fr),
          column-gutter: 5pt,
          [
            #block(
              width: 100%,
              fill: c-share,
              stroke: 0.75pt + o-green,
              radius: 3pt,
              inset: (x: 4pt, y: 4pt),
            )[
              #align(center)[#text(
                font: "DejaVu Sans",
                size: 8pt,
                weight: "bold",
                fill: o-green,
              )[HIT (match)]]
              #v(1pt)
              #dtxt(
                size: 8pt,
              )[frame #mono("f") from TLB \ *1 memory access* (the data)]
              #v(1pt)
              #dtxt(size: 7.8pt, fill: o-green)[#mono("t_TLB + t_mem")]
            ]
          ],
          [
            #block(
              width: 100%,
              fill: c-new,
              stroke: 0.75pt + o-rust,
              radius: 3pt,
              inset: (x: 4pt, y: 4pt),
            )[
              #align(center)[#text(
                font: "DejaVu Sans",
                size: 8pt,
                weight: "bold",
                fill: o-rust,
              )[MISS (no match)]]
              #v(1pt)
              #dtxt(
                size: 8pt,
              )[Check bounds, then read entry `p` at `PTBR`. Invalid entry → trap.]
              #v(1pt)
              #dtxt(
                size: 7.8pt,
                fill: o-rust,
              )[On success, cache `p → f`.]
              #v(1pt)
              #dtxt(size: 7.8pt, fill: o-rust)[#mono("t_TLB + 2t_mem")]
            ]
          ],
        )
      ],
    )
  ]
  #v(3pt)
  #grid(
    columns: (1fr, auto, 1fr, auto, 1fr),
    column-gutter: 5pt,
    align: horizon,
    panel(
      title: [BOTH PATHS],
      fill: c-soft,
      sc: o-rule,
      pad: 4pt,
      size: 7.9pt,
    )[
      Have frame `f`. Check access permissions; a violation traps.
    ],
    text(size: 12pt, fill: o-muted)[→],
    panel(
      title: [JOIN WITH OFFSET],
      fill: o-blue-soft,
      sc: o-blue,
      pad: 4pt,
      size: 7.9pt,
    )[
      physical = #mono("f × page size + d"); *offset d is copied unchanged*
    ],
    text(size: 12pt, fill: o-muted)[→],
    panel(
      title: [DATA ACCESS],
      fill: c-share,
      sc: o-green,
      pad: 4pt,
      size: 7.9pt,
    )[
      the one memory access for the actual instruction or data word
    ],
  )
]

=== 8.5.3 Effective access time (EAT)

Let $alpha$ be the *hit ratio* — the fraction of references that find their page
number in the TLB. Let $t_"TLB"$ be the time of one TLB lookup (associative
search) and $t_"mem"$ the time of one main-memory access. Then:

- TLB hit: look up the TLB and read the data once — $t_"TLB" + t_"mem"$.
- TLB miss: look up the TLB, read the page-table entry from memory, then read the
  data — $t_"TLB" + 2 t_"mem"$.

The *effective access time* is the probability-weighted average:

#block(
  width: 100%,
  fill: o-blue-soft,
  stroke: 0.8pt + o-blue,
  radius: 3pt,
  inset: (x: 8pt, y: 6pt),
)[
  #align(center)[
    $ "EAT" = alpha (t_"TLB" + t_"mem") + (1 - alpha)(t_"TLB" + 2 t_"mem") $
    #v(1pt)
    $
      "EAT" = 2 t_"mem" + t_"TLB" - alpha t_"mem" = (t_"TLB" + t_"mem") + (1 - alpha) t_"mem"
    $
  ]
  #align(center)[#dtxt(
    size: 7.9pt,
    fill: o-muted,
  )[the last form is the intuition: *hit-path cost* plus *miss probability × one extra memory walk*]]
]

#example(title: "EAT with 100 ns memory and a 20 ns TLB")[
  Take $t_"mem" = 100$ ns and $t_"TLB" = 20$ ns. A hit costs $20 + 100 = 120$ ns; a miss costs $20 + 200 = 220$ ns. The weighted average is:
  $ "EAT" = 120 alpha + 220(1 - alpha) = (220 - 100 alpha) " ns". $
  - $alpha = 0.80$: $0.8(120) + 0.2(220) = 96 + 44 = bold(140)$ ns — a *40% slowdown* relative to a plain 100 ns memory access.
  - $alpha = 0.99$: $0.99(120) + 0.01(220) = 118.8 + 2.2 = bold(121)$ ns — a *21% slowdown*.
  - If the TLB lookup took no time ($t_"TLB" = 0$): $alpha = 0.80$ gives $0.8(100) + 0.2(200) = 120$ ns (20% slowdown) and $alpha = 0.99$ gives $0.99(100) + 0.01(200) = 101$ ns (1% slowdown).
  - With *no TLB at all*, every reference is a page-table read plus a data read: $2 times 100 = 200$ ns, a 100% slowdown.

  *Budget questions.* To keep EAT at most 130 ns: $220 - 100 alpha <= 130$ → $alpha >= 0.90$. To keep EAT at most 150 ns: $220 - 100 alpha <= 150$ → $alpha >= 0.70$. *Final 2025 Q3* gives $H = 0.90$, $t_"TLB" = 20$ ns, $t_"mem" = 100$ ns: $"EAT" = 0.9(120) + 0.1(220) = 130$ ns — exactly the budget.
]

#dtable(
  caption: [EAT at different hit ratios for the 100 ns memory, 20 ns TLB example. Hit path = 120 ns, miss path = 220 ns. The slowdown compares EAT with a single 100 ns memory access. Without a TLB, every access needs two memory reads (200 ns).],
  columns: (0.75fr, 1.0fr, 1.0fr, 0.95fr, 1.05fr, 1.1fr),
  header: (
    "hit ratio α",
    "hit time",
    "miss time",
    "EAT",
    "slowdown",
    "comment",
  ),
  rows: (
    (
      [0.50],
      [120 ns],
      [220 ns],
      [170 ns],
      [70%],
      [half the references walk the table],
    ),
    ([0.80], [120 ns], [220 ns], [140 ns], [40%], [textbook's first example]),
    (
      [0.90],
      [120 ns],
      [220 ns],
      [130 ns],
      [30%],
      [Final 2025 Q3; 130 ns budget],
    ),
    (
      [0.99],
      [120 ns],
      [220 ns],
      [121 ns],
      [21%],
      [textbook's high-hit example],
    ),
    (
      [1.00],
      [120 ns],
      [220 ns],
      [120 ns],
      [20%],
      [even always-hit pays the 20 ns lookup],
    ),
    ([*no TLB*], [—], [—], [*200 ns*], [100%], [two memory accesses always]),
  ),
  lbl: "tab-eat",
)

@fig-eat-bars shows what a higher hit ratio saves and what it cannot save.

#fig(
  caption: [EAT for 100 ns memory and a 20 ns TLB. For TLB-equipped systems, every reference costs at least 120 ns (blue); misses add an average of `(1 − α) × 100 ns` (orange). The gray bar is the 200 ns baseline without a TLB.],
  lbl: "fig-eat-bars",
)[
  #let scale = 220
  #let row(label, base, extra, total-txt, hi: false) = grid(
    columns: (42pt, 1fr, 52pt),
    column-gutter: 5pt,
    align: (right + horizon, left + horizon, left + horizon),
    text(font: "DejaVu Sans", size: 8pt, weight: "bold", fill: if hi {
      o-rust
    } else {
      o-blue
    })[#label],
    block(width: 100%, height: 16pt)[
      #block(width: (base + extra) / scale * 100%, height: 16pt)[
        #grid(
          columns: if extra > 0 {
            ((base / (base + extra)) * 1fr, (extra / (base + extra)) * 1fr)
          } else {
            (1fr,)
          },
          gutter: 0pt,
          ..if extra > 0 {
            (
              block(
                width: 100%,
                height: 16pt,
                fill: c-proc,
                stroke: 0.6pt + o-blue,
                radius: (left: 2pt),
              ),
              block(
                width: 100%,
                height: 16pt,
                fill: c-new,
                stroke: 0.6pt + o-rust,
                radius: (right: 2pt),
              ),
            )
          } else {
            (
              block(
                width: 100%,
                height: 16pt,
                fill: if label == "no TLB" { c-os } else { c-proc },
                stroke: 0.6pt + o-blue,
                radius: 2pt,
              ),
            )
          }
        )
      ]
    ],
    text(font: "DejaVu Sans Mono", size: 8pt, weight: "bold", fill: if hi {
      o-rust
    } else {
      o-ink
    })[#total-txt],
  )
  #row("α = 0.50", 120, 50, "170 ns")
  #v(2.5pt)
  #row("α = 0.80", 120, 20, "140 ns")
  #v(2.5pt)
  #row("α = 0.90", 120, 10, "130 ns", hi: true)
  #v(2.5pt)
  #row("α = 0.99", 120, 1, "121 ns")
  #v(2.5pt)
  #row("α = 1.00", 120, 0, "120 ns")
  #v(2.5pt)
  #row("no TLB", 200, 0, "200 ns")
  #v(4pt)
  #grid(
    columns: (1fr, 1fr),
    column-gutter: 6pt,
    [#block(
      width: 100%,
      fill: c-proc,
      stroke: 0.6pt + o-blue,
      radius: 2pt,
      inset: (x: 4pt, y: 2pt),
    )[#align(center)[#dtxt(
      size: 7.6pt,
    )[blue = hit-path cost (TLB lookup + one memory access)]]]],
    [#block(
      width: 100%,
      fill: c-new,
      stroke: 0.6pt + o-rust,
      radius: 2pt,
      inset: (x: 4pt, y: 2pt),
    )[#align(center)[#dtxt(
      size: 7.6pt,
    )[orange = expected miss penalty (1 − α) × extra memory read]]]],
  )
]

#keypoint[
  *How to remember the EAT formula.* A TLB hit still pays for the TLB lookup *and* one memory access; a miss pays the same lookup plus *two* memory accesses. So start from the hit path $t_"TLB" + t_"mem"$ and add the expected penalty $(1 - alpha) t_"mem"$. If the problem says the TLB lookup is free ($t_"TLB" = 0$), the hit path is just $t_"mem"$; if there is no TLB, EAT is simply $2 t_"mem"$.
]

=== 8.5.4 Protection and the valid–invalid bit

Paging makes protection per page. Each page-table entry carries *protection bits*
— for example read-only, read-write or execute-only — and often a *valid–invalid
bit*. A *valid* bit means the page is part of the process's logical address space
and may legally be referenced; an *invalid* bit means the page is not in the
process's address space (or, later in virtual memory, is currently on disk), so a
reference to it traps to the OS. Some systems use the page-table length register
(PTLR) instead of (or in addition to) valid bits: a page number at or beyond PTLR
is illegal.

In @fig-validbit, the mapped range ends at a page boundary.

#fig(
  caption: [Protection with a valid–invalid bit (after Figure 8.15). A 14-bit logical address space has 16,384 bytes; with 2 KB pages there are 8 pages (3 page-number bits, 11 offset bits). The process uses addresses 0–10,468, so pages 0–5 are valid and pages 6–7 are marked invalid. The valid byte range is 0–12,287; any reference from 12,288 through 16,383 traps even though those addresses are within the 14-bit logical space.],
  lbl: "fig-validbit",
)[
  #align(
    center,
  )[#dtitle[14-BIT LOGICAL ADDRESS = 3-BIT PAGE NUMBER + 11-BIT OFFSET]]
  #v(3pt)
  #bits(
    (
      ("page number p · 3 bits", "0–7", 3),
      ("offset d · 11 bits", "0–2,047", 11),
    ),
    sc: o-blue,
    fill: c-proc,
  )
  #v(5pt)
  #grid(
    columns: (1fr,) * 8,
    gutter: 3pt,
    ..range(8).map(i => {
      let valid = i <= 5
      block(
        width: 100%,
        height: 36pt,
        fill: if i == 5 { c-new } else if valid { c-proc } else { white },
        stroke: if valid {
          0.7pt + if i == 5 { o-rust } else { o-blue }
        } else {
          (paint: o-muted, thickness: 0.7pt, dash: "dashed")
        },
        radius: 2.5pt,
        inset: (x: 2pt, y: 2pt),
      )[
        #align(center + horizon)[
          #text(font: "DejaVu Sans", size: 8pt, weight: "bold")[page #i] \
          #text(font: "DejaVu Sans", size: 7.2pt, fill: if valid and i != 5 {
            o-blue
          } else if i == 5 {
            o-rust
          } else {
            o-muted
          })[#if valid [valid (v)] else [invalid (i)]]
        ]
      ]
    })
  )
  #v(3pt)
  #grid(
    columns: (6fr, 2fr),
    gutter: 3pt,
    [#block(
      width: 100%,
      fill: o-blue-soft,
      stroke: 0.65pt + o-blue,
      radius: 2pt,
      inset: (x: 5pt, y: 3pt),
    )[
      #align(center)[#dtxt(
        size: 8.1pt,
      )[*valid bytes*: 0 … 12,287 (`pages 0–5`; $6 times 2048 = 12,288$ bytes)]]
    ]],
    [#block(
      width: 100%,
      fill: c-soft,
      stroke: (paint: o-rust, thickness: 0.65pt, dash: "dashed"),
      radius: 2pt,
      inset: (x: 5pt, y: 3pt),
    )[
      #align(center)[#dtxt(
        size: 8.1pt,
        fill: o-rust,
      )[*trap*: 12,288 … 16,383 (`pages 6–7`)]]
    ]],
  )
  #v(4pt)
  #panel(fill: c-soft, sc: o-rule, pad: 5pt)[
    #dtxt(
      size: 8.2pt,
    )[*Walkthrough of address 10,468.* $10468 slash 2048 = 5$ remainder $228$ → page 5, offset 228. Page 5 is valid, so the reference is legal; the page holds offsets 0–2,047, of which only 0–228 are used by the process (2,048 − 229 = *1,819 unused bytes*). Pages 6–7 stay invalid, so any reference from 12,288 to 16,383 traps without touching memory.]
  ]
]

#example(title: "Valid-bit arithmetic — check yourself")[
  A 14-bit logical address space has $2^14 = 16384$ addresses (0 … 16,383). With *2 KB pages* ($2^11 = 2048$ bytes): the offset needs 11 bits, leaving $14 - 11 = 3$ bits for the page number → $2^3 = 8$ pages.
  - A process of size *10,469 bytes* (addresses 0 … 10,468) occupies $floor(10468 slash 2048) + 1 = 6$ pages (0–5). Address 10,468: $p = 5$, $d = 10468 - 5 times 2048 = 228$.
  - Valid logical range: 0 … $6 times 2048 - 1 = 12287$. Every address 12,288 … 16,383 traps (invalid pages 6 and 7).
  - Unused bytes in the last valid page: offsets 229 … 2,047 → $2048 - 229 = 1819$ bytes.
  - *Boundary habit:* 12,287 is the last valid byte; 12,288 is the first trap address. The number of valid bytes equals the number of *whole* valid pages (6 × 2,048 = 12,288) — the byte addresses are zero-based, so the last one is one less.
]

=== 8.5.5 Shared pages

Paging makes sharing a natural, page-granular operation. A *reentrant* (or
*pure*) code region is one that never changes itself during execution — a text
editor's code, a compiler, a window system, or a shared library. The OS can load
*one* physical copy of that code and map the same frames into the page tables of
every process that runs it. Each process still has its own page table and its own
private data pages; the shared code entries are marked read-only (or
read/execute) so no process can corrupt the common copy. Sharing *writable* pages
is also possible and is one way processes communicate (shared memory).

Match the green entries across the three tables in @fig-shared.

#fig(
  caption: [Shared pages (after Figure 8.16). Three processes run the same editor. Their page tables map code pages 0, 1 and 2 to the *same* physical frames 4, 6 and 9 — one copy of the code in memory. Each process's private data page maps to its own frame: P1 → frame 1, P2 → frame 7, P3 → frame 2. Frames 0, 3, 5 and 8 are free.],
  lbl: "fig-shared",
)[
  #let ptable(name, col, data-frame, data-col) = block(
    width: 100%,
    fill: white,
    stroke: 0.65pt + o-rule,
    radius: 3pt,
    inset: (x: 4pt, y: 4pt),
  )[
    #align(center)[#text(
      font: "DejaVu Sans",
      size: 8pt,
      weight: "bold",
      fill: o-blue,
    )[#name]] \
    #v(2pt)
    #grid(
      columns: (1fr,),
      gutter: 2pt,
      ..("code p0 → frame 4", "code p1 → frame 6", "code p2 → frame 9").map(
        r => cellblk(r, fill: c-share, sc: o-green, size: 7.6pt, h: 16pt),
      ),
      cellblk(
        "data p3 → frame " + str(data-frame),
        fill: data-col,
        sc: col,
        size: 7.6pt,
        h: 16pt,
      ),
    )
  ]
  #grid(
    columns: (1fr, 1fr, 1fr),
    column-gutter: 7pt,
    ptable("PROCESS P1", o-blue, 1, c-proc),
    ptable("PROCESS P2", rgb("#5b4a86"), 7, c-data),
    ptable("PROCESS P3", o-rust, 2, c-new),
  )
  #v(5pt)
  #align(center)[#dtitle[PHYSICAL MEMORY — 10 FRAMES (PAGE-SIZED)]]
  #v(3pt)
  #grid(
    columns: (1fr,) * 10,
    gutter: 2pt,
    ..(
      ("0", "free", "free"),
      ("1", "P1", "data"),
      ("2", "P3", "data"),
      ("3", "free", "free"),
      ("4", "code p0", "shared"),
      ("5", "free", "free"),
      ("6", "code p1", "shared"),
      ("7", "P2", "data"),
      ("8", "free", "free"),
      ("9", "code p2", "shared"),
    ).map(((f, top, bot)) => {
      let free = top == "free"
      let code = bot == "shared"
      block(
        width: 100%,
        height: 40pt,
        fill: if free {
          white
        } else if code {
          c-share
        } else if top == "P1" {
          c-proc
        } else if top == "P2" {
          c-data
        } else {
          c-new
        },
        stroke: if free {
          (paint: o-muted, thickness: 0.65pt, dash: "dashed")
        } else if code {
          0.65pt + o-green
        } else if top == "P1" {
          0.65pt + o-blue
        } else if top == "P2" {
          0.65pt + rgb("#5b4a86")
        } else {
          0.65pt + o-rust
        },
        radius: 2.5pt,
        inset: (x: 1pt, y: 2pt),
      )[
        #align(center + horizon)[
          #text(font: "DejaVu Sans Mono", size: 7.2pt, fill: o-muted)[f#f] \
          #text(
            font: "DejaVu Sans",
            size: if free { 7.2pt } else if code { 7pt } else { 7.8pt },
            weight: "bold",
            fill: if free { o-muted } else { o-ink },
          )[#top] \
          #if not free [
            #text(font: "DejaVu Sans", size: 6.9pt, fill: if code {
              o-green
            } else {
              o-muted
            })[#bot]
          ]
        ]
      ]
    })
  )
]

#example(title: "How much memory does sharing save?")[
  Forty users each run the same editor with *150 KB of code* and *50 KB of private data*.
  - Without sharing: every user gets a copy of the code and data → $40 times (150 + 50) = 8000$ KB.
  - With shared code: one 150 KB code copy plus 40 private data areas → $150 + 40 times 50 = 2150$ KB.
  - Saving: $8000 - 2150 = 5850$ KB, which is $5850 slash 8000 = 73.1%$ of the memory that would otherwise have been used.

  The arithmetic is the same for any number of users: only the *code* term is counted once; each user still pays for their own data.
]

=== 8.5.6 The three allocation schemes side by side

#dtable(
  caption: [Contiguous allocation, segmentation and paging compared. Use this table when an exam asks you to draw or contrast the three translations: the key structural difference is what the table entry stores and whether the offset is translated.],
  columns: (0.82fr, 1.15fr, 1.25fr, 1.28fr),
  header: ("Aspect", "Contiguous allocation", "Segmentation", "Paging"),
  rows: (
    (
      [Logical address],
      [a single number `A`],
      [pair `(s, d)`: segment number + offset],
      [pair `(p, d)`: page number + offset],
    ),
    (
      [Allocation unit],
      [one variable-sized block per process],
      [several variable-sized segments],
      [several fixed-size pages (frames)],
    ),
    (
      [Table entry],
      [no table — just the *relocation/base* register and *limit* register],
      [segment table entry: *base* and *limit* (+ protection/valid bit)],
      [page table entry: *frame number* (+ protection/valid bit); frame size is implicit],
    ),
    (
      [Registers],
      [base (relocation) + limit],
      [STBR (table pointer) + STLR (number of segments)],
      [PTBR (table pointer) + PTLR (number of entries) (+ TLB)],
    ),
    (
      [Checks / traps],
      [`A < limit`; otherwise trap],
      [`s < STLR`; then `d < limit`; otherwise trap],
      [`p < PTLR` or valid bit = 1 (or TLB entry valid); else trap],
    ),
    (
      [Physical address],
      [`base + A`],
      [`base + d`],
      [`f × page size + d` (concatenate `f` and `d`)],
    ),
    (
      [Is the offset translated?],
      [the whole logical address is shifted by base],
      [*no* — offset `d` is added to base unchanged],
      [*no* — offset `d` is copied unchanged],
    ),
    (
      [Fragmentation],
      [external],
      [external (variable-size segments); no internal],
      [internal (last frame only); no external],
    ),
    (
      [Sharing],
      [difficult — whole process only],
      [per segment (reentrant code segment, protection bits)],
      [per page (reentrant code pages mapped read-only)],
    ),
  ),
  lbl: "tab-three-schemes",
)

#exam-note[
  *Drawing paging translation (Final 2023 Q5b · Final 2024 Q2.2b).* Draw the logical address as two fields `p` | `d`. Draw a *page table* (index → frame) with `PTBR` pointing at it and a check `p < PTLR` (or valid bit) branching to *trap*. An arrow from `p` selects entry `p`, which yields frame `f`. Draw the physical address as `f` | `d`, showing that `d` is *copied*, and write *physical address = f × page size + d*. Label *page number*, *offset*, *frame number*, and the page table. Do *not* draw a limit column in the page table and do not add `d` to `f`; the frame number replaces the page number, and the offset is unchanged.
]

#pitfall[
  *Paging traps.* (1) The offset is never translated — only the page number is. (2) Check the page number against *PTLR* (table length), not against the number of physical frames. (3) In a 64 KB memory with 1 KB pages, a frame number needs *6 bits*, not 16; the page table has only as many entries as the process has pages. (4) TLB hit = one memory access for data; miss = two (page table + data); no TLB = two memory accesses always. (5) Paging eliminates *external* fragmentation but still has *internal* fragmentation in the last frame (up to one frame − 1 byte). (6) Shared code must be *reentrant* (pure), the shared entries are read-only, and each process's data pages stay private. (7) `t_TLB + t_mem` is the hit cost; `t_TLB + 2t_mem` is the miss cost — if the TLB lookup is stated to be free, set `t_TLB = 0`.
]

#source-note[Sources: Silberschatz 9e §8.5 pp. 366–377 (Figures 8.10–8.16; paging hardware, TLB and EAT pp. 372–375, protection pp. 375–376, shared pages pp. 376–377) · Lecture 06 slides 35–51 (deck labels 8.35–8.51; TLB and EAT slides 44–46, protection slides 48–49, shared pages slides 50–51) · Lab 5 — Memory Management pp. 8–9 (paging worksheet) · Lab 6 — Memory Management slides 26–33 (paging and segmentation recipes).]

// =============================================================================
== 8.6 Structure of the Page Table

Straightforward paging hides a scaling problem. Consider a *32-bit* logical
address space with *4 KB pages* and *4-byte* page-table entries:

- The offset is $log_2 4096 = 12$ bits, so the page number is $32 - 12 = 20$ bits.
- The page table therefore has $2^20 = 1048576$ entries.
- At 4 bytes each, that is $1048576 times 4 = 4194304$ bytes = *4 MB per process*.

The OS would like to allocate this table *contiguously* in physical memory, which
is exactly what paging was meant to avoid — and most processes use only a tiny
corner of their 4 GB virtual address space. (If all 32 entry bits were available
for the frame number, the entry could identify $2^32$ frames; with 4 KB frames
that would address $2^44$ bytes, or 16 TB.) Three alternative organisations keep page tables manageable:
*hierarchical*, *hashed* and *inverted*.

=== 8.6.1 Hierarchical page tables

A *hierarchical* page table breaks the page number into pieces and uses one
table per piece. In *two-level paging*, the page number becomes `p1` (index into
the *outer page table*) and `p2` (index into an *inner page table*):

```
32-bit logical address:  | p1 : 10 bits | p2 : 10 bits | d : 12 bits |
                              |              |              |
                              v              v              |
                        outer page table   inner page table |
                        (page directory)   (one per region) |
                              |              |              |
                              +--- frame ----+-------> physical = frame × 4096 + d
```

The outer table's entry for `p1` points to the base of an inner table; the inner
table's entry for `p2` gives the frame number; the offset `d` is unchanged. The
point is not to reduce the *total* table size in the worst case — a process using
its whole address space still needs all the inner tables — but to avoid
allocating 4 MB contiguously for a process that uses a few regions: inner tables
are created only for regions that are actually used. The cost is memory accesses:
a TLB miss now walks *two* tables before fetching the data — *three* memory
accesses in total (outer, inner, data). More levels reduce the minimum
allocation further but add still more accesses.

Trace one address through both levels in @fig-hier-walk.

#fig(
  caption: [Two-level 32-bit paging walk (after Figures 8.17–8.18). Logical address `0x00403004` splits into `p1 = 1`, `p2 = 3`, `d = 4`. Index `p1 = 1` in the outer table (base in PTBR) to find the inner table at frame 500; index `p2 = 3` there to find frame 7; combine frame 7 with the unchanged offset 4: $7 times 4096 + 4 = 28676 =$ `0x7004`. Without a TLB this needs three memory accesses.],
  lbl: "fig-hier-walk",
)[
  #align(center)[#dtitle[LOGICAL ADDRESS 0x00403004 — 32 bits]]
  #v(2pt)
  #bits(
    (
      ("outer index p1 · bits 31–22", "p1 = 1", 10),
      ("inner index p2 · bits 21–12", "p2 = 3", 10),
      ("offset d · bits 11–0", "d = 4  (0x004)", 12),
    ),
    sc: o-blue,
    fill: c-proc,
  )
  #v(5pt)
  #grid(
    columns: (1fr, auto, 1.1fr, auto, 1.12fr, auto, 1fr),
    column-gutter: 4pt,
    align: horizon,
    [
      #align(center)[#dtitle[OUTER PAGE TABLE · PTBR]]
      #v(2pt)
      #grid(
        columns: (1fr, 1.2fr),
        gutter: 2pt,
        cellblk("idx", fill: c-soft, size: 7.2pt, h: 14pt),
        cellblk("points to", fill: c-soft, size: 7.2pt, h: 14pt),

        cellblk("0", fill: white, size: 7.6pt, h: 14pt),
        cellblk("—", fill: white, size: 7.4pt, h: 14pt),

        cellblk(
          "1",
          fill: c-new,
          sc: o-rust,
          tc: o-rust,
          weight: "bold",
          size: 7.8pt,
          h: 15pt,
        ),
        cellblk("inner table", fill: c-new, sc: o-rust, size: 7.4pt, h: 15pt),

        cellblk("2", fill: white, size: 7.6pt, h: 14pt),
        cellblk("—", fill: white, size: 7.4pt, h: 14pt),

        cellblk("3", fill: white, size: 7.6pt, h: 14pt),
        cellblk("—", fill: white, size: 7.4pt, h: 14pt),
      )
    ],
    farr(label: [p1 = 1]),
    [
      #align(center)[#dtitle[INNER TABLE · FRAME 500]]
      #v(2pt)
      #grid(
        columns: (1fr, 1.2fr),
        gutter: 2pt,
        cellblk("idx", fill: c-soft, size: 7.2pt, h: 14pt),
        cellblk("frame", fill: c-soft, size: 7.2pt, h: 14pt),

        cellblk("0", fill: white, size: 7.6pt, h: 14pt),
        cellblk("3", fill: white, size: 7.6pt, h: 14pt),

        cellblk("1", fill: white, size: 7.6pt, h: 14pt),
        cellblk("12", fill: white, size: 7.6pt, h: 14pt),

        cellblk("2", fill: white, size: 7.6pt, h: 14pt),
        cellblk("2", fill: white, size: 7.6pt, h: 14pt),

        cellblk(
          "3",
          fill: c-new,
          sc: o-rust,
          tc: o-rust,
          weight: "bold",
          size: 7.8pt,
          h: 15pt,
        ),
        cellblk(
          "7",
          fill: c-new,
          sc: o-rust,
          tc: o-rust,
          weight: "bold",
          size: 7.8pt,
          h: 15pt,
        ),
      )
    ],
    farr(label: [p2 = 3]),
    panel(
      title: [FRAME 7 + OFFSET 4],
      fill: c-soft,
      sc: o-rule,
      pad: 5pt,
      size: 8.2pt,
    )[
      #align(center)[
        #dtxt(size: 8.2pt)[$"physical" = 7 times 4096 + 4$] \
        #v(1pt)
        #dtxt(size: 8.2pt)[$= 28676$] \
        #v(1pt)
        #mono("= 0x7004", size: 9pt, fill: o-rust)
      ]
    ],
  )
  #v(4pt)
  #align(center)[#dtitle[PHYSICAL ADDRESS 0x00007004]]
  #v(2pt)
  #bits(
    (
      ("frame f = 7 · upper 20 bits", "0x00007", 20),
      ("offset d = 4 · lower 12 bits", "0x004", 12),
    ),
    sc: o-rust,
    fill: c-new,
  )
]

Compare the outer-table sizes in @tab-hier-splits before choosing how many levels to use.

#dtable(
  caption: [Hierarchical address splits. The page size fixes the offset; the remaining bits are divided among levels. With 4-byte entries, 10 index bits select a 4 KB table. That table occupies one 4 KB page, or four 1 KB pages in the lecture variant. The VAX uses four sections and a distinct table layout.],
  columns: (1.35fr, 0.55fr, 0.72fr, 0.78fr, 0.78fr, 0.68fr, 1.15fr),
  header: (
    "System",
    "page size",
    "split (high → low)",
    "outer table",
    "inner table",
    "levels",
    "TLB-miss memory accesses",
  ),
  rows: (
    (
      [32-bit, book example],
      [4 KB],
      [10 | 10 | 12],
      [4 KB],
      [4 KB],
      [2],
      [3: outer + inner + data],
    ),
    (
      [32-bit, lecture variant],
      [1 KB],
      [12 | 10 | 10],
      [16 KB],
      [4 KB],
      [2],
      [3],
    ),
    ([64-bit, two levels], [4 KB], [42 | 10 | 12], [16 TB], [4 KB], [2], [3]),
    (
      [64-bit, three levels],
      [4 KB],
      [32 | 10 | 10 | 12],
      [16 GB],
      [4 KB],
      [3],
      [4],
    ),
    ([DEC VAX], [512 B], [2 | 21 | 9], [4 entries], [8 MB × 4], [2], [3]),
  ),
  lbl: "tab-hier-splits",
)

#pitfall[
  *Hierarchical paging — read the split from the right.* The *offset* is always the low-order $log_2("page size")$ bits. For a 32-bit address with 4 KB pages, the offset is 12 bits and $32 - 12 = 20$ bits remain. Two-level paging splits those 20 page-number bits as `10 | 10`, giving the 32-bit layout `10 | 10 | 12`. With 1 KB pages the offset shrinks to 10 bits, so 22 page-number bits are split as `12 | 10 | 10`. Review questions often show a split that is *not* the one you memorised — derive the offset first. Also: a two-level walk costs *three* memory accesses on a TLB miss, not two.
]

=== 8.6.2 Hashed page tables

A *hashed page table* handles large, sparse address spaces — common when virtual
addresses exceed 32 bits. The virtual page number `p` is fed through a hash
function; the result is an index into a hash table whose buckets are *chains* of
entries. Each entry stores three items: the *virtual page number*, the mapped
*page frame number*, and a *pointer to the next entry* in the bucket's chain. To
translate `(p, d)`, hash `p`, walk that bucket's chain comparing stored virtual
page numbers, and on a match take the frame from that entry; the offset `d` is
then joined unchanged. If no entry matches, the reference is illegal (or triggers
a page fault in a virtual-memory system). A *clustered page table* is a variant
for 64-bit spaces: one entry covers a cluster of contiguous pages (for example
16 pages), which benefits sparse address spaces whose accesses have locality.
The scan of a chain is sequential, so long chains are slower than a single table
index; this is the time-space trade-off hashed tables accept in exchange for
proportionality to the *resident* pages rather than the size of the address
space.

In @fig-hashed, two pages hash to the same bucket; the full page number decides which entry matches.

#fig(
  caption: [Hashed page table (after Figure 8.19) on the running 12-page example with hash function `h(p) = p mod 4`. Virtual page 4 hashes to bucket 0. The chain there holds VPN 8 (frame 33) → VPN 4 (frame 7) → VPN 0 (frame 5); comparing each entry in order, VPN 8 misses and VPN 4 matches, giving frame 7 → physical = $7 times 1024 + d$. The other buckets show their full chains for pages 1, 5, 9 (bucket 1), 2, 6, 10 (bucket 2) and 3, 7, 11 (bucket 3).],
  lbl: "fig-hashed",
)[
  #grid(
    columns: (0.85fr, auto, 1.15fr, auto, 1.15fr),
    column-gutter: 5pt,
    align: horizon,
    node(
      "CPU",
      [logical \ #mono("p = 4, d")],
      fill: c-proc,
      sc: o-blue,
      size: 8.2pt,
    ),
    farr(),
    block(
      width: 100%,
      fill: c-new,
      stroke: 0.75pt + o-rust,
      radius: 3pt,
      inset: (x: 5pt, y: 4pt),
    )[
      #align(center)[
        #text(
          font: "DejaVu Sans",
          size: 8pt,
          weight: "bold",
          fill: o-rust,
        )[HASH FUNCTION]
        #v(1pt)
        #mono("h(p) = p mod 4", size: 9pt)
        #v(1pt)
        #dtxt(size: 8pt, fill: o-rust)[h(4) = 0 → bucket 0]
      ]
    ],
    farr(),
    panel(
      title: [WALK BUCKET 0],
      fill: c-soft,
      sc: o-rule,
      pad: 5pt,
      size: 8pt,
    )[
      #align(center)[
        #dtxt(size: 8pt)[entry 1: VPN 8 ≠ 4 → follow pointer] \
        #dtxt(size: 8pt)[entry 2: VPN 4 = 4 → *match, frame 7*] \
        #dtxt(size: 8pt)[physical $= 7 times 1024 + d$]
      ]
    ],
  )
  #v(5pt)
  #let chain(header, entries, hi: false) = block(width: 100%)[
    #align(center)[#text(
      font: "DejaVu Sans",
      size: 8pt,
      weight: "bold",
      fill: if hi { o-rust } else { o-blue },
    )[#header]]
    #v(2pt)
    #grid(
      columns: (1fr,), gutter: 1pt,
      ..entries
        .enumerate()
        .map(((index, (vpn, frame))) => {
          let match = hi and vpn == 4
          let entry = block(
            width: 100%,
            height: 18pt,
            fill: if match { c-new } else { c-proc },
            stroke: if match { 0.85pt + o-rust } else { 0.65pt + o-blue },
            radius: 2pt,
            inset: (x: 2pt, y: 1pt),
          )[
            #align(center + horizon)[
              #text(
                font: "DejaVu Sans Mono",
                size: 7.9pt,
                weight: if match { "bold" } else { "medium" },
                fill: if match { o-rust } else { o-ink },
              )[VPN #vpn → frame #frame]
            ]
          ]
          if index == entries.len() - 1 {
            (entry,)
          } else {
            (entry, align(center, text(size: 9pt, fill: o-muted)[↓]))
          }
        })
        .flatten(),
    )
  ]
  #grid(
    columns: (1fr, 1fr, 1fr, 1fr),
    column-gutter: 7pt,
    chain("BUCKET 0 — MATCH", ((8, 33), (4, 7), (0, 5)), hi: true),
    chain("BUCKET 1", ((9, 12), (5, 19), (1, 9))),
    chain("BUCKET 2", ((10, 41), (6, 26), (2, 2))),
    chain("BUCKET 3", ((11, 8), (7, 3), (3, 14))),
  )
  #v(4pt)
  #panel(fill: c-soft, sc: o-rule, pad: 4pt, size: 8pt)[
    #align(center)[#dtxt(
      size: 8pt,
    )[each entry stores *(virtual page number, frame number, next pointer)*; the TLB caches the final (VPN → frame) pair so repeated references skip the chain walk]]
  ]
]

=== 8.6.3 Inverted page tables

Instead of one table *per process* sized by the logical address space, an
*inverted page table* has exactly *one entry for every physical frame* in the
machine. The entry at index `i` describes what occupies frame `i`: it stores the
*process id* (acting as an address-space identifier), the *page number* of that
process mapped there, and control bits. There is one table for the whole system,
so its size depends on *physical memory*, not on how many processes exist or how
large their virtual address spaces are.

The price is lookup. A logical address `(pid, p, d)` no longer indexes the table
directly; the hardware must *search* the table for the entry whose process id is
`pid` and whose page number is `p`. The position `i` of that entry *is* the frame
number, so physical address $= i times "page size" + d$. A linear search would be
far too slow, so systems use a *hash table* to limit the search to one or a few
entries and rely on the *TLB* to cache recent translations; every hash probe that
misses costs an extra memory access. Sharing is also awkward: because each
physical frame has exactly one entry, mapping one frame into several processes
requires extra structures. Inverted tables appear in 64-bit UltraSPARC and
PowerPC systems (and IBM's RT).

In @fig-inverted, the matching row number is the result of the lookup.

#fig(
  caption: [Inverted page table for a 6-frame, 1 KB-page system. Each row is a physical frame: frame 0 holds (P2, page 1), frame 1 (P1, page 0), frame 2 (P3, page 0), frame 3 (P1, page 2), frame 4 (P2, page 0), frame 5 (P3, page 1). A request `(P1, page 2, offset 100)` matches row 3, so physical = $3 times 1024 + 100 = 3172$. A request for `(P2, page 3)` has no matching row → trap.],
  lbl: "fig-inverted",
)[
  #grid(
    columns: (0.95fr, auto, 1.5fr, auto, 1fr),
    column-gutter: 5pt,
    align: horizon,
    [
      #panel(title: [REQUEST], fill: c-proc, sc: o-blue, pad: 5pt, size: 8.2pt)[
        #align(center)[
          #mono("pid = P1", size: 9pt) \
          #mono("p = 2", size: 9pt) \
          #mono("d = 100", size: 9pt) \
          #v(2pt)
          #dtxt(size: 7.8pt)[search for *(P1, 2)*]
        ]
      ]
    ],
    farr(label: [search]),
    [
      #grid(
        columns: (0.55fr, 0.55fr, 0.55fr, 0.65fr),
        gutter: 2pt,
        cellblk("frame i", fill: c-soft, size: 7.4pt, h: 15pt),
        cellblk("process", fill: c-soft, size: 7.4pt, h: 15pt),
        cellblk("page", fill: c-soft, size: 7.4pt, h: 15pt),
        cellblk("control", fill: c-soft, size: 7.4pt, h: 15pt),

        cellblk("0", fill: white, size: 7.8pt, h: 17pt),
        cellblk("P2", fill: white, size: 7.8pt, h: 17pt),
        cellblk("1", fill: white, size: 7.8pt, h: 17pt),
        cellblk("valid", fill: white, size: 7.2pt, h: 17pt),

        cellblk("1", fill: white, size: 7.8pt, h: 17pt),
        cellblk("P1", fill: white, size: 7.8pt, h: 17pt),
        cellblk("0", fill: white, size: 7.8pt, h: 17pt),
        cellblk("valid", fill: white, size: 7.2pt, h: 17pt),

        cellblk("2", fill: white, size: 7.8pt, h: 17pt),
        cellblk("P3", fill: white, size: 7.8pt, h: 17pt),
        cellblk("0", fill: white, size: 7.8pt, h: 17pt),
        cellblk("valid", fill: white, size: 7.2pt, h: 17pt),

        cellblk(
          "3",
          fill: c-new,
          sc: o-rust,
          tc: o-rust,
          weight: "bold",
          size: 7.9pt,
          h: 18pt,
        ),
        cellblk(
          "P1",
          fill: c-new,
          sc: o-rust,
          tc: o-rust,
          weight: "bold",
          size: 7.9pt,
          h: 18pt,
        ),
        cellblk(
          "2",
          fill: c-new,
          sc: o-rust,
          tc: o-rust,
          weight: "bold",
          size: 7.9pt,
          h: 18pt,
        ),
        cellblk("valid", fill: c-new, sc: o-rust, size: 7.2pt, h: 18pt),

        cellblk("4", fill: white, size: 7.8pt, h: 17pt),
        cellblk("P2", fill: white, size: 7.8pt, h: 17pt),
        cellblk("0", fill: white, size: 7.8pt, h: 17pt),
        cellblk("valid", fill: white, size: 7.2pt, h: 17pt),

        cellblk("5", fill: white, size: 7.8pt, h: 17pt),
        cellblk("P3", fill: white, size: 7.8pt, h: 17pt),
        cellblk("1", fill: white, size: 7.8pt, h: 17pt),
        cellblk("valid", fill: white, size: 7.2pt, h: 17pt),
      )
    ],
    farr(label: [row i = 3]),
    [
      #panel(
        title: [RESULT],
        fill: o-green-soft,
        sc: o-green,
        title-sc: o-green,
        pad: 5pt,
        size: 8pt,
      )[
        #align(center)[
          #dtxt(size: 8.1pt)[frame = row index = 3] \
          #dtxt(size: 8.1pt)[physical $= 3 times 1024 + 100$] \
          #v(1pt)
          #mono("= 3,172", size: 9.5pt, fill: o-green) \
          #v(3pt)
          #dtxt(size: 7.8pt, fill: o-rust)[*(P2, page 3) → no row → trap*]
        ]
      ]
    ],
  )
]

=== 8.6.4 Oracle SPARC Solaris (book-only)

The textbook closes with a real 64-bit example that is *not on the Lecture 06
slides*. SPARC Solaris uses *two* hashed page tables: one for the kernel and one
for all user processes. Its entries represent *contiguous virtual areas* (a base
plus a span) rather than a single page, and the TLB holds *translation table
entries (TTEs)*. A memory copy of recent TTEs, the *translation storage buffer
(TSB)*, lets a TLB miss be satisfied without entering the kernel. Only if the TSB
also misses does the kernel search the hash table, place the found TTE in the TSB
and TLB, and resume execution.

@fig-sparc separates a hardware-cache miss from a kernel lookup.

#fig(
  caption: [The SPARC Solaris translation path (book §8.6.4, not on the lecture slides). A TLB hit needs no table walk; a TLB miss is first checked in the TSB (a cache of translation table entries); only a TSB miss traps to the kernel, which searches the hashed page table and reloads the TSB/TLB.],
  lbl: "fig-sparc",
)[
  #grid(
    columns: (1fr, auto, 1fr, auto, 1fr, auto, 1.15fr),
    column-gutter: 4pt,
    align: horizon,
    node(
      "TLB",
      [translation table entries \ (TTEs) cached in hardware],
      fill: o-green-soft,
      sc: o-green,
      size: 8.1pt,
    ),
    farr(label: [miss]),
    node(
      "TSB",
      [in-memory cache of TTEs \ (translation storage buffer)],
      fill: c-tab,
      sc: o-rust,
      size: 8.1pt,
    ),
    farr(label: [miss]),
    node(
      "KERNEL",
      [interrupt: search the \ hashed page table],
      fill: c-new,
      sc: o-rust,
      size: 8.1pt,
    ),
    farr(),
    node(
      "RELOAD",
      [store TTE in TSB and TLB, \ then resume the instruction],
      fill: c-proc,
      sc: o-blue,
      size: 8.1pt,
    ),
  )
]

Use @tab-pt-structures to compare what determines each table’s size.

#dtable(
  caption: [Page-table structures compared. Choose by address-space size and how much the process actually uses: flat tables are simplest; hierarchical tables avoid a huge contiguous allocation; hashed tables scale with resident pages in very large spaces; inverted tables scale with physical frames but make lookup and sharing harder.],
  columns: (0.72fr, 1.25fr, 1.1fr, 1.05fr, 1.25fr),
  header: (
    "Structure",
    "Entry / what it indexes",
    "Size depends on",
    "Lookup cost",
    "Trade-off and examples",
  ),
  rows: (
    (
      [*Single-level (flat)*],
      [one PTE per logical page; indexed directly by page number],
      [size of the *logical address space* of each process (4 MB for 32-bit, 4 KB pages, 4 B PTE)],
      [one table access per reference (plus the data access)],
      [simplest; forces a large *contiguous* table per process even when most of the space is unused; TLB hides the accesses, not the memory cost],
    ),
    (
      [*Hierarchical*],
      [outer index → inner table → frame; inner tables created on demand],
      [used regions of the address space + table depth],
      [one memory access per level, then the data access (2 levels → 3 accesses on a TLB miss)],
      [avoids one huge contiguous table; more levels needed for 64-bit addresses and each level adds an access; DEC VAX, UltraSPARC],
    ),
    (
      [*Hashed*],
      [hash of virtual page number → bucket chain of (VPN, frame, next pointer)],
      [number of *resident* pages (hash table plus chains)],
      [hash + chain walk comparing VPNs],
      [good for address spaces > 32 bits and sparse use; clustered tables map ~16 contiguous pages per entry to shorten chains],
    ),
    (
      [*Inverted*],
      [one entry per *physical frame*; stores (process id, page number, control)],
      [*physical memory* — independent of number of processes and of address-space size],
      [search the table; real systems hash to one or a few entries and cache hits in the TLB],
      [small table, but slower lookup and difficult sharing (one frame belongs to one entry); UltraSPARC, PowerPC, IBM RT],
    ),
  ),
  lbl: "tab-pt-structures",
)

#source-note[Sources: Silberschatz 9e §8.6 pp. 378–383 (Figures 8.17–8.20: hierarchical pp. 378–380, hashed pp. 380–381, inverted pp. 381–382, Oracle SPARC Solaris pp. 382–383) · Lecture 06 slides 52–61 (deck labels 8.52–8.61: hierarchical, hashed and inverted page tables) · §8.6.4 (Oracle SPARC Solaris) is in the book only and is not on the lecture slides.]

// =============================================================================
== Exam focus

Chapter 8 is examined two ways. First, a *large drawing question* asks you to
illustrate, by drawing only, the logical-to-physical translation for three
schemes — contiguous allocation, paging and segmentation (Final 2023 Q5, 9 marks;
Final 2024 Q2.2, 10 marks). Second, objective questions test definitions and
calculations: paging arithmetic (Final 2023 Q3.65–67), base/limit and register
roles, fragmentation, dynamic loading versus dynamic linking, TLB and EAT
calculations (Final 2025 Q3, 5 marks), and page-table structures. @tab-exam-map
lists the Chapter 8 items in the question bank; the wording below is paraphrased
by topic, no official answer key is present in the corpus, and every numerical
answer has been recomputed.

#dtable(
  caption: [Chapter 8 exam map, verified against the actual question records in `bank.json` and `exams/os/index.json`. Coverage is concentrated in Final 2023, Final 2024 and Final 2025; no substantive Chapter 8 midterm item exists. Marks are as recorded on each question.],
  columns: (1.0fr, 0.85fr, 1.85fr, 1.12fr),
  header: (
    "Exam item",
    "Format / marks",
    "What it asks (paraphrased)",
    "Review",
  ),
  rows: (
    (
      [Final 2023 Q5 a–c],
      [drawing · 9 marks],
      [draw-only logical→physical translation for (a) contiguous allocation, (b) paging, (c) segmentation — label addresses, registers/tables, checks, paths and traps],
      [§8.3.1, §8.5.1, §8.4.1; @fig-exam-three-sketches; @tab-three-schemes],
    ),
    (
      [Final 2024 Q2.2 a–c],
      [drawing · 10 marks],
      [the same three drawings: contiguous (base + limit), paging (page table + offset), segmentation (segment table + STLR)],
      [same as above],
    ),
    (
      [Final 2025 Q3],
      [calculation · 5 marks],
      [TLB EAT given hit ratio 90%, TLB access 20 ns and main-memory access 100 ns],
      [§8.5.3; @tab-eat: $0.9(120) + 0.1(220) = 130$ ns],
    ),
    (
      [Final 2023 Q3.65–67],
      [3 × 1.5 = 4.5 marks],
      [64 KB memory in 16 frames, 12 KB kernel: page size, offset bits, maximum resident pages of one process],
      [§8.5.1; drill below: 4 KB, 12 bits, 13 pages],
    ),
    (
      [Final 2025 Q1 #5–6, #8],
      [T/F · 1.5 marks],
      [base/limit registers protect processes; paging eliminates *all* fragmentation (false); segmentation is primarily designed to eliminate external fragmentation (false)],
      [§8.1.1, §8.3.3, §8.4.1, §8.5.1],
    ),
    (
      [Final 2025 Q2 #33–38],
      [MCQ · 3 marks],
      [non-contiguous physical allocation (paging); best-fit leaves small unusable holes; small pages reduce internal fragmentation; largest-hole strategy (worst-fit); reentrant code is shareable; maximum internal fragmentation = F − 1 bytes],
      [§8.3.2–8.3.3, §8.4.4, §8.5.1, §8.5.5],
    ),
    (
      [Final 2023 Q1.12–18],
      [T/F · 3.5 marks],
      [limit check before base add; compaction reduces external fragmentation; segment table maps 2-D logical to 1-D physical; STLR is *not* the table pointer; segmentation user view / paging system view; TLB fixes double memory access; paging removes external while segmentation removes internal fragmentation],
      [§8.1.1, §8.3.3, §8.4.1, §8.5],
    ),
    (
      [Final 2023 Q2.47–49, 51, 58],
      [MCQ · 2.5 marks],
      [logical vs physical address; benefit of dynamic loading; drawback of contiguous allocation; purpose of the TLB; definition of internal fragmentation],
      [§8.1.3, §8.1.4, §8.3.3, §8.5.1],
    ),
    (
      [Final 2024 Q1 #9–23],
      [MCQ · 7.5 marks],
      [base/limit, dynamic linking for shared libraries, paging and external fragmentation, best-fit leftover, fixed-size blocks in paging, holes, internal-fragmentation arithmetic, relocation register, TLB caching PTEs, logical vs physical, dynamic loading, dynamic linking timing, 50-percent rule, STLR = segment count, inverted-table trade-off],
      [§8.1–§8.6; use @tab-rapid-fire],
    ),
    (
      [Midterms / Labs],
      [— / practice],
      [no substantive midterm item; Labs 5 and 6 practise first-fit/best-fit/worst-fit and the same paging/segmentation translation recipes],
      [§8.3–§8.5],
    ),
  ),
  lbl: "tab-exam-map",
)

=== The three drawings — a mark-by-mark recipe

@fig-exam-three-sketches shows the three sketches you should be able to produce
from memory. Each is a hardware block diagram, not prose: boxes for CPU, registers
and tables; arrows for addresses; diamonds or labelled boxes for tests; and
explicit trap branches.

#fig(
  caption: [The three exam sketches side by side. Left — contiguous allocation: check `A < limit`, then add the base/relocation register; no page or segment table. Centre — paging: split `(p, d)`, check `p < PTLR` or valid bit, index the page table for frame `f`, copy `d` unchanged. Right — segmentation: split `(s, d)`, check `s < STLR`, index the segment table for `(base, limit)`, check `d < limit`, then add `base + d`. Each has its own trap branch.],
  lbl: "fig-exam-three-sketches",
)[
  #let stepbox(txt, fill, sc, size: 8pt) = block(
    width: 100%,
    fill: fill,
    stroke: 0.75pt + sc,
    radius: 3pt,
    inset: (x: 4pt, y: 4pt),
  )[#align(center)[#text(font: "DejaVu Sans", size: size)[#txt]]]
  #let down(label: none) = box(width: 100%)[
    #align(center)[
      #if label != none [#text(
          font: "DejaVu Sans",
          size: 7.4pt,
          fill: o-muted,
        )[#label] #h(1pt)]
      #text(size: 11pt, fill: o-muted)[↓]
    ]
  ]
  #let reject = text(size: 8pt, fill: o-rust, weight: "bold")[No → trap to OS]
  #grid(
    columns: (1fr, 1fr, 1fr),
    column-gutter: 8pt,
    [
      #block(
        width: 100%,
        fill: c-proc,
        stroke: 0.75pt + o-blue,
        radius: 3pt,
        inset: (x: 4pt, y: 4pt),
      )[
        #align(center)[#text(
          font: "DejaVu Sans",
          size: 8.2pt,
          weight: "bold",
          fill: o-blue,
        )[(a) CONTIGUOUS ALLOCATION]]
      ]
      #v(4pt)
      #stepbox([CPU emits logical address #mono("A")], c-proc, o-blue)
      #down()
      #stepbox([Compare `A < limit`? \ #reject], c-new, o-rust, size: 8pt)
      #down(label: [yes])
      #stepbox(
        [physical = #mono("A + base") \ relocation/base register],
        o-green-soft,
        o-green,
        size: 7.9pt,
      )
      #down()
      #stepbox([physical address → memory], c-proc, o-blue)
    ],
    [
      #block(
        width: 100%,
        fill: c-tab,
        stroke: 0.75pt + o-rust,
        radius: 3pt,
        inset: (x: 4pt, y: 4pt),
      )[
        #align(center)[#text(
          font: "DejaVu Sans",
          size: 8.2pt,
          weight: "bold",
          fill: o-rust,
        )[(b) PAGING]]
      ]
      #v(4pt)
      #stepbox(
        [CPU emits logical #mono("p | d") \ page number + offset],
        c-proc,
        o-blue,
      )
      #down()
      #stepbox([Check `p < PTLR`? \ #reject], c-new, o-rust, size: 8pt)
      #down(label: [yes])
      #stepbox(
        [`PTBR` → page table \ Index with `p` → frame `f`],
        c-tab,
        o-rust,
        size: 8pt,
      )
      #down()
      #stepbox(
        [Physical `f | d` → memory \ Copy offset `d` unchanged],
        o-green-soft,
        o-green,
        size: 8pt,
      )
    ],
    [
      #block(
        width: 100%,
        fill: c-data,
        stroke: 0.75pt + rgb("#5b4a86"),
        radius: 3pt,
        inset: (x: 4pt, y: 4pt),
      )[
        #align(center)[#text(
          font: "DejaVu Sans",
          size: 8.2pt,
          weight: "bold",
          fill: rgb("#5b4a86"),
        )[(c) SEGMENTATION]]
      ]
      #v(4pt)
      #stepbox(
        [CPU emits logical #mono("(s, d)") \ segment number + offset],
        c-proc,
        o-blue,
      )
      #down()
      #stepbox([Check `s < STLR`? \ #reject], c-new, o-rust, size: 8pt)
      #down(label: [yes])
      #stepbox(
        [`STBR` → segment table \ Entry `s` gives `base, limit`],
        c-tab,
        o-rust,
        size: 8pt,
      )
      #down()
      #stepbox([Check `d < limit`? \ #reject], c-new, o-rust, size: 8pt)
      #down(label: [yes])
      #stepbox(
        [physical = #mono("base + d") → memory],
        o-green-soft,
        o-green,
        size: 8pt,
      )
    ],
  )
]

#panel(
  title: [SPENDING THE 9–10 MARKS — A TEMPLATE FOR EACH DRAWING],
  fill: o-blue-soft,
  sc: o-blue,
  title-sc: o-blue,
  pad: 7pt,
  size: 8.4pt,
)[
  #grid(
    columns: (1fr, 1fr),
    column-gutter: 12pt,
    [
      #text(font: "DejaVu Sans", size: 8.4pt)[
        *1.* Draw a CPU box and the *logical address* in the right shape: one field `A` for contiguous; `p | d` for paging; `(s, d)` for segmentation. \
        *2.* Draw the registers and name them: *base/relocation* and *limit*; *PTBR* and *PTLR* (or valid bit); *STBR* and *STLR*. \
        *3.* Draw the *table* only where one exists. Paging: page table (index → frame), no limit column. Segmentation: segment table (index → base | limit). Contiguous: no table. \
      ]
    ],
    [
      #text(font: "DejaVu Sans", size: 8.4pt)[
        *4.* Draw every *check* and both outcomes: pass (`yes`) continues; fail (`no`) branches to a labelled *trap to OS*. Contiguous checks `A < limit`; paging checks `p < PTLR`/valid; segmentation checks `s < STLR` *and* `d < limit`. \
        *5.* Show the *physical address formula*: `base + A`; `f × page size + d` with `d` copied unchanged; `base + d` with `d` unchanged. \
        *6.* Give each part its own equal-sized sketch; circle the answer and label the physical range or formula. \
      ]
    ],
  )
]

=== Calculation drill: paging arithmetic in the Final 2023 style

Final 2023 Q3.65–67 gives *64 KB of physical memory partitioned into 16 frames*
and a *12 KB kernel* that reserves frames. Work in four steps:

#block(width: 100%, fill: c-soft, stroke: 0.7pt + o-rule, radius: 3pt, inset: (
  x: 8pt,
  y: 6pt,
))[
  #grid(
    columns: (1fr, 1fr, 1fr, 1fr),
    column-gutter: 8pt,
    ..(
      panel(
        title: [1 · PAGE SIZE],
        fill: white,
        sc: o-blue,
        pad: 4pt,
        size: 8.2pt,
      )[$64 "KB" div 16 =$ *4 KB* per frame = page size],
      panel(
        title: [2 · OFFSET BITS],
        fill: white,
        sc: o-rust,
        pad: 4pt,
        size: 8.2pt,
      )[$log_2 4096 =$ *12 bits* (addresses 0 … 4,095)],
      panel(
        title: [3 · KERNEL FRAMES],
        fill: white,
        sc: o-rust,
        pad: 4pt,
        size: 8.2pt,
      )[$12 "KB" div 4 "KB" =$ *3 frames* reserved],
      panel(
        title: [4 · RESIDENT PAGES],
        fill: o-green-soft,
        sc: o-green,
        pad: 4pt,
        size: 8.2pt,
      )[$16 - 3 =$ *13 frames → 13 pages* maximum],
    ),
  )
]

#panel(fill: o-blue-soft, sc: o-blue, pad: 6pt, size: 8.3pt)[
  *Shortcuts to write down before you start.* Page size = physical memory ÷ number of frames. Offset bits = $log_2("page size")$. Frame-number bits = $log_2("number of frames")$. Kernel frames = $ceil("kernel size" slash "page size")$ (use `ceil` if the kernel is not an exact multiple). Maximum resident pages of one process = total frames − frames reserved by the kernel and other processes. This is a *physical-memory* limit, not the total number of pages a process can have in its virtual address space. Also never confuse *offset bits* (12 here) with *frame-number bits* (4 here): the 16-bit physical address of this 64 KB machine is 4 frame bits + 12 offset bits.
]

Try the other setups in @tab-drill before reading the last column.

#dtable(
  caption: [Paging-arithmetic drill. The first row is the Final 2023 Q3.65–67 setup; the remaining rows are self-check variants. Page size = memory ÷ frames; offset bits = $log_2$ page size; kernel frames = $ceil$ kernel ÷ page size; maximum resident pages = frames − kernel frames.],
  columns: (1.15fr, 0.72fr, 0.62fr, 0.68fr, 0.65fr, 0.72fr, 1.0fr),
  header: (
    "Setup",
    "memory",
    "frames",
    "kernel",
    "page size",
    "offset bits",
    "maximum resident pages",
  ),
  rows: (
    (
      [*Final 2023 style*],
      [64 KB],
      [16],
      [12 KB],
      [4 KB],
      [12],
      [16 − 3 = *13*],
    ),
    ([Variant A], [32 KB], [8], [12 KB], [4 KB], [12], [8 − 3 = *5*]),
    ([Variant B], [64 KB], [32], [6 KB], [2 KB], [11], [32 − 3 = *29*]),
    ([Check yourself], [128 KB], [32], [20 KB], [4 KB], [12], [32 − 5 = *27*]),
  ),
  lbl: "tab-drill",
)

=== Rapid-fire recall

#dtable(
  caption: [Rapid-fire recall for objective questions. Cover the "one-line answer" column and say each answer before checking; these are the facts the Final 2023, Final 2024 and Final 2025 objective items keep returning to.],
  columns: (0.95fr, 2.0fr, 0.55fr),
  header: ("Prompt", "One-line answer", "Section"),
  rows: (
    (
      [Base vs limit],
      [Base (relocation) is *added* to the logical address; limit is a *length* that is *compared* first (`A < limit`, trap otherwise). Both loaded by OS on context switch.],
      [8.1.1],
    ),
    (
      [Logical vs physical address],
      [Logical/virtual address is generated by the CPU; physical address is seen by the memory unit and computed by the MMU under execution-time binding.],
      [8.1.3],
    ),
    (
      [Three binding times],
      [Compile time: absolute code, must recompile to move. Load time: relocatable code, must reload to move. Execution time: logical ≠ physical, MMU translates, process can be moved by changing the base.],
      [8.1.2],
    ),
    (
      [Dynamic loading vs dynamic linking],
      [Loading defers putting a routine in memory until called — *no OS support* needed. Linking defers resolving library routines via stubs — shared libraries need OS help when processes are protected.],
      [8.1.4–8.1.5],
    ),
    (
      [First / best / worst-fit],
      [First-fit = first adequate hole (fastest); best-fit = smallest adequate hole (smallest leftover, many tiny holes); worst-fit = largest hole (largest leftover, worst utilization).],
      [8.3.2],
    ),
    (
      [External vs internal fragmentation],
      [External: total free memory suffices but is non-contiguous (contiguous allocation, segmentation). Internal: waste inside an allocation larger than requested (fixed partitions, paging's last frame).],
      [8.3.3],
    ),
    (
      [Paging vs segmentation],
      [Paging: fixed-size pages/frames, system view, *no external* fragmentation, internal in last frame. Segmentation: variable-size logical units, user view, *external* fragmentation, no internal.],
      [8.4, 8.5],
    ),
    (
      [50-percent rule and compaction],
      [For N allocated blocks, about 0.5N is lost to fragmentation = *one-third* of memory unusable. Compaction gathers holes but requires execution-time relocation and I/O must be latched or buffered.],
      [8.3.3],
    ),
    (
      [Swapping],
      [Whole processes move between memory and backing store; transfer time = size ÷ rate; the textbook’s mobile examples avoid whole-process swapping.],
      [8.2],
    ),
    (
      [TLB and EAT],
      [TLB is an associative cache of page-table entries. Hit = `t_TLB + t_mem` (one data access); miss = `t_TLB + 2t_mem`; `EAT = α(t_TLB+t_mem) + (1−α)(t_TLB+2t_mem) = 2t_mem + t_TLB − α t_mem`; no TLB = `2t_mem`.],
      [8.5.2–8.5.3],
    ),
    (
      [Valid–invalid bit],
      [Valid = page belongs to the process's logical address space; invalid = reference traps (or, with virtual memory, page may be on disk).],
      [8.5.4],
    ),
    (
      [Hierarchical / hashed / inverted],
      [Hierarchical: split the page number, inner tables on demand, one extra access per level. Hashed: hash VPN → chain of (VPN, frame, next). Inverted: one entry per physical frame storing (pid, page), search/hash + TLB, sharing hard.],
      [8.6],
    ),
    (
      [Paging formulas],
      [Page size = $2^"offset"$; offset bits = $log_2$ page size; page-number bits = address bits − offset bits; physical = frame × page size + offset.],
      [8.5.1],
    ),
  ),
  lbl: "tab-rapid-fire",
)

#keypoint[
  *Last-minute checklist.*
  - Be able to draw all three translations from a blank page in under five minutes: contiguous (`A < limit`, then `+ base`), paging (`p | d`, page table → frame, concatenate `f | d`), segmentation (`s < STLR`, segment table `(base, limit)`, `d < limit`, then `base + d`). Label every register and both trap paths.
  - Write the EAT formula from memory and check units: with `t_mem = 100 ns`, `t_TLB = 20 ns` and hit ratio 0.90, the answer is 130 ns.
  - Recompute paging arithmetic in both directions: from memory and frames to page size and offset bits, and back from page size to memory/frame count. The Final 2023 drill answer is 4 KB, 12 offset bits and 13 resident pages.
  - Sort every statement into its box before answering: limit = length, base = added; STLR = number of segments, STBR = table pointer; paging removes *external* but keeps *internal* fragmentation; segmentation matches the programmer's view (it is not primarily an anti-fragmentation trick); dynamic loading needs no OS support, dynamic linking generally does.
]

#pitfall[
  *Objective-question word traps seen in the bank.* (1) "Eliminates *all* fragmentation" — paging removes external fragmentation only; the last frame still wastes up to `frame size − 1` bytes. (2) "STLR points to the segment table" — false; STBR points to the table, STLR is its length. (3) "Compaction reduces external fragmentation" — true, but only with execution-time dynamic relocation and careful I/O handling. (4) "Dynamic loading lets a program be larger than physical memory" — false without an unload mechanism; it avoids loading routines that are never called. (5) "Best-fit's problem is only its search time" — it also leaves many tiny unusable holes. (6) "Smaller pages give a smaller page table" — false; for the same address space, smaller pages mean *more* page-table entries (but less internal fragmentation).
]

#source-note[Exam references: `data/questions/os/bank.json` (58 Chapter 8 records, including Final 2023, Final 2024 and Final 2025 items) and `data/exams/os/index.json`; exam wording is paraphrased by topic and format. No official answer key is included in the corpus; all numerical answers were recomputed from the textbook/lecture definitions. Textbook/lecture citations throughout this guide follow Silberschatz 9e and Lecture 06 as noted in each section. · Chapter 8 records in the bank are concentrated in Final 2023 (16), Final 2024 (16) and Final 2025 (10); no midterm has a substantive Chapter 8 item.]
