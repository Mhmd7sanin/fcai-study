#import "../lib/os.typ": *

#show: os-guide-doc.with(
  chapter-label: "Chapter 9",
  title: "Virtual Memory",
  range: "Sections 9.1–9.6",
  description: "How demand paging, copy-on-write, page replacement, frame allocation and the working-set model let a program run without ever being fully in memory — with every frame trace counted fault by fault.",
  lectures: "Lecture 07",
  exam-matters: "Chapter 9 is examined two ways. Numeric page-replacement problems ask for page-fault counts — Final 2025's second printed Q3 is a 20-reference LRU/FIFO trace (LRU 12, FIFO 15); Final 2023 Q3.68–70 asks for LRU, FIFO and Optimal as three 1.5-mark items; Final 2024 Q2.4 asks for all three counts. Conceptual items include Final 2025 Q1 #2–3, #9 and Q2 #22, #39–40, alongside Final 2023 Q1 #1–11 and Q2 #50–57 and Final 2024 Q1 #24–37. They cover demand paging, copy-on-write, Belady's anomaly, second-chance/clock replacement, proportional allocation, global vs local replacement, working set and thrashing. EAT and proportional allocation also appear as short calculations.",
)

// ---- local helpers ----------------------------------------------------------
#let dtable(caption: none, columns: auto, header: (), rows: ()) = figure(
  kind: "table",
  supplement: [Table],
  caption: caption,
  data-table(columns: columns, header: header, rows: rows),
)

#let sm(txt) = text(font: "DejaVu Sans", size: 6.9pt, fill: o-muted)[#txt]

// Compact frame-trace table (one column per reference, one row per frame).
#let ftable(ref, frames, faults, victims: ()) = {
  let n = ref.len()
  let fc = frames.len()
  let cell(txt, fill: white, tc: o-ink, bold: false, sz: 6.2pt) = block(
    width: 100%, height: 15pt, inset: 0pt, radius: 1pt,
    fill: fill, stroke: 0.35pt + o-rule,
  )[#align(center + horizon)[#text(font: "DejaVu Sans", size: sz, fill: tc, weight: if bold { "bold" } else { "regular" })[#txt]]]
  let lab(txt, fill: white) = block(
    width: 100%, height: 15pt, inset: 0pt, radius: 1pt,
    fill: fill, stroke: 0.35pt + o-rule,
  )[#align(center + horizon)[#text(font: "DejaVu Sans", size: 5.6pt, weight: "bold", fill: o-blue)[#txt]]]
  let cells = ()
  // index row
  cells.push(lab("ref #"))
  for c in range(n) { cells.push(cell(str(c + 1), fill: o-blue-soft, tc: o-muted, sz: 5.4pt)) }
  // reference row
  cells.push(lab("page", fill: o-blue-soft))
  for c in range(n) { cells.push(cell(str(ref.at(c)), fill: o-blue-soft, tc: o-blue, bold: true, sz: 6.5pt)) }
  // frame rows
  for f in range(fc) {
    cells.push(lab("F" + str(f + 1)))
    for c in range(n) {
      let v = frames.at(f).at(c)
      let isnew = faults.at(c) and v != none and v == ref.at(c)
      cells.push(cell(
        if v == none { "·" } else { str(v) },
        fill: if isnew { o-warm } else { white },
        tc: if isnew { o-rust } else { o-ink },
        bold: isnew, sz: 6.4pt,
      ))
    }
  }
  // fault row
  cells.push(lab("fault?"))
  for c in range(n) {
    let fl = faults.at(c)
    cells.push(cell(
      if fl { "F" } else { "H" },
      fill: if fl { o-warm } else { o-green-soft },
      tc: if fl { o-rust } else { o-green },
      bold: true, sz: 6.3pt,
    ))
  }
  // victim row
  if victims.len() > 0 {
    cells.push(lab("victim"))
    for c in range(n) {
      let v = victims.at(c)
      cells.push(cell(if v == "" { "" } else { [×#v] }, tc: o-muted, sz: 5.8pt))
    }
  }
  grid(columns: (25pt,) + (1fr,) * n, gutter: 1pt, ..cells)
}

// Verify-your-numbers data (computed by a Python simulation of each algorithm).
// Own reference string (20 references, pages 0–7, 3 frames): FIFO 15, OPT 8, LRU 12 faults.
#let own-ref = (0, 3, 0, 5, 0, 5, 7, 0, 3, 1, 7, 0, 1, 2, 4, 2, 1, 6, 2, 4,)
#let own-fifo-frames = (
  (0, 0, 0, 0, 0, 0, 7, 7, 7, 1, 1, 1, 1, 2, 2, 2, 2, 6, 6, 6,),
  (none, 3, 3, 3, 3, 3, 3, 0, 0, 0, 7, 7, 7, 7, 4, 4, 4, 4, 2, 2,),
  (none, none, none, 5, 5, 5, 5, 5, 3, 3, 3, 0, 0, 0, 0, 0, 1, 1, 1, 4,),
)
#let own-fifo-faults = (true, true, false, true, false, false, true, true, true, true, true, true, false, true, true, false, true, true, true, true,)
#let own-fifo-victims = ("", "", "", "", "", "", "0", "3", "5", "7", "0", "3", "", "1", "7", "", "0", "2", "4", "1",)
#let own-opt-frames = (
  (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 2, 2, 2, 2, 2, 2, 2,),
  (none, 3, 3, 3, 3, 3, 3, 3, 3, 1, 1, 1, 1, 1, 1, 1, 1, 6, 6, 6,),
  (none, none, none, 5, 5, 5, 7, 7, 7, 7, 7, 7, 7, 7, 4, 4, 4, 4, 4, 4,),
)
#let own-opt-faults = (true, true, false, true, false, false, true, false, false, true, false, false, false, true, true, false, false, true, false, false,)
#let own-opt-victims = ("", "", "", "", "", "", "5", "", "", "3", "", "", "", "0", "7", "", "", "1", "", "",)
#let own-lru-frames = (
  (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 7, 7, 7, 2, 2, 2, 2, 2, 2, 2,),
  (none, 3, 3, 3, 3, 3, 7, 7, 7, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 4,),
  (none, none, none, 5, 5, 5, 5, 5, 3, 3, 3, 0, 0, 0, 4, 4, 4, 6, 6, 6,),
)
#let own-lru-faults = (true, true, false, true, false, false, true, false, true, true, true, true, false, true, true, false, false, true, false, true,)
#let own-lru-victims = ("", "", "", "", "", "", "3", "", "5", "7", "0", "3", "", "7", "0", "", "", "4", "", "1",)
// Belady string: 1,2,3,4,1,2,5,1,2,3,4,5 — FIFO 9 faults with 3 frames, 10 with 4 frames.
#let bel-ref = (1, 2, 3, 4, 1, 2, 5, 1, 2, 3, 4, 5,)
#let bel3-frames = (
  (1, 1, 1, 4, 4, 4, 5, 5, 5, 5, 5, 5,),
  (none, 2, 2, 2, 1, 1, 1, 1, 1, 3, 3, 3,),
  (none, none, 3, 3, 3, 2, 2, 2, 2, 2, 4, 4,),
)
#let bel3-faults = (true, true, true, true, true, true, true, false, false, true, true, false,)
#let bel3-victims = ("", "", "", "1", "2", "3", "4", "", "", "1", "2", "",)
#let bel4-frames = (
  (1, 1, 1, 1, 1, 1, 5, 5, 5, 5, 4, 4,),
  (none, 2, 2, 2, 2, 2, 2, 1, 1, 1, 1, 5,),
  (none, none, 3, 3, 3, 3, 3, 3, 2, 2, 2, 2,),
  (none, none, none, 4, 4, 4, 4, 4, 4, 3, 3, 3,),
)
#let bel4-faults = (true, true, true, true, false, false, true, true, true, true, true, true,)
#let bel4-victims = ("", "", "", "", "", "", "1", "2", "3", "4", "5", "1",)
// Working-set reference sequence (24 references) used in the working-set figure.
#let ws-ref = (1, 5, 1, 2, 3, 1, 5, 2, 3, 5, 1, 2, 4, 0, 4, 6, 4, 0, 6, 4, 0, 4, 6, 0,)

// =============================================================================
== 9.1 Background

Up to Chapter 8 the operating system worked under one basic requirement: *the instructions being executed must be in physical memory*. The simplest way to meet it is to place the entire logical address space of a process in physical memory. That works, but it has an expensive consequence: *a program can be no larger than physical memory*. Dynamic loading eases the restriction a little, yet it needs special precautions and extra work by the programmer.

Real programs do not need all of themselves at once:

- Programs carry code for unusual error conditions that is almost never executed.
- Arrays, lists and tables are usually allocated more memory than they use — an array declared 100 × 100 may never exceed 10 × 10 elements, and an assembler's symbol table may reserve 3,000 entries for a program that averages fewer than 200.
- Rarely used options and features may never run at all.
- Even when the whole program is needed, it is rarely needed *at the same time*.

If a program can run while only *partially* in memory, three benefits follow:

+ A program is no longer constrained by the amount of physical memory. Programmers can write for an extremely large *virtual address space*.
+ Each program uses less physical memory, so more programs can run at the same time — higher CPU utilization and throughput with no increase in response time or turnaround time.
+ Less I/O is needed to load or swap programs into memory, so each program runs faster.

#definition(title: "Virtual memory")[
  *Virtual memory* is the separation of the *logical memory* perceived by users from *physical memory*. Only part of a program needs to be in memory for execution, so the logical address space can be much larger than physical memory. Virtual memory also lets address spaces be shared by several processes and makes process creation more efficient. It is implemented by *demand paging* (the main subject of this chapter) or by *demand segmentation* (segments are brought in only when needed).
]

=== Virtual address space and physical memory

The *virtual address space* of a process is the logical view of how the process is stored: it usually starts at address 0 and runs through contiguous logical addresses up to some maximum `Max`. Internally, however, physical memory is organised as a collection of *page frames* of the same size as the pages, and the frames assigned to a process need not be contiguous. It is the job of the memory-management unit (MMU) to map logical pages to physical frames.

Two features of this logical view matter throughout the chapter:

- *Heap and stack grow toward each other.* The heap grows upward as dynamic allocation uses it; the stack grows downward through successive function calls. The large blank hole between them belongs to the virtual address space but needs physical frames only if the heap or stack actually grows. An address space with such holes is called a *sparse address space*; keeping the holes costs nothing physically and lets the heap, stack or dynamically linked libraries expand later.
- *Pages can be shared.* A system library can be mapped read-only into the virtual address space of every process that uses it, while the physical pages holding the library are shared by all of them (Figure 9.3 in the book). Processes can likewise share a memory region deliberately, and `fork()` can share the parent's pages with the child during process creation (the copy-on-write idea of §9.3).

#diagram(caption: [A sparse virtual address space of one process. Logical addresses run from 0 up to Max; the stack grows downward and the heap grows upward into a large hole that consumes no physical frames until it is used. A shared library (and a shared-memory region) can be mapped into the same space while its physical pages are shared with other processes.])[
  #let span(t, sub, fill: o-blue-soft, sc: o-blue, dash: false, ht: 24pt) = block(
    width: 100%, height: ht, inset: (x: 6pt, y: 2pt), radius: 2pt, fill: fill,
    stroke: if dash { (paint: sc, thickness: 0.7pt, dash: "dashed") } else { 0.75pt + sc },
  )[#align(left + horizon)[#text(font: "DejaVu Sans", size: 7.4pt, weight: "bold", fill: sc)[#t] #h(4pt) #text(font: "DejaVu Sans", size: 6.4pt, fill: o-muted)[#sub]]]
  #grid(
    columns: (1.15fr, 1fr),
    column-gutter: 14pt,
    [
      #grid(
        columns: (16pt, 1fr),
        column-gutter: 3pt,
        row-gutter: 1.5pt,
        align: (right + horizon, left + horizon),
        [#text(font: "DejaVu Sans", size: 6.4pt, fill: o-muted)[Max]], span("stack", "grows downward ↓ · local variables, return addresses", fill: o-blue-soft, sc: o-blue, ht: 26pt),
        [], span("hole", "unused gap between stack and heap — part of the virtual space, no physical frames used", fill: white, sc: o-muted, dash: true, ht: 46pt),
        [], span("shared library", "mapped read-only · physical pages shared with other processes", fill: o-green-soft, sc: o-green, ht: 22pt),
        [], span("heap", "grows upward ↑ · dynamic memory allocation", fill: o-warm, sc: o-rust, ht: 26pt),
        [], span("data", "global / static variables", fill: o-blue-soft, sc: o-blue, ht: 20pt),
        [#text(font: "DejaVu Sans", size: 6.4pt, fill: o-muted)[0]], span("code", "program instructions · read-only, shareable", fill: o-blue-soft, sc: o-blue, ht: 22pt),
      )
    ],
    [
      #text(font: "DejaVu Sans", size: 7.2pt, weight: "bold", fill: o-blue)[WHAT THE LOGICAL VIEW BUYS] \
      #v(3pt)
      #text(size: 8.2pt)[*Contiguous view, non-contiguous reality.* The process sees one contiguous range from 0 to Max; the MMU maps its pages to arbitrary free frames.] \
      #v(4pt)
      #text(size: 8.2pt)[*Sparse holes are free.* The blank region between heap and stack costs no physical frames unless heap or stack grows into it.] \
      #v(4pt)
      #text(size: 8.2pt)[*Sharing is natural.* Read-only code and library pages can be mapped into many address spaces at once; the physical pages exist once.] \
      #v(4pt)
      #block(width: 100%, fill: o-blue-soft, stroke: 0.5pt + o-blue, radius: 2pt, inset: (x: 6pt, y: 4pt))[
        #text(size: 7.8pt)[Logical pages live in *virtual* space; the MMU maps them to physical *frames* (or reports a page fault — §9.2).]
      ]
    ],
  )
]

#keypoint[
  Virtual memory is not "more RAM": it is the *separation* of the logical address space from physical memory. A program larger than physical memory can run because only its currently needed pages must be resident; the rest stay on disk until touched.
]

#source-note[Sources: Silberschatz 9e §9.1 pp. 397–400 (Figures 9.1–9.3: virtual memory larger than physical, virtual address space, shared library) · Lecture 07 slides 4–7 (deck labels 9.4–9.7) · Lab 6 slides 35–36.]

// =============================================================================
== 9.2 Demand Paging

*Demand paging* brings a page into memory only when it is needed during execution. Pages that are never accessed are never loaded. A demand-paging system resembles a paging system with swapping, where processes live on disk (the *swap space* or *backing store*), except that instead of swapping in the whole process the system uses a *lazy swapper*: it never swaps a page into memory unless that page will be needed. Strictly, a *swapper* manipulates whole processes, while a *pager* deals with individual pages — so the term for demand paging is *pager*.

#definition(title: "Demand paging, lazy swapper / pager, pure demand paging")[
  *Demand paging* — load a page into physical memory only when it is referenced. *Lazy swapper (pager)* — never swaps a page into memory unless that page will be needed. *Pure demand paging* — a process starts with *no* pages in memory: its first instruction faults, and pages are faulted in one by one until needed pages are resident. Hardware support required: (1) a page table with a valid–invalid bit, (2) secondary memory (a swap device with swap space), and (3) the ability to *restart any instruction* after a page fault.
]

Because only the pages actually used cross the disk boundary, demand paging gives less I/O, less memory use, a faster response and support for more users. The price is the *page fault*: the first reference to a non-resident page traps to the operating system. In theory one instruction could touch several new pages (instruction word plus several operands), producing multiple faults per instruction; in practice programs have *locality of reference* (§9.6), so faults are clustered and performance stays reasonable.

=== The valid–invalid bit and the page fault

Each page-table entry (PTE) carries a *valid–invalid bit*. In demand paging:

- *v (valid)* — the page is both legal and in memory; the entry contains the frame number.
- *i (invalid)* — the page is either illegal (not in the process's logical address space) or legal but currently on disk.

Initially every entry is set to `i`. Marking a page invalid costs nothing if the page is never referenced. During address translation the MMU inspects the bit; if it is `i`, the paging hardware cannot complete the translation and raises a trap to the operating system — a *page fault*. If all pages a process uses are resident, execution is indistinguishable from a non-demand-paged system.

#diagram(caption: [Virtual pages of a process, its page table and physical frames. Valid entries (v) point to a frame holding the page (blue, green and purple mappings); invalid entries (i) are pages kept on the backing store (B, D, E, G, H). A reference to an invalid page traps to the OS as a page fault; a valid page is accessed directly through its frame.])[
  #let vbox(t, sub, fill, sc, dash: false, sz: 7pt) = block(
    width: 100%, inset: (x: 3pt, y: 2.5pt), radius: 1.5pt, fill: fill,
    stroke: if dash { (paint: sc, thickness: 0.55pt, dash: "dashed") } else { 0.65pt + sc },
  )[#align(center)[#text(font: "DejaVu Sans", size: sz, weight: "bold", fill: sc)[#t] #if sub != none [\ #text(font: "DejaVu Sans", size: 5.8pt, fill: o-muted)[#sub]]]]
  #let hdr(t, sub) = block(width: 100%, inset: (y: 2pt))[#align(center)[#text(font: "DejaVu Sans", size: 7.2pt, weight: "bold", fill: o-blue)[#t] #if sub != none [\ #text(font: "DejaVu Sans", size: 5.8pt, fill: o-muted)[#sub]]]]
  #let c-blue = o-blue-soft
  #let c-green = o-green-soft
  #let c-purple = rgb("#efeaf7")
  #let sc-purple = rgb("#5b4a86")
  #grid(
    columns: (1fr, 1.15fr, 1fr),
    column-gutter: 10pt,
    [
      #hdr("VIRTUAL PAGES", "contiguous logical view")
      #v(2pt)
      #vbox("page 0 · A", "valid, in memory", c-blue, o-blue)
      #v(1.5pt)
      #vbox("page 1 · B", "on disk", white, o-muted, dash: true)
      #v(1.5pt)
      #vbox("page 2 · C", "valid, in memory", c-green, o-green)
      #v(1.5pt)
      #vbox("page 3 · D", "on disk", white, o-muted, dash: true)
      #v(1.5pt)
      #vbox("page 4 · E", "on disk", white, o-muted, dash: true)
      #v(1.5pt)
      #vbox("page 5 · F", "valid, in memory", c-purple, sc-purple)
      #v(1.5pt)
      #vbox("page 6 · G", "on disk", white, o-muted, dash: true)
      #v(1.5pt)
      #vbox("page 7 · H", "on disk", white, o-muted, dash: true)
    ],
    [
      #hdr("PAGE TABLE", "frame #  |  valid–invalid bit")
      #v(2pt)
      #vbox("frame 2  |  v", "page 0 → frame 2", c-blue, o-blue)
      #v(1.5pt)
      #vbox("–  |  i", "page 1 not resident", white, o-muted, dash: true)
      #v(1.5pt)
      #vbox("frame 0  |  v", "page 2 → frame 0", c-green, o-green)
      #v(1.5pt)
      #vbox("–  |  i", "page 3 not resident", white, o-muted, dash: true)
      #v(1.5pt)
      #vbox("–  |  i", "page 4 not resident", white, o-muted, dash: true)
      #v(1.5pt)
      #vbox("frame 3  |  v", "page 5 → frame 3", c-purple, sc-purple)
      #v(1.5pt)
      #vbox("–  |  i", "page 6 not resident", white, o-muted, dash: true)
      #v(1.5pt)
      #vbox("–  |  i", "page 7 not resident", white, o-muted, dash: true)
    ],
    [
      #hdr("PHYSICAL FRAMES", "what each frame holds")
      #v(2pt)
      #vbox("frame 0 · holds C", "mapped from page 2", c-green, o-green)
      #v(1.5pt)
      #vbox("frame 1 · free", "on free-frame list", white, o-muted, dash: true)
      #v(1.5pt)
      #vbox("frame 2 · holds A", "mapped from page 0", c-blue, o-blue)
      #v(1.5pt)
      #vbox("frame 3 · holds F", "mapped from page 5", c-purple, sc-purple)
      #v(1.5pt)
      #vbox("frame 4 · free", "on free-frame list", white, o-muted, dash: true)
      #v(1.5pt)
      #vbox("frame 5 · free", "on free-frame list", white, o-muted, dash: true)
      #v(1.5pt)
      #vbox("frame 6 · free", "on free-frame list", white, o-muted, dash: true)
      #v(1.5pt)
      #vbox("frame 7 · free", "on free-frame list", white, o-muted, dash: true)
    ],
  )
  #v(5pt)
  #block(width: 100%, fill: o-warm, stroke: 0.5pt + o-rust, radius: 2pt, inset: (x: 7pt, y: 4pt))[
    #align(center)[#text(size: 7.6pt)[*Backing store (disk / swap space):*  B · D · E · G · H  — the pages whose valid–invalid bit is `i`.  A first reference to any of them causes a *page fault*; the OS loads it into a free frame and sets its bit to `v`.]]
  ]
]

=== Handling a page fault

When a reference meets an invalid PTE, the paging hardware traps to the operating system. The OS page-fault handler runs the following sequence (six steps from the book; if no free frame exists, step 3 expands into page replacement, §9.4):

+ *Validate the reference.* Check an internal table, usually kept with the process control block (PCB), to decide whether the reference was legal or illegal.
+ *Illegal reference → terminate the process.* *Legal but not resident →* the page must be brought in.
+ *Find a free frame* — for example, take one from the free-frame list.
+ *Swap the page in* — schedule a disk operation to read the desired page into the allocated frame. While the slow I/O runs, the CPU may be given to another process.
+ *Update the tables* — when the disk read completes, modify the process's internal table and the page table to show that the page is now in memory (set the valid bit to `v`).
+ *Restart the instruction* that was interrupted by the trap. The process can now access the page as if it had always been in memory.

#diagram(caption: [Demand paging and page-fault handling. A valid page is translated and accessed directly. An invalid page traps to the operating system, which validates the reference, finds a free frame (falling back to page replacement when none is free), swaps the page in from disk, updates the page table and TLB, and restarts the faulting instruction.])[
  #let fb(t, sub, fill, sc) = obox(t, sub, fill: fill, sc: sc, w: 100%)
  #let num(n, fill, sc) = box(width: 18pt, height: 18pt, radius: 9pt, fill: fill, stroke: 0.75pt + sc)[#align(center + horizon)[#text(font: "DejaVu Sans", size: 7.4pt, weight: "bold", fill: sc)[#n]]]
  #let note(t) = text(size: 7.5pt)[#t]
  #grid(
    columns: (22pt, 1.08fr, 1fr),
    column-gutter: 6pt,
    row-gutter: 2pt,
    align: (center + horizon, left + horizon, left + horizon),
    num("1", o-blue-soft, o-blue), fb("CPU references a page", [MMU looks up the PTE and checks its valid bit], o-blue-soft, o-blue),
      [#text(size: 7.6pt)[*In memory (v):* translate through the frame number and access — *no trap, no disk I/O*.]],
    [], varr(), [],
    num("2", o-warm, o-rust), fb("Trap to OS: page fault", [hardware exception; process state saved], o-warm, o-rust),
      [#text(size: 7.6pt)[*Validate the reference* in the internal table: illegal → terminate the process; legal but on disk → continue.]],
    [], varr(), [],
    num("3", o-blue-soft, o-blue), fb("Find a free frame", [take one from the free-frame list], o-blue-soft, o-blue),
      [#text(size: 7.6pt)[*No free frame* → page replacement (§9.4): choose a victim frame, write it back if dirty, then use its frame.]],
    [], varr(), [],
    num("4", o-blue-soft, o-blue), fb("Swap page in from disk", [schedule a disk read into the free frame], o-blue-soft, o-blue),
      [#text(size: 7.6pt)[The backing store is the swap space. While waiting, the CPU may be scheduled to another process.]],
    [], varr(), [],
    num("5", o-green-soft, o-green), fb("Update page table + TLB", [valid bit = v; frame table; internal table], o-green-soft, o-green),
      [#text(size: 7.6pt)[The page is now resident. A stale TLB entry for the page must be reloaded or flushed.]],
    [], varr(), [],
    num("6", o-green-soft, o-green), fb("Restart the instruction", [restore registers and process state], o-green-soft, o-green),
      [#text(size: 7.6pt)[The instruction re-executes from the trap; the same reference now hits.]],
  )
]

=== Restarting the instruction

A crucial requirement is that *any instruction can be restarted* after a page fault. The state of the interrupted process (registers, condition code, instruction counter) is saved, and the process must resume in exactly the same place and state — except that the desired page is now in memory. If the fault occurred on an instruction fetch, re-fetch the instruction; if it occurred while fetching an operand, fetch and decode the instruction again and then fetch the operand.

For a three-address instruction such as `ADD A to B, store in C`, execution is: fetch and decode `ADD` → fetch A → fetch B → add → store in C. If the store to C faults, the OS brings C's page in, corrects the page table and restarts the instruction; the repeated work is less than one complete instruction. The hard case is an instruction that modifies several locations, such as the IBM System/360–370 `MVC` (move character) instruction, which moves up to 256 bytes between possibly overlapping blocks. If either block straddles a page boundary, a fault can occur after the move is partly done and the source may already have been overwritten. Two fixes are used: (1) the microcode first touches both ends of both blocks, so any fault happens before anything is modified; (2) temporary registers hold overwritten values and restore memory before the trap, so the instruction can be repeated.

=== Performance of demand paging

The *effective access time* (EAT) measures how demand paging affects memory performance. Let `p` be the probability of a page fault ($0 <= p <= 1$), `ma` the memory-access time, and *page-fault time* the time to service a fault. Then

$ "EAT" = (1 - p) times "ma" + p times "page-fault time". $

A page-fault service has three major components: *service the interrupt* (careful code: several hundred instructions, roughly 1–100 μs), *read the page* (close to 8 ms: e.g. average disk latency 3 ms + seek 5 ms + transfer 0.05 ms, plus overhead), and *restart the process* (again a small amount). The disk read dominates. Note that if no frame is free, the victim page must also be written out when it is dirty, which *doubles* the page-fault service time.

#example(title: "EAT with ma = 200 ns and a page-fault service time of 8 ms")[
  $ "EAT" = (1 - p)(200) + p(8,000,000) = 200 + 7,999,800 p " ns". $
  The table below plugs in several fault rates computed from this formula.

  #dtable(
    caption: [Effective access time for `ma` = 200 ns and page-fault service time 8 ms (8,000,000 ns).],
    columns: (0.95fr, 1.4fr, 1.05fr, 0.85fr),
    header: ("Fault rate p", "EAT = 200 + 7,999,800·p", "EAT", "Slowdown vs 200 ns"),
    rows: (
      ([0], [200 ns], [200 ns], [1.00×]),
      ([1 in 1,000,000], [200 + 8.00 = 208.00 ns], [≈ 208 ns], [1.04×]),
      ([1 in 100,000], [200 + 80.00 = 280.00 ns], [≈ 280 ns], [1.40×]),
      ([1 in 10,000], [200 + 799.98 = 999.98 ns], [≈ 1.00 μs], [5.00×]),
      ([0.001 = 1 in 1,000], [200 + 7,999.80 = 8,199.80 ns], [≈ 8.20 μs], [41×]),
      ([0.001, dirty victim: 16 ms], [200 + 15,999.80 = 16,199.80 ns], [≈ 16.2 μs], [81×]),
      ([1 — every access faults], [8,000,000 ns], [8 ms], [40,000×]),
    ),
  )

  At one fault in 1,000 accesses, an access that should take 200 ns takes 8.2 μs — the textbook calls this roughly a factor-of-40 slowdown.

  *Keeping the slowdown under 10%.* We need EAT < 220 ns:
  $ 220 > 200 + 7,999,800 p quad => quad 20 > 7,999,800 p quad => quad p < 0.0000025. $
  So fewer than one memory access in about 400,000 may fault (the book computes one in 399,990). Keeping `p` that low is why replacement and frame-allocation policies matter so much.
]

#keypoint[
  EAT is proportional to the page-fault rate `p`. One fault in 1,000 accesses turns a 200 ns memory into an 8.2 μs memory; one fault in a million costs only 4% extra. The disk read (milliseconds) is four orders of magnitude slower than a memory access (nanoseconds), so even rare faults dominate.
]

=== The PTE bits: valid, dirty, reference, protection

A page-table entry carries more than the frame number. The *valid* bit says whether the page is in memory; the *dirty* (modify) bit records whether the page was written; the *reference* bit records whether it was used; *protection* bits hold access permissions.

#diagram(caption: [Schematic page-table entry. The valid bit drives page-fault detection; the dirty (modify) bit tells the OS whether a victim must be written back; the reference bit supports LRU approximations and second-chance replacement; protection bits hold read/write/execute permissions; the remaining field holds the frame number. Field widths are illustrative.])[
  #field-row((("bit", "V", 1), ("bit", "D", 1), ("bit", "R", 1), ("2 bits", "prot", 2), ("12 bits", "frame number", 12)))
  #v(6pt)
  #grid(
    columns: (1fr, 1fr),
    column-gutter: 8pt,
    row-gutter: 5pt,
    block(width: 100%, fill: o-blue-soft, stroke: 0.5pt + o-blue, radius: 2pt, inset: (x: 6pt, y: 4pt))[
      #text(font: "DejaVu Sans", size: 6.8pt, weight: "bold", fill: o-blue)[V · VALID] \
      #text(size: 8pt)[1 = the page is legal *and* in memory (entry holds a frame number); 0 = the page is not in memory — it may be legal but on disk (page fault → bring it in) or illegal (abort).]
    ],
    block(width: 100%, fill: o-warm, stroke: 0.5pt + o-rust, radius: 2pt, inset: (x: 6pt, y: 4pt))[
      #text(font: "DejaVu Sans", size: 6.8pt, weight: "bold", fill: o-rust)[D · DIRTY (MODIFY)] \
      #text(size: 8pt)[Set by hardware whenever any byte of the page is written. A victim with D = 1 must be written back to disk before its frame is reused; D = 0 means it can simply be discarded (reduces I/O by half when clean).]
    ],
    block(width: 100%, fill: o-green-soft, stroke: 0.5pt + o-green, radius: 2pt, inset: (x: 6pt, y: 4pt))[
      #text(font: "DejaVu Sans", size: 6.8pt, weight: "bold", fill: o-green)[R · REFERENCE] \
      #text(size: 8pt)[Set by hardware on any read or write to the page; cleared by the OS. Tells which pages were used, not in what order — the basis of second-chance / clock and enhanced second-chance replacement (§9.4).]
    ],
    block(width: 100%, fill: rgb("#efeaf7"), stroke: 0.5pt + rgb("#5b4a86"), radius: 2pt, inset: (x: 6pt, y: 4pt))[
      #text(font: "DejaVu Sans", size: 6.8pt, weight: "bold", fill: rgb("#5b4a86"))[prot · PROTECTION] \
      #text(size: 8pt)[Read, write and execute permissions. Read-only code pages can be shared between processes; a write to a read-only or copy-on-write page traps to the OS (§9.3).]
    ],
  )
  #v(4pt)
  #align(center)[#text(size: 7.4pt, fill: o-muted)[After a page-in the OS updates the PTE *and* the TLB (or flushes the stale translation), otherwise the MMU would keep faulting or translate to the old frame.]]
]

#pitfall[
  *Valid bit ≠ protection bits and ≠ dirty bit.* Valid = "in memory now"; dirty = "modified since loaded"; protection = "may be read / written / executed". Final 2023 Q2 #54 tests exactly this confusion. A `valid = 0` page is *not* automatically an error: in demand paging it usually means "legal page, currently on disk" — the handler pages it in, checks legality in the internal table, and only terminates the process if the reference itself is illegal. Also, a TLB miss is not a page fault: a TLB miss is resolved by walking the resident page table; a page fault happens only when the PTE's valid bit is 0.
]

#source-note[Sources: Silberschatz 9e §9.2 pp. 401–408 (Figures 9.4–9.6: transfer to disk, page table with some pages not in memory, steps in handling a page fault) · Lecture 07 slides 10–22 (deck labels 9.10–9.22) · Lab 6 slides 35–38.]

// =============================================================================
== 9.3 Copy-on-Write

Process creation with `fork()` traditionally copies the parent's entire address space for the child. In practice a child often calls `exec()` immediately after creation, so most of that copying is wasted. *Copy-on-write* (COW) avoids it: `fork()` lets parent and child *initially share the same pages*, and only when either process *writes* to a shared page is a private copy of that page made for the writer.

#definition(title: "Copy-on-write (COW)")[
  After `fork()`, parent and child share the same physical pages, marked as *copy-on-write*. If either process writes to a COW page, the OS creates a *copy* of that page and maps the copy into the writer's address space; the other process keeps the original page. Only pages that are actually modified are copied — all unmodified pages stay shared. Pages that can never be modified (such as executable code) need no copy at all and can simply be shared.
]

How it works in detail:

- The child's page-table entries point at the parent's frames, and the shared pages are marked copy-on-write (read-only from the hardware's point of view, or tagged as COW).
- A write to such a page traps to the OS. The OS allocates a new frame, copies the page's contents into it, maps the new frame into the writer's page table with write permission, and resumes the write. The original page remains mapped (still COW or now writable) by the other process.
- Free frames for copies (and for stack/heap growth) come from a pool of *zero-fill-on-demand* pages: pages that have been *zeroed out before being allocated*, erasing the previous contents. Keeping a pool of free frames ensures a frame is ready when a fault occurs, so a fault does not also have to free a frame.
- *Example.* A parent with 200 resident pages calls `fork()`; the child touches and modifies only 3 pages before calling `exec()`. Traditional `fork()` copies 200 pages; COW copies at most 3 pages (1.5% of the address space) and often zero if the child goes straight to `exec()`. Process creation is faster and uses less physical memory.

A related UNIX variant is `vfork()` ("virtual memory fork"). It behaves differently: the parent is *suspended* and the child *uses the parent's address space directly* — there is no copy-on-write. If the child changes any page, the parent sees the altered pages when it resumes, so `vfork()` must be used with care. It is intended for the case where the child calls `exec()` immediately, and because no page copying occurs it is extremely efficient (used by some command-line shells).

#diagram(caption: [Copy-on-write before and after a write. Before: process 1 and process 2 map pages A, B and C to the same three physical frames, all marked COW. After process 1 writes page C: the OS copies C into a new frame F4 (C′) mapped only by process 1; process 2 keeps the original page C in F3, while unmodified pages A and B remain shared.])[
  #let tag(t, fill, sc, sz: 6.5pt) = block(width: 100%, inset: (x: 2pt, y: 2.5pt), radius: 1.5pt, fill: fill, stroke: 0.55pt + sc)[#align(center + horizon)[#text(font: "DejaVu Sans", size: sz, weight: "bold", fill: sc)[#t]]]
  #let rowlbl(t) = [#align(right + horizon)[#text(font: "DejaVu Sans", size: 6.6pt, weight: "bold", fill: o-blue)[#t]]]
  #let blue = (rgb("#eef2f7"), o-blue)
  #let green = (rgb("#eef5f1"), o-green)
  #let warm = (o-warm, o-rust)
  #let purple = (rgb("#efeaf7"), rgb("#5b4a86"))
  #let none-cell = tag("—", white, o-rule)
  #let tbl(lbl, c1, c2, c3, c4) = (
    rowlbl(lbl),
    tag(c1.at(0), c1.at(1), c1.at(2)), tag(c2.at(0), c2.at(1), c2.at(2)),
    tag(c3.at(0), c3.at(1), c3.at(2)), tag(c4.at(0), c4.at(1), c4.at(2)),
  )
  #text(font: "DejaVu Sans", size: 7.1pt, weight: "bold", fill: o-blue)[BEFORE THE WRITE — both processes share frames F1, F2, F3 (all pages marked COW)]
  #v(3pt)
  #grid(
    columns: (58pt, 1fr, 1fr, 1fr, 1fr),
    column-gutter: 3pt, row-gutter: 2.5pt,
    ..tbl("Process 1", ("A → F1", ..blue), ("B → F2", ..green), ("C → F3", ..purple), ("—", white, o-rule)),
    ..tbl("Process 2", ("A → F1", ..blue), ("B → F2", ..green), ("C → F3", ..purple), ("—", white, o-rule)),
    ..tbl("Physical frame", ("F1 · page A · COW", ..blue), ("F2 · page B · COW", ..green), ("F3 · page C · COW", ..purple), ("F4 · free", white, o-muted)),
  )
  #v(7pt)
  #align(center)[#text(font: "DejaVu Sans", size: 7.2pt, weight: "bold", fill: o-rust)[Process 1 writes page C  ↓  the write traps, the OS copies C, then the write completes]]
  #v(7pt)
  #text(font: "DejaVu Sans", size: 7.1pt, weight: "bold", fill: o-rust)[AFTER THE WRITE — A and B are still shared; C has been copied for process 1 only]
  #v(3pt)
  #grid(
    columns: (58pt, 1fr, 1fr, 1fr, 1fr),
    column-gutter: 3pt, row-gutter: 2.5pt,
    ..tbl("Process 1", ("A → F1", ..blue), ("B → F2", ..green), ("C′ → F4 ★", ..warm), ("—", white, o-rule)),
    ..tbl("Process 2", ("A → F1", ..blue), ("B → F2", ..green), ("C → F3", ..purple), ("—", white, o-rule)),
    ..tbl("Physical frame", ("F1 · page A · shared", ..blue), ("F2 · page B · shared", ..green), ("F3 · page C · process 2 only", ..purple), ("F4 · copy C′ · process 1 only", ..warm)),
  )
]

#keypoint[
  COW makes `fork()` cheap: the cost is proportional to the number of pages *written after the fork*, not to the size of the address space. Read-only code is shared for free; zero-fill-on-demand supplies zeroed frames for copies and growth; `vfork()` is a different mechanism (parent suspended, address space shared with no COW) and must only be used when the child immediately calls `exec()`.
]

#pitfall[
  Two common traps. (1) COW copies on a *write*, not on `fork()` — before any write both processes point to the same frames. (2) `vfork()` does *not* use copy-on-write: the child runs in the parent's address space itself, so any modification is visible to the parent when it resumes. Final 2024 Q1 #25 and #36 test the benefit and the "share until a write occurs" wording.
]

#source-note[Sources: Silberschatz 9e §9.3 pp. 408–409 (Figures 9.7–9.8: before and after process 1 modifies page C; zero-fill-on-demand; `vfork()`) · Lecture 07 slides 23–25 (deck labels 9.23–9.25).]

// =============================================================================
== 9.4 Page Replacement

Demand paging assumes a page faults at most once, when it is first referenced. That is not strictly true: with fixed memory, pages must sometimes be evicted and later brought back. If memory is over-allocated — for example six processes of ten pages each that actually use five pages each suddenly need all ten — a page fault may occur and the OS finds *no free frame* on the free-frame list. System memory is also consumed by I/O buffers, which adds to the strain.

When no free frame exists, the operating system has three options: *terminate the process* (bad — paging is supposed to be transparent), *swap out a process* (free all of its frames and reduce the degree of multiprogramming; used when thrashing occurs, §9.6), or *page replacement* — the most common solution, which frees one frame and uses it for the needed page.

#definition(title: "Page replacement")[
  *Page replacement* frees a frame by writing its page to swap space (if modified) and marking that page's entry invalid, then uses the freed frame for the faulting page. It completes the separation of logical memory from physical memory: a 20-page process can run in ten frames with demand paging and a replacement algorithm. Two decisions must be made: the *frame-allocation algorithm* (how many frames each process gets, §9.5) and the *page-replacement algorithm* (which frame to replace).
]

=== Basic page replacement

The page-fault service routine is extended with four steps:

+ Find the location of the desired page on disk.
+ Find a free frame: use a free frame if one exists; otherwise select a *victim frame* with the page-replacement algorithm, and if the victim's *dirty bit* is set write it to disk (if it is clean it can simply be overwritten).
+ Read the desired page into the newly freed frame and update the page and frame tables.
+ Restart the process from the instruction that faulted.

If no frame is free, *two* page transfers (one out, one in) are required, which roughly doubles the page-fault service time and raises EAT. The *modify (dirty) bit* reduces this cost: hardware sets it whenever any byte in the page is written; a modified page must be written back, an unmodified (or read-only) page need not be. This can cut I/O time in half when the victim is clean.

#diagram(caption: [Page replacement when no frame is free. A victim frame is selected by the replacement algorithm; if its dirty bit is set the page is written back to disk, otherwise it is simply discarded. The desired page is then read into the freed frame, the tables are updated, and the faulting instruction restarts.])[
  #let fb(t, sub, fill, sc) = obox(t, sub, fill: fill, sc: sc, w: 100%)
  #grid(
    columns: (1fr, auto, 1fr, auto, 1fr),
    column-gutter: 4pt,
    align: horizon,
    fb("Page fault — no free frame", [desired page is on disk], o-warm, o-rust),
    harr(),
    fb("Select victim frame", [page-replacement algorithm: FIFO / OPT / LRU / clock …], o-blue-soft, o-blue),
    harr(),
    fb("Victim dirty?", [check modify bit], o-blue-soft, o-blue),
  )
  #v(3pt)
  #grid(
    columns: (1fr, 1fr),
    column-gutter: 40pt,
    align: center,
    obox("dirty = 1: write victim to disk", [then free the frame], fill: o-warm, sc: o-rust, w: 100%),
    obox("dirty = 0: discard victim", [overwrite it — no write-back I/O], fill: o-green-soft, sc: o-green, w: 100%),
  )
  #v(2pt)
  #align(center)[#varr()]
  #v(2pt)
  #grid(
    columns: (1fr, auto, 1fr, auto, 1fr),
    column-gutter: 4pt,
    align: horizon,
    fb("Read desired page into frame", [from swap space / backing store], o-blue-soft, o-blue),
    harr(),
    fb("Update page & frame tables", [valid = v · frame table · TLB], o-green-soft, o-green),
    harr(),
    fb("Restart the instruction", [the same reference now hits], o-green-soft, o-green),
  )
]

=== Reference strings and evaluating algorithms

We evaluate a page-replacement algorithm by running it on a particular string of memory references — a *reference string* — and counting the *page faults*. The string records only page numbers, not full addresses (page size is fixed by the hardware). And if page `p` is referenced, an immediately following reference to the same page `p` can never fault, so consecutive duplicates are dropped. The book reduces the address trace `0100, 0432, 0101, 0612, 0102, 0103, 0104, 0101, 0611, 0102, 0103, 0104, 0101, 0610, 0102, 0103, 0104, 0101, 0609, 0102, 0105` (100 bytes per page) to the reference string `1, 4, 1, 6, 1, 6, 1, 6, 1, 6, 1`. With 3 or more frames this string faults only three times (the first reference to each page); with 1 frame it faults 11 times.

A *good* algorithm has the lowest page-fault rate. OPT is the lower bound; FIFO, OPT and LRU all produce 15, 9 and 12 faults respectively on the textbook's 22-reference string (7, 0, 1, 2, 0, 3, 0, 4, 2, 3, 0, 3, 0, 3, 2, 1, 2, 0, 1, 7, 0, 1 with 3 frames). In this guide, *all worked tables use the same own reference string* so the three algorithms can be compared directly:

#align(center)[
  #block(inset: (x: 12pt, y: 6pt), radius: 2pt, fill: o-blue-soft, stroke: 0.6pt + o-blue)[
    #text(font: "DejaVu Sans Mono", size: 9.5pt, weight: "bold", fill: o-blue)[0, 3, 0, 5, 0, 5, 7, 0, 3, 1, 7, 0, 1, 2, 4, 2, 1, 6, 2, 4]
  ]
]
#align(center)[#text(size: 8pt, fill: o-muted)[20 references · pages 0–7 · 3 frames (initially empty) · every table marks F = fault, H = hit]]

=== FIFO — First-In, First-Out

The simplest algorithm. FIFO associates with each page the time it was brought into memory; when a frame is needed, the *oldest loaded* page is chosen. Implementation needs no timestamps: keep a FIFO queue of pages; replace the page at the head and insert each newly loaded page at the tail. FIFO is easy to understand and program, but the page it evicts may be a heavily used variable that happened to be initialized early (or an initialization module that will never be used again). A bad replacement raises the fault rate but does not cause incorrect execution — the evicted page simply faults back in.

#diagram(caption: [FIFO on the guide's 20-reference string with 3 frames — 15 page faults (12 replacements). Warm cells show the page loaded on each fault; the victim row names the page evicted. FIFO ignores use: at ref #7 it evicts page 0 even though 0 was used at ref #5.])[
  #ftable(own-ref, own-fifo-frames, own-fifo-faults, victims: own-fifo-victims)
]

Reading the trace: references 1–3 load 0, 3 and 5 into the three empty frames (faults, no victim); refs 4–6 are ref 5 fault, ref 0 hit, ref 5 hit. The first real replacement is ref #7: frames hold {0, 3, 5} in load order, so page 7 replaces 0 (the oldest load). One reference later 0 faults back in, evicting 3; 3 faults back at ref #9, evicting 5. Page 5 was used at ref #6 and is evicted at ref #9; the string ends with a burst of misses on 2, 1, 6, 2, 4 → *15 faults*, of which 12 are replacements.

=== Belady's anomaly

Intuitively, giving a process *more* frames should never increase its faults. FIFO breaks that intuition. On the reference string

#align(center)[#text(font: "DejaVu Sans Mono", size: 9pt, weight: "bold", fill: o-blue)[1, 2, 3, 4, 1, 2, 5, 1, 2, 3, 4, 5]]

FIFO produces *9 faults with 3 frames* but *10 faults with 4 frames*. This is *Belady's anomaly*: for some page-replacement algorithms the page-fault rate can increase as the number of allocated frames increases. The cause is that FIFO is not a *stack algorithm*. A stack algorithm guarantees that the set of pages kept in memory with `n` frames is always a subset of the set kept with `n + 1` frames; LRU and OPT are stack algorithms, so they never exhibit the anomaly.

#diagram(caption: [Belady's anomaly on 1, 2, 3, 4, 1, 2, 5, 1, 2, 3, 4, 5. Top: FIFO with 3 frames → 9 page faults. Bottom: FIFO with 4 frames → 10 page faults. One extra frame makes FIFO evict pages that are about to be reused.])[
  #text(font: "DejaVu Sans", size: 7.2pt, weight: "bold", fill: o-blue)[FIFO · 3 frames → 9 page faults]
  #v(3pt)
  #ftable(bel-ref, bel3-frames, bel3-faults, victims: bel3-victims)
  #v(8pt)
  #text(font: "DejaVu Sans", size: 7.2pt, weight: "bold", fill: o-rust)[FIFO · 4 frames → 10 page faults]
  #v(3pt)
  #ftable(bel-ref, bel4-frames, bel4-faults, victims: bel4-victims)
  #v(5pt)
  #align(center)[#text(size: 7.8pt)[*9 faults (3 frames) → 10 faults (4 frames):* adding a frame adds a fault!]]
]

=== OPT (MIN) — Optimal page replacement

Replace the page that *will not be used for the longest period of time*. OPT (also called MIN) guarantees the lowest possible page-fault rate for a fixed number of frames, and it never suffers from Belady's anomaly. It cannot be implemented in a real system because it needs knowledge of the future — it is used as a *benchmark* to measure how close a practical algorithm comes to the optimum (on the textbook string OPT gets 9 faults against FIFO's 15 and LRU's 12). On our string, OPT needs only *8 faults*.

#diagram(caption: [Optimal (OPT) on the guide's 20-reference string with 3 frames — 8 page faults (5 replacements). At each fault OPT evicts the resident page whose *next* use lies farthest in the future (or never comes).])[
  #ftable(own-ref, own-opt-frames, own-opt-faults, victims: own-opt-victims)
]

Reading the trace: at ref #7 (page 7) the resident pages are {0, 3, 5}; their next uses are 0 at ref #8, 3 at ref #9 and 5 never → OPT evicts 5. At ref #10 (page 1) the pages are {0, 3, 7}; looking forward from #10, 0 is next used at #12, 7 at #11 and 3 never → OPT evicts 3. At ref #14 (page 2) pages {0, 1, 7} have next uses 0 = never, 1 = #17, 7 = never → evicts 0; then ref #15 (page 4) has pages {2, 1, 7} with next uses 2 = #16, 1 = #17, 7 = never → evicts 7. OPT is the lower bound: no algorithm can do better than 8 faults on this string with 3 frames.

=== LRU — Least Recently Used

If OPT cannot be implemented, approximate it using the *past* to predict the near future: replace the page that *has not been used for the longest period of time*. LRU associates each page with the time of its last use and chooses the smallest time. It is OPT "looking backward" rather than forward and does not suffer from Belady's anomaly (it is a stack algorithm).

Two implementations are feasible, and both need hardware help beyond the TLB:

- *Counters (time-of-use field).* Add a logical clock to the CPU; increment it on every memory reference; copy the clock into the page's time-of-use field in the page table on every reference. The victim is the page with the smallest time. Costs: a search of the page table for the LRU page and a write to the PTE on every access (plus clock overflow and saving/restoring the clock across context switches).
- *Stack.* Keep a stack (doubly linked list with head and tail pointers) of page numbers: on a reference, remove the page from wherever it is and push it on top. The most recently used page is always at the top, the LRU page at the bottom. No search is needed, but every reference changes up to six pointers. This is appropriate for software or microcode implementations.

Either way, updating the order on every reference in software (for example with an interrupt on every reference) would slow memory accesses by a factor of at least ten — unacceptable. Practical systems therefore use LRU *approximations* (next page), built on the reference bit.

#diagram(caption: [LRU on the guide's 20-reference string with 3 frames — 12 page faults (9 replacements). At each fault LRU evicts the page whose *last* use lies farthest in the past (look left).])[
  #ftable(own-ref, own-lru-frames, own-lru-faults, victims: own-lru-victims)
]

Reading the trace: before ref #7 (page 7) the frames {0, 3, 5} were last used at ref #5 (0), ref #2 (3) and ref #6 (5) → 3 is the least recently used and is evicted. Before ref #9 (page 3) the frames {0, 7, 5} were last used at #8, #7 and #6 → 5 is evicted. LRU survives ref #8 (page 0 hits) where FIFO did not, but the tail 2, 4, 2, 1, 6, 2, 4 still faults at refs 14, 15, 18 and 20 as the string shifts locality. Result: *12 faults* — better than FIFO (15), worse than OPT (8).

=== Comparing the three classic algorithms

#dtable(
  caption: [FIFO, OPT and LRU on the same 20-reference string with 3 frames. Replacements = faults − 3 initial frame fills.],
  columns: (0.85fr, 1.55fr, 1.05fr, 0.85fr, 0.85fr, 0.95fr),
  header: ("Algorithm", "Victim chosen", "Looks at", "Faults", "Repl.", "Belady?"),
  rows: (
    ([*FIFO*], [oldest page in memory (head of the FIFO queue)], [load time only — never looks at use], [*15*], [12], [yes]),
    ([*OPT*], [page used farthest in the future (or never again)], [future uses — needs future knowledge], [*8*], [5], [no]),
    ([*LRU*], [page whose last use is longest ago], [past uses — needs per-access hardware], [*12*], [9], [no]),
  ),
)

#keypoint[
  *Who looks where:* FIFO looks at *load time* only; LRU looks *left* (last use); OPT looks *right* (next use, ∞ if never again). OPT is the benchmark lower bound; LRU approximates it using history; FIFO ignores use and is the only one of the three that can suffer Belady's anomaly (because it is not a stack algorithm).
]

#pitfall[
  *Frame-table slips that cost marks:* (1) On a *hit* copy the whole column down unchanged — never mark a fault. (2) The first time an empty frame is filled it is a fault but *not* a replacement, so replacements = faults − 3 (for 3 frames). (3) For LRU compare *last use* (look left from the current column), not load time; for OPT compare *next use* (look right), treating "never used again" as infinity. (4) A newly loaded page stays in the victim's frame row — do not shift the other frames. (5) Belady can happen only with FIFO (among these three): if your table shows LRU or OPT faults increasing with more frames, you made an error.
]

=== Second-chance and clock replacement

LRU needs a timestamp or stack update on *every* reference, which is too expensive in hardware. Practical systems approximate LRU with the *reference bit*. When a page is loaded its reference bit is 0; the hardware sets it to 1 whenever the page is referenced; the OS is the only one that clears it. *Second-chance replacement* is FIFO with this bit attached: when the oldest page is selected, look at its reference bit.

- If the bit is *0*, the page has not been used since it was loaded (or since its bit was last cleared) — replace it.
- If the bit is *1*, the page has had a second chance: clear the bit to 0 and move the page to the back of the queue (as if it had just arrived), then continue looking.

A page that is used often enough keeps its reference bit set and is never replaced. The algorithm is implemented as a *circular queue* with a pointer (the *hand*): the hand advances over pages, clearing reference bits as it goes, until it finds a 0; the new page takes that slot. In the worst case, when every bit is 1, the hand makes one complete turn clearing all bits and then replaces the first page on its second pass — second chance then degenerates to FIFO. The circular form is called the *clock algorithm*.

#diagram(caption: [Second-chance (clock) replacement and enhanced second chance. Top: the ring of resident pages with reference bits; the hand starts at A, clears A's bit and moves on, then finds B with bit 0 and replaces B with the new page X. Bottom: the enhanced second-chance classes ordered from best to worst victim, with a worked scan of a five-page ring.])[
  #let node(t, r, fill: white, sc: o-blue, w: 32pt) = box(width: w, height: 22pt, radius: 3pt, fill: fill, stroke: 0.6pt + sc)[
    #align(center + horizon)[#text(font: "DejaVu Sans", size: 6.3pt, weight: "bold", fill: sc)[#t] #h(1.5pt) #text(font: "DejaVu Sans", size: 5.5pt, fill: o-muted)[#r]]
  ]
  #grid(
    columns: (176pt, 1fr),
    column-gutter: 10pt,
    [
      #block(width: 176pt, height: 152pt)[
        #place(top + left, dx: 88pt - 55pt, dy: 80pt - 55pt)[#circle(radius: 55pt, stroke: 1.1pt + o-rule)]
        #place(top + left, dx: 46pt, dy: 1pt)[#text(font: "DejaVu Sans", size: 5.6pt, weight: "bold", fill: o-rust)[HAND]]
        #place(top + left, dx: 79pt, dy: 9pt)[#polygon(fill: o-rust, (0pt, 0pt), (7pt, 0pt), (3.5pt, 5pt))]
        #place(top + left, dx: 72pt, dy: 21pt)[#node("A", "r=1", fill: o-warm, sc: o-rust)]
        #place(top + left, dx: 124pt, dy: 58pt)[#node("B", "r=0")]
        #place(top + left, dx: 104pt, dy: 113pt)[#node("C", "r=1")]
        #place(top + left, dx: 40pt, dy: 113pt)[#node("D", "r=0")]
        #place(top + left, dx: 20pt, dy: 58pt)[#node("E", "r=1")]
        #place(top + left, dx: 62pt, dy: 76pt)[#text(font: "DejaVu Sans", size: 5.6pt, fill: o-muted)[circular queue]]
      ]
    ],
    [
      #text(font: "DejaVu Sans", size: 6.8pt, weight: "bold", fill: o-blue)[SCAN FOR A FAULT ON NEW PAGE X] \
      #v(2pt)
      #text(size: 8pt)[Queue A(1) → B(0) → C(1) → D(0) → E(1), hand at A.] \
      #v(2pt)
      #text(size: 8pt)[*1.* Hand at A: r = 1 → clear A's bit to 0, move on.] \
      #v(1pt)
      #text(size: 8pt)[*2.* Hand at B: r = 0 → *victim = B*. X is inserted in B's slot; the hand advances to C.] \
      #v(2pt)
      #block(width: 100%, fill: o-green-soft, stroke: 0.5pt + o-green, radius: 2pt, inset: (x: 5pt, y: 3pt))[
        #text(size: 7.8pt)[*Result:* A(0) · X(1) · C(1) · D(0) · E(1) — the restarted access sets X's bit to 1. A survived only because its bit was 1.]
      ] \
      #v(2pt)
      #text(size: 7.6pt, fill: o-muted)[*Worst case:* if all five bits are 1, one full turn clears every bit, then A is replaced on the second pass — identical to FIFO.]
    ],
  )
  #v(7pt)
  #text(font: "DejaVu Sans", size: 6.8pt, weight: "bold", fill: o-blue)[ENHANCED SECOND CHANCE — ordered pair (reference, modify) per page]
  #v(2pt)
  #grid(
    columns: (1fr, 1fr, 1fr, 1fr),
    column-gutter: 4pt,
    block(width: 100%, fill: o-green-soft, stroke: 0.55pt + o-green, radius: 2pt, inset: (x: 4pt, y: 3pt))[
      #text(font: "DejaVu Sans", size: 6.4pt, weight: "bold", fill: o-green)[CLASS 1 · (0,0)] \
      #text(size: 7.6pt)[neither recently used nor modified — *best victim*; no write-back]
    ],
    block(width: 100%, fill: o-blue-soft, stroke: 0.55pt + o-blue, radius: 2pt, inset: (x: 4pt, y: 3pt))[
      #text(font: "DejaVu Sans", size: 6.4pt, weight: "bold", fill: o-blue)[CLASS 2 · (0,1)] \
      #text(size: 7.6pt)[not recently used but modified — write out first, then replace]
    ],
    block(width: 100%, fill: o-warm, stroke: 0.55pt + o-rust, radius: 2pt, inset: (x: 4pt, y: 3pt))[
      #text(font: "DejaVu Sans", size: 5.9pt, weight: "bold", fill: o-rust)[CLASS 3 · (1,0)] \
      #text(size: 7.6pt)[recently used, clean — probably used again soon]
    ],
    block(width: 100%, fill: rgb("#efeaf7"), stroke: 0.55pt + rgb("#5b4a86"), radius: 2pt, inset: (x: 4pt, y: 3pt))[
      #text(font: "DejaVu Sans", size: 5.9pt, weight: "bold", fill: rgb("#5b4a86"))[CLASS 4 · (1,1)] \
      #text(size: 7.6pt)[recently used and modified — likely needed again; must be written out]
    ],
  )
  #v(4pt)
  #block(width: 100%, fill: white, stroke: 0.5pt + o-rule, radius: 2pt, inset: (x: 6pt, y: 4pt))[
    #text(size: 7.8pt)[*Worked scan.* Ring P1(1,1) → P2(0,1) → P3(1,0) → P4(0,0) → P5(0,1), hand at P1. Classes seen: P1 → 4, P2 → 2, P3 → 3, P4 → 1. Class 1 is the lowest nonempty class, so *P4 is the victim*. The scan uses the same circular hand, but replaces the first page in the lowest nonempty class; it may circle several times. Preferring clean pages when possible avoids a write-back, so the page-fault service is faster.]
  ]
]

=== Counting algorithms and page buffering

Two reference-count algorithms and the buffer tricks that sit on top of any replacement policy round out §9.4. None of them is as widely used as LRU approximations.

#dtable(
  caption: [Counting-based replacement and page-buffering techniques from §9.4.6–9.4.7.],
  columns: (0.8fr, 2.2fr),
  header: ("Technique", "Idea, strength and weakness"),
  rows: (
    ([*LFU* — least frequently used], [Replace the page with the *smallest reference count*: an actively used page should have a large count. Weakness: a page used heavily early in the run keeps a large count long after it is dead. Fix: shift every count right by 1 bit at regular intervals, giving an exponentially decaying average usage count.]),
    ([*MFU* — most frequently used], [Replace the page with the *largest* count, on the argument that the page with the smallest count was probably just brought in and has not been used yet. Like LFU it is expensive to implement and does not approximate OPT well — neither is common.]),
    ([*Page buffering*], [Keep a *pool of free frames*. On a fault, read the new page into a pooled frame immediately and restart the process at once; write the victim out afterwards and return its frame to the pool. A variant keeps a list of modified pages and writes them to disk when the paging device is idle (clearing their modify bits), so future victims are more often clean. Another variant remembers which page is in each free frame, so a page that is needed again before its frame is reused can be reclaimed without a disk read.]),
  ),
)

#source-note[Sources: Silberschatz 9e §9.4 pp. 409–421 (Figures 9.9–9.17: page replacement, reference string, FIFO, Belady, OPT, LRU, reference bit, second chance, enhanced second chance) · Lecture 07 slides 26–45 (deck labels 9.26–9.45) · Lab 6 slides 39–46 (FIFO/OPT/LRU solving recipe and Belady challenge).]

// =============================================================================
== 9.5 Allocation of Frames

How many frames should each process receive? The question is constrained in two directions. There is a *minimum* number of frames defined by the instruction-set architecture: enough frames to hold all the different pages that *any single instruction* can reference, because a fault mid-instruction forces the instruction to restart. A simple load that references one memory address needs 2 frames (instruction and operand); one level of indirection needs 3; the PDP-11 move instruction can need 6; the IBM 370 `MVC` can need 6 and an `EXECUTE` of it 8. Deep indirection could theoretically touch every page, so architectures cap the levels of indirection (e.g., 16 levels → at most 17 references, 17 frames). The *maximum* is simply the amount of available physical memory. If a process is allocated fewer frames than its architecture minimum, it must be suspended and its pages paged out.

Between the minimum and the maximum there is a real choice of allocation policy:

- *Equal allocation.* Give every process the same share, `m / n` frames. With 93 frames and 5 processes each gets 18 frames and the 3 leftovers go to a free-frame buffer pool; with 62 frames and 2 processes each gets 31. Simple, but blind to need: a 10-page student process handed 31 frames wastes 21 of them.
- *Proportional allocation.* Give each process frames in proportion to its size. If process `i` has virtual-memory size `s_i`, let $S = sum s_i$ and, with `m` available frames,
  $ a_i approx (s_i / S) times m. $
  Each `a_i` is then adjusted to an integer that is at least the architecture minimum, with the sum not exceeding `m`. For 62 frames shared by a 10-page process and a 127-page database (`S = 137`), $10/137 times 62 = 4.53 -> 4$ and $127/137 times 62 = 57.47 -> 57$ — the floors add to 61, leaving one spare frame. Both schemes can be weighted by *priority* (or size and priority) instead of size alone when a high-priority process should run faster at the expense of low-priority ones.
- *Global versus local replacement.* Once frames are allocated, *local replacement* requires a process to choose a victim only from its *own* allocated frames, so its allocation never changes; *global replacement* lets it choose any frame in the system, even one allocated to another process, so allocations shift dynamically. Global replacement generally gives higher throughput and is the more common choice, but a process cannot control its own fault rate — its performance depends on other processes (it might take 0.5 s one run and 10.3 s the next). Local replacement isolates processes: a thrashing process cannot steal frames and make others thrash, but a process may be stuck with less memory than its locality needs.

#diagram(caption: [Allocating frames. Left: equal allocation (m = 120, n = 3 → 40 frames each) ignores size — P1 wastes half its frames while P3 is starved. Right: proportional allocation with S = 20 + 50 + 130 = 200 gives P1, P2 and P3 exactly 12, 30 and 78 frames (sum = 120). Bottom: local replacement picks a victim only from the faulting process's own frames; global replacement may take any frame.])[
  #let chip(t, fill, sc, sz: 5.8pt) = block(width: 100%, height: 19pt, radius: 2pt, fill: fill, stroke: 0.55pt + sc)[#align(center + horizon)[#text(font: "DejaVu Sans", size: sz, weight: "bold", fill: sc)[#t]]]
  #let eqrow(name, note) = {
    grid(columns: (24pt, 1fr), column-gutter: 3pt, align: horizon,
      text(font: "DejaVu Sans", size: 6.5pt, weight: "bold", fill: o-blue)[#name],
      chip("40 frames", o-blue-soft, o-blue, sz: 6.3pt),
    )
    v(-1pt)
    grid(columns: (24pt, 1fr), column-gutter: 3pt,
      [], text(size: 7.1pt, fill: o-muted)[#note],
    )
  }
  #grid(
    columns: (1fr, 1fr),
    column-gutter: 14pt,
    [
      #text(font: "DejaVu Sans", size: 6.7pt, weight: "bold", fill: o-blue)[EQUAL ALLOCATION — m = 120, n = 3 → 120 / 3 = 40 each]
      #v(4pt)
      #eqrow("P1", "20 pages → 20 frames idle, 20 wasted")
      #v(3pt)
      #eqrow("P2", "50 pages → 40 < 50: 10 pages cannot stay resident")
      #v(3pt)
      #eqrow("P3", "130 pages → 40 frames, far below its needs")
    ],
    [
      #text(font: "DejaVu Sans", size: 6.7pt, weight: "bold", fill: o-green)[PROPORTIONAL — a_i ≈ (s_i / S) × m,  S = 20 + 50 + 130 = 200]
      #v(4pt)
      #grid(columns: (12fr, 30fr, 78fr), column-gutter: 1.5pt,
        chip("P1 · 12", o-blue-soft, o-blue), chip("P2 · 30", o-green-soft, o-green), chip("P3 · 78", rgb("#efeaf7"), rgb("#5b4a86")),
      )
      #v(3pt)
      #grid(columns: (16pt, 1fr, 34pt), column-gutter: 3pt, row-gutter: 2pt, align: horizon,
        text(font: "DejaVu Sans", size: 6.4pt, weight: "bold", fill: o-blue)[P1], text(size: 7.4pt)[20 / 200 × 120], [#("=") #text(font: "DejaVu Sans", size: 7pt, weight: "bold", fill: o-blue)[12]],
        text(font: "DejaVu Sans", size: 6.4pt, weight: "bold", fill: o-green)[P2], text(size: 7.4pt)[50 / 200 × 120], [#("=") #text(font: "DejaVu Sans", size: 7pt, weight: "bold", fill: o-green)[30]],
        text(font: "DejaVu Sans", size: 6.4pt, weight: "bold", fill: rgb("#5b4a86"))[P3], text(size: 7.4pt)[130 / 200 × 120], [#("=") #text(font: "DejaVu Sans", size: 7pt, weight: "bold", fill: rgb("#5b4a86"))[78]],
      )
      #v(2pt)
      #text(size: 7pt, fill: o-muted)[total 12 + 30 + 78 ] #text(font: "DejaVu Sans", size: 7pt, weight: "bold", fill: o-green)[#("=") 120 ✓]
    ],
  )
  #v(8pt)
  #grid(
    columns: (1fr, 1fr),
    column-gutter: 8pt,
    block(width: 100%, fill: o-blue-soft, stroke: 0.5pt + o-blue, radius: 2pt, inset: (x: 6pt, y: 5pt))[
      #text(font: "DejaVu Sans", size: 6.6pt, weight: "bold", fill: o-blue)[LOCAL REPLACEMENT — victim from the process's own frames]
      #v(3pt)
      #grid(columns: (1fr, 1fr, 1fr), column-gutter: 2pt, chip("P2 frame a", white, o-blue, sz: 6pt), chip("P2 frame b", white, o-blue, sz: 6pt), chip("P2 frame c ← victim", o-warm, o-rust, sz: 6pt))
      #v(3pt)
      #text(size: 7.4pt)[P2's fault evicts one of P2's own pages; its frame count stays fixed. A thrashing process cannot steal frames from others.]
    ],
    block(width: 100%, fill: o-warm, stroke: 0.5pt + o-rust, radius: 2pt, inset: (x: 6pt, y: 5pt))[
      #text(font: "DejaVu Sans", size: 6.6pt, weight: "bold", fill: o-rust)[GLOBAL REPLACEMENT — victim from any frames in the system]
      #v(3pt)
      #grid(columns: (1fr, 1fr, 1fr, 1fr), column-gutter: 2pt, chip("P1 frame a", white, o-blue, sz: 6pt), chip("P3 frame d", white, o-blue, sz: 6pt), chip("P2 frame b ← victim?", o-warm, o-rust, sz: 6pt), chip("P2 frame c", white, o-blue, sz: 6pt))
      #v(3pt)
      #text(size: 7.4pt)[P2's fault may evict a frame belonging to P1 or P3; the number of frames P2 holds can grow or shrink. Better throughput, less isolation.]
    ],
  )
]

#example(title: "Proportional allocation by hand")[
  Three processes have virtual-memory sizes `s_1 = 20`, `s_2 = 50` and `s_3 = 130` pages, and `m = 120` frames are available. Then $S = 20 + 50 + 130 = 200$, so
  $ a_1 = 20/200 times 120 = 12, quad a_2 = 50/200 times 120 = 30, quad a_3 = 130/200 times 120 = 78, $
  and 12 + 30 + 78 = 120 exactly. Equal allocation would have given 40 frames each: P1 can use only 20 of its 40, while P3 receives fewer than a third of the frames its 130 pages need. If the three numbers do not add to `m` after taking floors, adjust the remainders (or keep the spare frames in the free-frame buffer pool); never exceed `m`. A two-process exam variant with `m = 128` and sizes 30 and 215 gives 15.67 → 16 and 112.33 → 112 frames (16 + 112 = 128).
]

#source-note[Sources: Silberschatz 9e §9.5 pp. 421–425 (minimum frames, equal/proportional allocation, global vs local replacement) · Lecture 07 slides 47–50 (deck labels 9.47–9.50).]

// =============================================================================
== 9.6 Thrashing

A process that does not have *enough* frames for the pages it is actively using is in trouble. It faults quickly; because all its resident pages are in active use, the replacement algorithm evicts a page that will be needed again immediately, so it faults again — and again. The page-fault queue for the paging device grows while the ready queue empties. This high paging activity is called *thrashing*.

#definition(title: "Thrashing")[
  A process is *thrashing* if it is spending more time *paging* than *executing*. Thrashing arises when a process has fewer frames than the size of its current locality: every replacement evicts a page that is needed at once, the page-fault rate explodes, effective access time rises sharply and system throughput plunges.
]

=== Cause of thrashing

The textbook's scenario runs as a feedback loop. The operating system monitors CPU utilization; when it is too low, the scheduler increases the *degree of multiprogramming* by admitting another process. With a *global* replacement policy, the new process starts faulting and takes frames away from the processes already running. They need those pages, so they fault too and take frames from others. Faulting processes queue for the paging device; as they wait, the ready queue empties and CPU utilization drops further. The scheduler sees the lower utilization and admits *yet another* process — making everything worse. Thrashing has set in, and the harder the system tries to raise CPU utilization, the lower it falls.

#diagram(caption: [CPU utilization versus degree of multiprogramming (the thrashing curve). Utilization rises as more processes share the CPU, peaks when the frames in memory cover every process's working set, then falls sharply in the thrashing zone where processes spend their time waiting for the paging device. The right column traces the feedback loop and its cure.])[
  #grid(
    columns: (252pt, 1fr),
    column-gutter: 12pt,
    [
      #block(width: 252pt, height: 148pt)[
        #place(top + left, dx: 0pt, dy: 0pt)[#line(start: (32pt, 130pt), end: (32pt, 14pt), stroke: 0.8pt + o-muted)]
        #place(top + left, dx: 0pt, dy: 0pt)[#line(start: (32pt, 130pt), end: (246pt, 130pt), stroke: 0.8pt + o-muted)]
        #place(top + left, dx: 0pt, dy: 0pt)[#polygon(fill: o-muted, (246pt, 130pt), (239pt, 127.5pt), (239pt, 132.5pt))]
        #place(top + left, dx: 0pt, dy: 0pt)[#polygon(fill: o-muted, (32pt, 14pt), (29.5pt, 21pt), (34.5pt, 21pt))]
        #place(top + left, dx: 0pt, dy: 0pt)[#curve(stroke: 1.7pt + o-blue,
          curve.move((34pt, 124pt)),
          curve.cubic((72pt, 120pt), (98pt, 74pt), (134pt, 51pt)),
          curve.cubic((146pt, 42pt), (158pt, 42pt), (170pt, 57pt)),
          curve.cubic((188pt, 84pt), (200pt, 120pt), (228pt, 125pt)),
          curve.cubic((236pt, 126pt), (240pt, 126pt), (243pt, 126pt)),
        )]
        #place(top + left, dx: 0pt, dy: 0pt)[#line(start: (176pt, 42pt), end: (176pt, 128pt), stroke: (paint: o-rust, thickness: 0.7pt, dash: "dashed"))]
        #place(top + left, dx: 146pt, dy: 41pt)[#circle(radius: 2.6pt, fill: o-warm, stroke: 0.6pt + o-rust)]
        #place(top + left, dx: 2pt, dy: 26pt)[#text(font: "DejaVu Sans", size: 5.6pt, fill: o-muted)[CPU util.]]
        #place(top + left, dx: 104pt, dy: 20pt)[#text(font: "DejaVu Sans", size: 5.8pt, weight: "bold", fill: o-blue)[peak]]
        #place(top + left, dx: 180pt, dy: 24pt)[#text(font: "DejaVu Sans", size: 6pt, weight: "bold", fill: o-rust)[thrashing zone]]
        #place(top + left, dx: 36pt, dy: 134pt)[#text(font: "DejaVu Sans", size: 5.4pt, fill: o-muted)[few processes]]
        #place(top + left, dx: 132pt, dy: 134pt)[#text(font: "DejaVu Sans", size: 5.4pt, fill: o-muted)[degree of multiprogramming →]]
        #place(top + left, dx: 180pt, dy: 58pt)[#text(font: "DejaVu Sans", size: 5.6pt, fill: o-rust)[utilization falls]]
      ]
    ],
    [
      #text(font: "DejaVu Sans", size: 6.8pt, weight: "bold", fill: o-blue)[THE FEEDBACK LOOP] \
      #v(3pt)
      #text(size: 8pt)[*1.* CPU utilization is low → the scheduler admits another process (degree of multiprogramming ↑).] \
      #v(3pt)
      #text(size: 8pt)[*2.* Too many processes share the frames: each gets fewer than its locality needs → page faults ↑.] \
      #v(3pt)
      #text(size: 8pt)[*3.* Processes queue for the paging device; the ready queue empties; CPU utilization falls.] \
      #v(3pt)
      #text(size: 8pt)[*4.* Reacting to low utilization by admitting yet another process closes the loop — thrashing.] \
      #v(4pt)
      #block(width: 100%, fill: o-warm, stroke: 0.5pt + o-rust, radius: 2pt, inset: (x: 5pt, y: 3pt))[
        #text(size: 7.6pt)[*Cure:* decrease the degree of multiprogramming — swap out a process and reallocate its frames. Local replacement stops one thrashing process from stealing frames and dragging the others down.]
      ]
    ],
  )
]

=== The working-set model

Thrashing is prevented by giving a process as many frames as it *needs* — which requires estimating its current demand. The *locality model* says that as a process executes it moves from *locality* to *locality*: a locality is a set of pages that are actively used together (the instructions of the current function, its local variables and a subset of globals). If enough frames are allocated to hold the current locality, the process faults while the locality is being loaded and then runs without faulting until it moves to the next locality; if not enough frames are available, it thrashes.

The *working-set model* approximates locality with a *working-set window* of the most recent $Delta$ page references. At time $t$, the working set $"WS"(t)$ is the set of distinct pages referenced in that window; the *working-set size* $"WSS"_i = |"WS"(t)|$ is the number of frames process $i$ needs right now. The total demand is

$ D = sum "WSS"_i . $

If $D > m$ (available frames), some process will not have enough frames and thrashing will occur; the OS selects a process to suspend, writes its pages out, and gives its frames to the others. If $D <= m$, the surplus frames can be used to admit another process or prepage. The choice of $Delta$ matters: too small and the window misses part of the locality; too large and it straddles several localities; if $Delta$ is infinite the working set is every page ever touched. The model is implemented approximately with a timer interrupt every few thousand references: the OS copies and clears each page's reference bit, keeping a few history bits — a page is considered in the working set if any of those bits is on.

#diagram(caption: [Working-set model with window Δ = 8 on the 24-reference sequence 1, 5, 1, 2, 3, 1, 5, 2, 3, 5, 1, 2, 4, 0, 4, 6, 4, 0, 6, 4, 0, 4, 6, 0. Each highlighted row is the window of the 8 most recent references at one instant: t = 8 (refs 1–8) → WS = {1, 2, 3, 5}, WSS = 4; t = 16 (refs 9–16) → WS = {0, 1, 2, 3, 4, 5, 6}, WSS = 7 as the window straddles two localities; t = 22 (refs 15–22) → WS = {0, 4, 6}, WSS = 3.])[
  #let wcell(t, fill: white, tc: o-ink, sz: 5.8pt, bold: false) = block(width: 100%, height: 13.5pt, radius: 1pt, fill: fill, stroke: 0.3pt + o-rule)[#align(center + horizon)[#text(font: "DejaVu Sans", size: sz, fill: tc, weight: if bold { "bold" } else { "regular" })[#t]]]
  #let lab(t, col) = block(width: 100%, height: 13.5pt)[#align(right + horizon)[#text(font: "DejaVu Sans", size: 5.8pt, weight: "bold", fill: col)[#t]]]
  #let drow(prefix, lo, hi, soft, sc) = (
    lab(prefix, sc),
    ..range(1, 25).map(i => if i >= lo and i <= hi { wcell(str(ws-ref.at(i - 1)), fill: soft, tc: sc, bold: true, sz: 6pt) } else { wcell("·", tc: o-rule, sz: 5.4pt) }),
  )
  #let idxrow = (lab("index", o-muted), ..range(1, 25).map(i => wcell(str(i), fill: o-blue-soft, tc: o-muted, sz: 4.9pt)))
  #let refrow = (lab("ref", o-blue), ..range(1, 25).map(i => wcell(str(ws-ref.at(i - 1)), fill: o-blue-soft, tc: o-blue, bold: true, sz: 6.1pt)))
  #let wsrow8 = drow("t = 8", 1, 8, rgb("#eef2f7"), o-blue)
  #let wsrow16 = drow("t = 16", 9, 16, rgb("#eef5f1"), o-green)
  #let wsrow22 = drow("t = 22", 15, 22, o-warm, o-rust)
  #grid(
    columns: (46pt,) + (1fr,) * 24,
    column-gutter: 1pt,
    row-gutter: 1.8pt,
    ..idxrow, ..refrow, ..wsrow8, ..wsrow16, ..wsrow22,
  )
  #v(5pt)
  #text(size: 7.8pt)[*t = 8:* refs 1–8 = 1, 5, 1, 2, 3, 1, 5, 2 → *WS = {1, 2, 3, 5}*, WSS = 4.] \
  #text(size: 7.8pt)[*t = 16:* refs 9–16 = 3, 5, 1, 2, 4, 0, 4, 6 → *WS = {0, 1, 2, 3, 4, 5, 6}*, WSS = 7 — the peak in this trace, while the window spans two localities.] \
  #text(size: 7.8pt)[*t = 22:* refs 15–22 = 4, 6, 4, 0, 6, 4, 0, 4 → *WS = {0, 4, 6}*, WSS = 3.]
]

The demand test is simple arithmetic once the working-set sizes are known. If four processes have working-set sizes 4, 3, 5 and 2 and only `m = 12` frames exist, then $D = 4 + 3 + 5 + 2 = 14 > 12$: the system is thrashing. Suspending the process of size 5 drops the demand to 4 + 3 + 2 = 9 ≤ 12, and the freed frames are reallocated to the survivors. If the window is doubled to 16 references on the trace above, the working set at t = 22 spans refs 7–22 and covers {0, 1, 2, 3, 4, 5, 6} — WSS = 7 instead of 3 — showing how an oversized window blurs locality.

=== Page-fault frequency

The working-set model needs bookkeeping and a good choice of $Delta$. *Page-fault frequency (PFF)* controls thrashing directly by watching each process's fault rate against two thresholds:

- Fault rate *above the upper bound* → the process needs more frames; allocate another frame to it.
- Fault rate *below the lower bound* → the process has more frames than it needs; remove one.
- If the rate is too high and *no free frame is available*, select some process and swap it out; distribute the freed frames to the processes with high fault rates.

#diagram(caption: [Page-fault frequency (PFF) control. The fault rate falls as a process receives more frames. A rate above the upper bound (rust dot) triggers allocating one more frame; a rate between the bounds (green dot) means the allocation is acceptable; a rate below the lower bound (blue dot) triggers removing one frame.])[
  #grid(
    columns: (238pt, 1fr),
    column-gutter: 12pt,
    [
      #block(width: 238pt, height: 138pt)[
        #place(top + left, dx: 34pt, dy: 46pt)[#rect(width: 196pt, height: 38pt, fill: o-green-soft, stroke: none)]
        #place(top + left, dx: 0pt, dy: 0pt)[#line(start: (30pt, 120pt), end: (30pt, 12pt), stroke: 0.8pt + o-muted)]
        #place(top + left, dx: 0pt, dy: 0pt)[#line(start: (30pt, 120pt), end: (234pt, 120pt), stroke: 0.8pt + o-muted)]
        #place(top + left, dx: 0pt, dy: 0pt)[#polygon(fill: o-muted, (234pt, 120pt), (227pt, 117.5pt), (227pt, 122.5pt))]
        #place(top + left, dx: 0pt, dy: 0pt)[#line(start: (34pt, 46pt), end: (230pt, 46pt), stroke: (paint: o-rust, thickness: 0.7pt, dash: "dashed"))]
        #place(top + left, dx: 0pt, dy: 0pt)[#line(start: (34pt, 84pt), end: (230pt, 84pt), stroke: (paint: o-green, thickness: 0.7pt, dash: "dashed"))]
        #place(top + left, dx: 0pt, dy: 0pt)[#curve(stroke: 1.5pt + o-blue,
          curve.move((44pt, 26pt)),
          curve.cubic((72pt, 30pt), (82pt, 56pt), (110pt, 64pt)),
          curve.cubic((146pt, 74pt), (170pt, 96pt), (218pt, 102pt)),
        )]
        #place(top + left, dx: 49pt, dy: 24pt)[#circle(radius: 2.6pt, fill: o-rust)]
        #place(top + left, dx: 107pt, dy: 61pt)[#circle(radius: 2.6pt, fill: o-green)]
        #place(top + left, dx: 182pt, dy: 91pt)[#circle(radius: 2.6pt, fill: o-blue)]
        #place(top + left, dx: 2pt, dy: 28pt)[#text(font: "DejaVu Sans", size: 5.6pt, fill: o-muted)[fault rate]]
        #place(top + left, dx: 146pt, dy: 126pt)[#text(font: "DejaVu Sans", size: 5.4pt, fill: o-muted)[frames per process →]]
        #place(top + left, dx: 164pt, dy: 32pt)[#text(font: "DejaVu Sans", size: 5.7pt, weight: "bold", fill: o-rust)[upper bound]]
        #place(top + left, dx: 164pt, dy: 73pt)[#text(font: "DejaVu Sans", size: 5.7pt, weight: "bold", fill: o-green)[lower bound]]
        #place(top + left, dx: 74pt, dy: 2pt)[#text(font: "DejaVu Sans", size: 5.6pt, weight: "bold", fill: o-rust)[above upper: add a frame]]
        #place(top + left, dx: 106pt, dy: 107pt)[#text(font: "DejaVu Sans", size: 5.6pt, weight: "bold", fill: o-blue)[below lower: remove a frame]]
      ]
    ],
    [
      #text(font: "DejaVu Sans", size: 6.8pt, weight: "bold", fill: o-blue)[PFF IN ONE GLANCE] \
      #v(3pt)
      #text(size: 8pt)[*Rust dot* — fault rate > upper bound: the process is short of frames. Allocate it another frame.] \
      #v(3pt)
      #text(size: 8pt)[*Green dot* — fault rate between the bounds: allocation is acceptable; do nothing.] \
      #v(3pt)
      #text(size: 8pt)[*Blue dot* — fault rate < lower bound: the process has spare frames; remove one and give it to a process that needs it.] \
      #v(4pt)
      #block(width: 100%, fill: o-warm, stroke: 0.5pt + o-rust, radius: 2pt, inset: (x: 5pt, y: 3pt))[
        #text(size: 7.6pt)[If the rate climbs and *no free frames exist*, swap out some process and give its frames to the high-fault-rate processes — otherwise the system is thrashing.]
      ]
    ],
  )
]

#keypoint[
  *Thrashing is a feedback failure, not a slow disk.* Adding processes when CPU utilization is low reduces the frames per process, raises faults, lengthens the paging queue and lowers utilization further. Either measure the need directly — keep every process's working set resident and suspend one when $D > m$ — or regulate the fault rate with PFF bounds. In practice, the best cure is enough physical memory that all working sets fit.
]

#pitfall[
  Two exam traps in §9.6. (1) Thrashing is *too few* frames for the active locality, not too many — Final 2023 Q1 #11 states the reverse. (2) Thrashing and swapping are different: swapping moves whole processes between memory and disk; thrashing is the *phenomenon* of excessive page faults due to insufficient memory. Also remember the working set is defined over the *most recent* $Delta$ references (the past, not the future), and that `WSS` is the number of *distinct* pages in that window, not the window length.
]

#source-note[Sources: Silberschatz 9e §9.6 pp. 425–430 (Figures 9.18–9.21: thrashing, locality in a memory-reference pattern, working-set model, page-fault frequency; §9.6.1–9.6.4) · Lecture 07 slides 52–60 (deck labels 9.52–9.60: cause of thrashing, working set, PFF, working set and page-fault rates).]

// =============================================================================
== Exam focus

Chapter 9 appears in the published finals in two registers. Final 2025 Q1 #2–3, #9 and Q2 #22, #39–40 test core virtual-memory terms; its second printed Q3 is a 20-reference LRU/FIFO trace. The earlier numerical papers ask for page-replacement counts: Final 2023 Q3.68–70 asks for LRU, FIFO and Optimal as three separate 1.5-mark MCQs (choices 6/9/12/15), and Final 2024 Q2.4 asks for all three in a 5-mark written answer. Both print the textbook's 22-reference string `7, 0, 1, 2, 0, 3, 0, 4, 2, 3, 0, 3, 0, 3, 2, 1, 2, 0, 1, 7, 0, 1` with 3 frames — on that string *LRU = 12, OPT = 9, FIFO = 15*, exactly the 6/9/12/15 menu (the scanned 2023 paper prints the same 22-reference string; always trace the string as printed in your paper). The *conceptual* items are MCQs and T/F statements: Final 2024 Q1 #24–37, Final 2023 Q1 #1–11 and Q2 #50–57 walk through the definition boxes of §§9.1–9.6.

#exam-note[
  *Final 2025 second printed Q3 (PDF p. 5; Silberschatz 9e §9.4; Lecture 07 slides 32–38).* The paper's 20-reference string is `7, 0, 1, 2, 0, 3, 0, 4, 2, 3, 0, 3, 2, 1, 2, 0, 1, 7, 0, 1` with 3 initially empty frames. Correct totals: *LRU = 12* and *FIFO = 15* faults. It differs from the textbook's 22-reference worked string above; trace the paper's printed string, not the textbook one.
]

=== The frame-table answer template

#exam-note[
  *Lay out the table once and reuse it for any algorithm.*

  + *Header:* one column per reference, numbered 1…`n`; write the page number below the index. *Rows:* `F1, F2, F3` (all empty at the start), then a `fault?` row. A `victim` row is optional.
  + *For each column, in order:* (1) is the referenced page already in a frame? → *hit*: copy the previous column down unchanged and write `H`; (2) otherwise it is a *fault*: write `F`, fill an empty frame if one exists, otherwise overwrite the victim's page *in the same frame row* (never shift the other frames); (3) copy the rest of the frames across.
  + *Which frame is the victim?* *FIFO* — the page loaded earliest (keep a load-order queue, not last-use). *OPT* — look *right* from the current column: the page whose next use is farthest away, with "never used again" treated as infinity. *LRU* — look *left* from the current column: the page whose last use is oldest.
  + *Finish:* count only the `F` entries and label the total "page faults". The first three references (for 3 frames) always fault; replacements = faults − 3. *Safety checks:* OPT must be ≤ LRU and ≤ FIFO; a hit must leave all three frames identical to the previous column; if the counts do not fit the choices, re-walk column by column.

  *For the 5-mark essay* draw three clean tables (LRU, FIFO, OPT) and end each with a line such as "LRU = 12 page faults"; unexplained tables lose the method marks. *For the MCQ* sketch the same table on the bubble sheet before choosing — do not guess.

  *Two small MCQ calculations.* Proportional allocation: $S = sum s_i$, then $a_i = (s_i / S) times m$; round down, share out the remainder, check $sum a_i <= m$. With `m = 128`, `s_1 = 30`, `s_2 = 215`: $S = 245$, $a_1 = 30/245 times 128 = 15.67 -> 16$ and $a_2 = 215/245 times 128 = 112.33 -> 112$. Effective access time: $ "EAT" = (1 - p) times "ma" + p times "fault time" $; convert milliseconds to nanoseconds first (8 ms = 8,000,000 ns), and double the fault time if the victim is dirty.
]

#pitfall[
  *Wording that flips a T/F or MCQ answer:* thrashing means *too few* frames for the active locality, not too many; the *valid* bit says "in memory", the *dirty* (modify) bit says "written since loaded"; *global* replacement chooses among *all* frames, *local* only among the process's own; second chance *clears* a reference bit from 1 to 0 as it skips that page; Belady's anomaly belongs to *FIFO*, not to LRU or OPT (they are stack algorithms); a *page fault* happens only when the valid bit is 0 — a TLB miss alone is not a page fault; zero-fill-on-demand *erases* the old contents by zeroing the frame when it is allocated; in *second chance* the new page replaces the first page found with reference bit 0.
]

=== Exam question map

#dtable(
  caption: [Chapter 9 exam alignment. Items are paraphrased by topic and format, not reproduced verbatim.],
  columns: (0.95fr, 2.1fr, 1.25fr),
  header: ("Exam item", "What it asks — and the answer in one line", "Where to revise"),
  rows: (
    ([Final 2023 Q3.68–70], [Three 1.5-mark MCQs: LRU, FIFO and Optimal fault counts for a 22-reference string with 3 frames; choices 6 / 9 / 12 / 15. Textbook string → LRU 12, FIFO 15, OPT 9 (check the printed last reference).], [§9.4 frame tables; OPT looks right, LRU left, FIFO load order.]),
    ([Final 2024 Q2.4], [5-mark written part: for the same textbook string and 3 frames, calculate the page faults under (i) LRU, (ii) FIFO, (iii) Optimal. Same three counts: 12, 15, 9.], [§9.4; draw all three tables and label the totals.]),
    ([Final 2024 Q1 #24–37], [MCQs: a page not in memory → page fault; COW's benefit (memory-efficient process creation); Belady's anomaly → FIFO; working set = pages used; second chance uses the reference bit; swap space holds pages not in main memory; lazy swapper brings pages in only when needed; thrashing → low CPU utilization from excessive paging; EAT = average access time including faults; global takes all frames, local only the process's own; enhanced second chance = reference + modify bits; clock = circular buffer approximating LRU; proportional allocation `m = 128`, `s = 30, 215` → 16 and 112.], [Definition and pitfall boxes in §9.2–§9.6; §9.4 clock diagram; §9.5 worked example.]),
    ([Final 2023 Q1 #1–11 (T/F)], [Statements on: VM and throughput; a resident page does not fault; the page-fault handler is OS code reached by a trap; a fault may switch to another process while the page is read from disk; EAT measures demand-paging performance; zero-fill-on-demand erases old contents; the dirty bit avoids needless write-back; frame allocation decides frames per process; second chance clears the reference bit when it skips a page; equal allocation divides `m` by `n` (100 frames, 5 processes → 20 each); thrashing means too few frames, not too many.], [§9.1, §9.2, §9.3, §9.4.5, §9.5, §9.6 definition boxes.]),
    ([Final 2023 Q2 #50–57], [MCQs: global vs local replacement; thrashing vs swapping; the main advantage of virtual memory; valid bit vs dirty bit; the basic idea of demand paging; which algorithm suffers Belady's anomaly (FIFO); what the working set is (the pages the process is currently using — the most recent Δ references).], [§9.4 second chance/Belady; §9.5 global vs local; §9.6 working set and thrashing.]),
    ([Final 2025 Q1 #2–3, #9; Q2 #22, #39–40], [Demand paging need not load the whole process; FIFO, not LRU, can show Belady's anomaly; working set helps prevent thrashing; define thrashing and virtual memory; dirty bit avoids writing back an unmodified victim.], [PDF pp. 1–2 · §§9.1–9.2, 9.4, 9.6 · Lecture 07 slides 4–22, 26–45, 52–60.]),
    ([Final 2025 second Q3], [20-reference, 3-frame LRU/FIFO trace from PDF p. 5: LRU = 12, FIFO = 15. This differs from the textbook's 22-reference string above.], [§9.4 · Lecture 07 slides 32–38 · Lab 6 slides 39–46.]),
    ([Lab 6 slides 39–46], [Solving a page-replacement question from the lab frame-trace conventions; the FIFO / OPT / LRU recipe; the Belady challenge (FIFO: 9 faults with 3 frames vs 10 faults with 4).], [§9.4 frame-table conventions and Belady diagram.]),
  ),
)

#keypoint[
  *Ten one-liners worth memorising.* (1) Demand paging = load a page only when referenced; lazy swapper never brings a page in unless needed; pure demand paging starts with none. (2) Page fault: trap → validate reference → find free frame (else replace) → swap in → update page table + TLB → restart the instruction. (3) COW: `fork()` shares pages until a write; only written pages are copied (efficient process creation); `vfork()` shares the parent's space directly without COW. (4) Belady's anomaly = more frames can mean more faults under FIFO. (5) Second chance = FIFO + reference bit in a clock ring; enhanced second chance = (reference, modify) classes, replace the lowest nonempty class, (0,0) first. (6) EAT = (1 − p)·ma + p·fault time. (7) Equal allocation = m/n; proportional allocation = (s_i/S)·m. (8) Global replacement takes any frame; local only the process's own. (9) Working set = distinct pages in the last Δ references; WSS its size; D = Σ WSS > m → thrash. (10) Thrashing = more time paging than executing; cure = reduce the degree of multiprogramming.
]

#source-note[Sources: OS Final 2025.pdf pp. 1–2, 5 (120-minute duration assumed; no official key supplied); Final 2023 Q1 #1–11, Q2 #50–57, Q3.68–70; Final 2024 Q1 #24–37, Q2.4 (paraphrased); Silberschatz 9e §9.1–9.6 pp. 397–430; Lecture 07 slides 4–60; Lab 6 slides 34–47. The textbook reference string and its 3-frame counts (FIFO 15, OPT 9, LRU 12) are quoted from the textbook, not from an exam paper.]
