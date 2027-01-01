#import "../lib/os.typ": *

#show: os-guide-doc.with(
  chapter-label: "Chapter 8",
  title: "Main Memory",
  range: "Sections 8.1–8.6",
  description: "How the operating system gives each process its own address space: address binding and the MMU, swapping, contiguous allocation with first-fit, best-fit and worst-fit, segmentation, paging with the TLB and effective access time, and the page-table structures that keep large address spaces manageable.",
  lectures: "Lecture 06",
  exam-matters: "Chapter 8 carries the big drawing question on both published finals — draw only the logical-to-physical address translation for contiguous allocation, paging and segmentation (Final 2023 Q5, 9 marks; Final 2024 Q2.2, 10 marks). Final 2025 adds objective items (Q1 #5–6, #8; Q2 #33–38) and a TLB effective-access-time calculation in printed Q3. Other coverage includes Final 2023 paging arithmetic (Q3.65–67: page size, offset bits and maximum pages with a 12 KB kernel) and conceptual MCQ / true-false items on logical vs physical addresses, base/limit and relocation registers, dynamic loading and dynamic linking, fragmentation, segmentation vs paging, TLB and effective access time, and hierarchical / hashed / inverted page tables. The labs practise first-fit, best-fit, worst-fit and paging translation with the same recipe as the exam.",
)

// ---- local helpers ----------------------------------------------------------
#let dtable(caption: none, columns: auto, header: (), rows: ()) = figure(
  kind: "table",
  supplement: [Table],
  caption: caption,
  data-table(columns: columns, header: header, rows: rows),
)

#let sm(txt) = text(font: "DejaVu Sans", size: 6.9pt, fill: o-muted)[#txt]

// One coloured cell for dense diagrams.
#let cellblk(txt, fill: white, sc: o-muted, tc: o-ink, dashed: false, size: 6.8pt, h: none) = block(
  width: 100%,
  height: if h == none { auto } else { h },
  inset: (x: 3pt, y: 3pt),
  radius: 1.5pt,
  fill: fill,
  stroke: if dashed { (paint: sc, thickness: 0.6pt, dash: "dashed") } else { 0.6pt + sc },
)[#align(center + horizon)[#text(font: "DejaVu Sans", size: size, fill: tc)[#txt]]]

// Small diagram heading and a register chip.
#let dh(txt) = text(font: "DejaVu Sans", size: 7pt, weight: "bold", fill: o-blue)[#upper[#txt]]
#let reg(name, val) = block(
  width: 100%,
  inset: (x: 5pt, y: 3pt),
  radius: 2pt,
  stroke: 0.7pt + o-blue,
  fill: o-blue-soft,
)[
  #align(center)[
    #text(font: "DejaVu Sans", size: 6.4pt, weight: "bold", fill: o-blue)[#name] \
    #text(font: "DejaVu Sans Mono", size: 8.2pt)[#val]
  ]
]

// Colours reused across memory diagrams.
#let c-os = rgb("#e7e3da")
#let c-proc = o-blue-soft
#let c-new = o-warm
#let c-hole = white
#let c-share = o-green-soft
#let c-data = rgb("#efeaf7")

// =============================================================================
== 8.1 Background

Memory is a large array of bytes, each with its own address. The CPU fetches instructions from memory according to the program counter; a typical instruction-execution cycle fetches an instruction, decodes it and may fetch operands from memory, executes the instruction and stores results back. The memory unit sees only a stream of addresses together with read or write requests — it does not know how an address was generated (program counter, indexing, indirection, literal address) or whether it refers to instructions or data. Before a process can run, its program and data must be brought from disk into memory, bound to physical addresses, and protected from every other process.

=== 8.1.1 Basic hardware and memory protection

Main memory and the registers built into the CPU are the only general-purpose storage the CPU can access directly: machine instructions take memory addresses, but none take disk addresses. Any instruction in execution, and any data it uses, must therefore be in memory or in registers; data on disk must be moved into memory before the CPU can operate on it.

- *Registers* are generally accessible within one CPU clock cycle or less.
- *Main memory* is reached over the memory bus and an access may take many cycles of the CPU clock, so the processor normally *stalls* while waiting for the data. Because memory is accessed so frequently, a fast *cache* sits between the CPU and main memory (typically on the CPU chip); the hardware manages it automatically, with no operating-system control.
- *Protection* is the second hardware concern: the OS must be protected from user processes, and on multiuser systems user processes from one another. The OS cannot afford to intervene between the CPU and every memory access — the performance penalty would be too large — so the checks are made in hardware.

Each process needs a separate memory space. To determine the range of legal addresses, hardware uses a pair of registers — usually a *base* and a *limit* — as in Figure 1. The base register holds the smallest legal physical memory address; the limit register specifies the size of the range.

#definition(title: "Base and limit registers")[
  *Base register* — holds the smallest legal physical memory address of the process. *Limit register* — specifies the size of the range of legal addresses. Together they define the process's logical address space. The CPU compares every address generated in *user mode* with the two registers; an attempt to access memory outside the range traps to the operating system as a fatal addressing error. Base and limit can be loaded only by the OS using a privileged instruction, so a user program cannot change them. While executing in *kernel mode*, the OS has unrestricted access to both OS and user memory (to load programs, dump them on errors, perform I/O, and so on).
]

#diagram(caption: [Hardware address protection with base and limit registers (after Figure 8.2). The CPU first checks the address generated in user mode against the *limit*; only an address below the limit has the *base* added to become a physical address. Any other access traps to the operating system. The example values are the book's: base 300,040 and limit 120,900 define the legal physical range 300,040 … 420,939.])[
  #grid(
    columns: (0.9fr, auto, 1.35fr, auto, 1.45fr, auto, 1.05fr),
    column-gutter: 4pt,
    align: horizon,
    obox("CPU", [logical address `A` \ user mode], fill: c-proc, sc: o-blue),
    harr(),
    block(width: 100%, fill: c-new, stroke: 0.8pt + o-rust, radius: 2pt, inset: (x: 5pt, y: 5pt))[
      #align(center)[
        #text(font: "DejaVu Sans", size: 7.2pt, weight: "bold", fill: o-rust)[Compare `A` < limit ?] \
        #v(2pt)
        #text(font: "DejaVu Sans", size: 6.6pt)[limit register = *120,900*]
      ]
    ],
    harr(label: [yes]),
    block(width: 100%, fill: o-green-soft, stroke: 0.8pt + o-green, radius: 2pt, inset: (x: 5pt, y: 5pt))[
      #align(center)[
        #text(font: "DejaVu Sans", size: 7.2pt, weight: "bold", fill: o-green)[Add base] \
        #v(2pt)
        #text(font: "DejaVu Sans", size: 6.8pt)[physical = `A` + base] \
        #text(font: "DejaVu Sans", size: 6.6pt)[base register = *300,040*]
      ]
    ],
    harr(),
    obox("Memory", [physical address \ 300,040 … 420,939], fill: c-proc, sc: o-blue),
  )
  #v(4pt)
  #grid(
    columns: (1.05fr, 1.25fr),
    column-gutter: 14pt,
    [
      #align(center)[#varr(label: [no], h: 3pt)]
      #block(width: 100%, fill: white, stroke: 0.7pt + o-rust, radius: 2pt, inset: (x: 6pt, y: 4pt))[
        #align(center)[#text(font: "DejaVu Sans", size: 7pt, weight: "bold", fill: o-rust)[TRAP TO OS — ADDRESSING ERROR] \ #text(size: 7.8pt)[fatal error: access outside the process's legal range]]
      ]
    ],
    [
      #block(width: 100%, fill: c-proc, stroke: 0.5pt + o-blue, radius: 2pt, inset: (x: 6pt, y: 4pt))[
        #align(center)[
          #text(size: 8pt)[`A` = 0 → 300,040 · `A` = 120,899 → 420,939 · `A` = 120,900 → trap]
        ]
      ]
      #v(3pt)
      #sm[Legal physical addresses are base … base + limit − 1. The comparison is made against the logical address *before* the base is added.]
    ]
  )
]

#example(title: "Base and limit arithmetic")[
  With base = 300,040 and limit = 120,900 the last legal physical address is $300040 + 120900 - 1 = 420939$. Logical address 0 maps to 300,040; logical address 120,899 passes the check ($120899 < 120900$) and maps to $300040 + 120899 = 420939$; logical address 120,900 (and anything larger, such as 420,939 used as a logical address) fails the check and traps. Notice that the limit is a *size*, not an address: the check is `A < limit`, never `A < base + limit`.
]

=== 8.1.2 Address binding

Programs waiting on disk to be brought into memory form the *input queue*. Addresses are represented in different ways at different stages of a program's life. In the source program they are generally *symbolic* (a variable name such as `count`). A compiler binds symbolic addresses to *relocatable* addresses (for example, "14 bytes from the beginning of this module"). The linkage editor or loader binds relocatable addresses to *absolute* addresses (for example, 74014). Each binding is a mapping from one address space to another. Most systems let a user process reside in any part of physical memory, so its first address need not be 00000 — but that freedom depends on *when* the binding is done, as Figure 2 shows.

#diagram(caption: [Address binding: when a symbolic address becomes a physical address. A source program uses symbolic addresses; the compiler produces relocatable addresses at compile time; the linker/loader binds them to absolute addresses at load time; and under execution-time binding the MMU translates a logical address to a physical one while the process runs. Most general-purpose OSs use execution-time binding.])[
  #let stg(title, sub, body, fill, sc) = block(width: 100%, fill: fill, stroke: 0.7pt + sc, radius: 2pt, inset: (x: 5pt, y: 5pt))[
    #text(font: "DejaVu Sans", size: 6.8pt, weight: "bold", fill: sc)[#title] \
    #text(font: "DejaVu Sans", size: 6.1pt, fill: o-muted)[#sub] \
    #v(3pt)
    #text(size: 7.6pt)[#body]
  ]
  #grid(
    columns: (1fr, auto, 1fr, auto, 1.25fr, auto, 1.15fr),
    column-gutter: 4pt,
    align: horizon,
    stg("SOURCE", "symbolic", [variable `count`], o-blue-soft, o-blue),
    harr(),
    stg("OBJECT MODULE", "relocatable", ["14 bytes from the \ start of this module"], o-green-soft, o-green),
    harr(),
    stg("LOAD MODULE", "absolute", [loader/linker binds to \ address `74014`], o-warm, o-rust),
    harr(),
    stg("IN-MEMORY IMAGE", "running", [MMU maps logical → physical \ at execution time], c-proc, o-blue),
  )
  #v(4pt)
  #grid(
    columns: (1fr, 1fr, 1fr),
    column-gutter: 6pt,
    [
      #block(width: 100%, fill: o-blue-soft, stroke: 0.6pt + o-blue, radius: 2pt, inset: (x: 5pt, y: 4pt))[
        #text(font: "DejaVu Sans", size: 6.8pt, weight: "bold", fill: o-blue)[COMPILE TIME] \
        #text(size: 7.8pt)[*Absolute code* if the residence is known in advance (MS-DOS `.COM`). If the starting location changes later → *recompile*. Logical = physical.]
      ]
    ],
    [
      #block(width: 100%, fill: o-green-soft, stroke: 0.6pt + o-green, radius: 2pt, inset: (x: 5pt, y: 4pt))[
        #text(font: "DejaVu Sans", size: 6.8pt, weight: "bold", fill: o-green)[LOAD TIME] \
        #text(size: 7.8pt)[*Relocatable code* from the compiler; final binding when loaded. If the starting address changes → *reload* the code. Logical = physical.]
      ]
    ],
    [
      #block(width: 100%, fill: c-new, stroke: 0.6pt + o-rust, radius: 2pt, inset: (x: 5pt, y: 4pt))[
        #text(font: "DejaVu Sans", size: 6.8pt, weight: "bold", fill: o-rust)[EXECUTION TIME] \
        #text(size: 7.8pt)[Binding delayed until run time if the process can move; needs hardware address maps (base/limit, MMU). Logical ≠ physical. *Used by most general-purpose OSs.*]
      ]
    ],
  )
  #v(4pt)
  #block(width: 100%, fill: white, stroke: (paint: o-muted, thickness: 0.6pt, dash: "dashed"), radius: 2pt, inset: (x: 6pt, y: 3pt))[
    #align(center)[#text(font: "DejaVu Sans", size: 7pt, fill: o-muted)[DYNAMIC LINKING (execution time) — a system library is linked when the program runs, not combined into the binary at load time (slide 14).]]
  ]
]

=== 8.1.3 Logical versus physical address space

An address generated by the CPU is a *logical address*; an address seen by the memory unit — the value loaded into the memory-address register — is a *physical address*. Compile-time and load-time binding generate *identical* logical and physical addresses. Execution-time binding generates *different* ones; in that case the logical address is usually called a *virtual address*. The set of all logical addresses generated by a program is the *logical address space*; the set of all corresponding physical addresses is the *physical address space*.

The run-time mapping from virtual to physical addresses is performed by a hardware device called the *memory-management unit (MMU)*. One simple MMU generalizes the base-register scheme: the base register is now called a *relocation register*, whose value is added to every address generated by a user process at the moment the address is sent to memory (Figure 3). If the relocation register holds 14,000, a user reference to address 0 is dynamically relocated to 14,000, and an access to address 346 maps to 14,346.

#diagram(caption: [Dynamic relocation using an MMU (after Figure 8.4). The relocation register holds the base physical address 14,000 and is added to every logical address the CPU emits. Logical address 346 becomes physical address 14,346; the user program only ever sees logical addresses 0 … max.])[
  #grid(
    columns: (0.95fr, auto, 1.5fr, auto, 1.15fr),
    column-gutter: 5pt,
    align: horizon,
    obox("CPU", [logical address \ *346* \ (0 … max)], fill: c-proc, sc: o-blue),
    harr(label: [346], w: 28pt),
    block(width: 100%, fill: o-green-soft, stroke: 0.8pt + o-green, radius: 2pt, inset: (x: 7pt, y: 6pt))[
      #align(center)[
        #text(font: "DejaVu Sans", size: 7.2pt, weight: "bold", fill: o-green)[MMU — ADDER] \
        #v(3pt)
        #reg("relocation register (base)", "14000")
        #v(2pt)
        #text(font: "DejaVu Sans", size: 7.2pt)[physical = logical + relocation = 346 + 14,000]
      ]
    ],
    harr(label: [14,346], w: 34pt),
    obox("Memory", [physical address \ *14,346* \ (R … R + max)], fill: c-proc, sc: o-blue),
  )
  #v(4pt)
  #grid(
    columns: (1.1fr, 1fr),
    column-gutter: 10pt,
    [
      #block(width: 100%, fill: c-proc, stroke: 0.5pt + o-blue, radius: 2pt, inset: (x: 6pt, y: 4pt))[
        #align(center)[#text(size: 8pt)[logical 0 → 14,000 · logical 346 → 14,346 · logical `x` → 14,000 + `x`]]
      ]
    ],
    [
      #sm[The base (relocation) register is loaded by the dispatcher on a context switch and can be changed only by the OS. The user program may compute, store and compare addresses such as 346, but only when an address is used to access memory does the MMU add the relocation value.]
    ]
  )
]

=== 8.1.4 Dynamic loading

In the simple model above, the entire program and all its data must be in physical memory before the process can execute, so a process is limited to the size of physical memory. *Dynamic loading* improves memory-space utilization: a routine is *not loaded until it is called*. All routines are kept on disk in a *relocatable load format*; the main program is loaded into memory and executed. When the main program calls a routine, it first checks whether the routine has been loaded. If not, the *relocatable linking loader* is called to load the desired routine into memory and to update the program's address tables; control then passes to the newly loaded routine.

The advantage is that a routine is loaded only when it is needed. This is especially useful when a large amount of code is needed to handle infrequently occurring cases, such as error routines: the total program may be large, but the portion actually loaded is much smaller. Dynamic loading does *not* require special support from the operating system — it is the responsibility of the program's designers, although the OS may help by providing library routines that implement it.

=== 8.1.5 Dynamic linking and shared libraries

*Static linking* treats system libraries like any other object module: the loader combines them into the binary program image, so every program includes a copy of the library routines it references. *Dynamic linking* postpones the linking of system libraries until execution time. Without dynamic linking, each program would carry its own copy of its language library, wasting both disk space and main memory.

With dynamic linking, a small piece of code called a *stub* is included in the image for each library-routine reference. When the stub is executed, it checks whether the needed routine is already in memory; if not, it loads the routine. Either way, the stub replaces itself with the address of the routine and executes it, so the next time that code is reached the library routine is called directly with no further linking cost. All processes that use a language library therefore execute only *one copy* of the library code.

Dynamic linking also simplifies library updates: a library may be replaced by a new version, and programs that reference it automatically use the new version. To avoid incompatible versions, version information is kept in both the program and the library; minor changes keep the same version number, major changes increment it, and more than one version may be loaded at once.

#keypoint[
  *Dynamic loading vs dynamic linking.* Dynamic loading delays *loading* a routine until it is called — no special OS support, the program checks whether the routine is present and invokes a relocatable linking loader (useful for rarely used code such as error routines). Dynamic linking delays *linking* of system libraries until execution time — a stub per library reference locates or loads the routine and then replaces itself with its address; all processes share one copy of the library code (shared libraries); it generally *requires help from the OS* when processes are protected, because only the OS can check whether a routine is in another process's memory or allow several processes to access the same addresses.
]

#pitfall[
  *Three confusions about binding and registers.* (1) The base (relocation) register is *added* to the logical address; the limit register is *compared* with the logical address (a size, not an end address). (2) A user program never sees physical addresses — under execution-time binding, *logical* and physical addresses differ; under compile-time and load-time binding they are the same. (3) Dynamic loading is done by the program without special OS support; dynamic linking / shared libraries need OS support when processes are protected.
]

#source-note[Sources: Silberschatz 9e §8.1 pp. 351–358 (Figures 8.1–8.4; §8.1.4–8.1.5 dynamic loading and dynamic linking pp. 357–358) · Lecture 06 slides 4–14 (deck labels 8.4–8.14: background 8.4, base and limit 8.5–8.6, address binding 8.7–8.9, logical vs physical 8.10, MMU and relocation 8.11–8.13, dynamic linking 8.14). Dynamic loading is from the book; the deck carries its bullets on slide 12 under a duplicated "Dynamic Relocation" title and the relocation-register figure on slide 13.]

// =============================================================================
== 8.2 Swapping

A process must be in memory to be executed. *Swapping* temporarily moves a process out of memory to a *backing store* and later brings it back for continued execution. This lets the total physical address space of all processes exceed the real physical memory of the system, increasing the degree of multiprogramming.

The backing store is commonly a fast disk. It must be large enough to hold copies of all memory images for all users, and it must provide direct access to those images.

=== 8.2.1 Standard swapping

Standard swapping moves *whole processes* between main memory and the backing store. The system keeps a ready queue of all ready-to-run processes whose memory images are either in memory or on the backing store. When the CPU scheduler selects a process, the dispatcher checks whether it is in memory. If it is not, and there is no free memory region, the dispatcher swaps out a process currently in memory and swaps in the desired process; it then reloads registers and transfers control to the selected process. A special variant used with priority-based scheduling is *roll out, roll in*: a lower-priority process is swapped out so that a higher-priority process can be loaded and executed.

The context-switch time in a swapping system is high. The major part of swap time is *transfer time*, and total transfer time is directly proportional to the amount of memory swapped:

$ "transfer time" = ("amount of memory swapped") / ("transfer rate of backing store") . $

A process that is swapped out does not necessarily have to return to the same physical addresses; that depends on the address binding method (slide 17). With execution-time binding and dynamic relocation it can be placed anywhere; absolute code bound at compile or load time would have to return to its original addresses.

#diagram(caption: [Swapping: main memory and the backing store on disk (left), and the transfer-time timeline for the book's example (right). A 100 MB process is swapped out at 50 MB/s in 2 s (2,000 ms); swapping it back in takes another 2 s, so the swapping component of the context switch is about 4,000 ms.])[
  #grid(
    columns: (1.08fr, 1fr),
    column-gutter: 14pt,
    [
      #dh[Main memory ↔ backing store] \
      #v(4pt)
      #grid(
        columns: (1fr, auto, 1fr),
        column-gutter: 6pt,
        align: horizon,
        [
          #block(width: 100%, fill: white, stroke: 0.6pt + o-muted, radius: 2pt, inset: (x: 5pt, y: 4pt))[
            #align(center)[#text(font: "DejaVu Sans", size: 6.8pt, weight: "bold", fill: o-blue)[MAIN MEMORY]] \
            #v(3pt)
            #membar((("OS", 1, c-os), ("P1", 2, c-proc), ("P2", 2, o-green-soft), ("free", 1, none)), h: 24pt)
            #v(3pt)
            #text(size: 7.6pt)[process P1 is swapped out; P2 is swapped in]
          ]
        ],
        [
          #align(center)[
            #text(size: 9pt, fill: o-muted)[⇄] \
            #v(2pt)
            #text(font: "DejaVu Sans", size: 6.4pt, fill: o-muted)[swap out \ / swap in]
          ]
        ],
        [
          #block(width: 100%, fill: white, stroke: 0.6pt + o-muted, radius: 2pt, inset: (x: 5pt, y: 4pt))[
            #align(center)[#text(font: "DejaVu Sans", size: 6.8pt, weight: "bold", fill: o-rust)[BACKING STORE (FAST DISK)]] \
            #v(3pt)
            #membar((("P4", 1, c-proc), ("P1", 2, c-new), ("P2", 1, o-green-soft)), h: 24pt)
            #v(3pt)
            #text(size: 7.6pt)[holds copies of memory images for all users; direct access]
          ]
        ],
      )
      #v(4pt)
      #block(width: 100%, fill: c-new, stroke: 0.5pt + o-rust, radius: 2pt, inset: (x: 6pt, y: 3pt))[
        #align(center)[#text(size: 7.8pt)[*Roll out / roll in:* lower-priority process out, higher-priority process in (priority-based scheduling).]]
      ]
    ],
    [
      #dh[Transfer time — 100 MB at 50 MB/s] \
      #v(5pt)
      #gantt((("swap out — 2,000 ms", 2, c-new), ("swap in — 2,000 ms", 2, c-proc)))
      #v(5pt)
      #block(width: 100%, fill: c-proc, stroke: 0.5pt + o-blue, radius: 2pt, inset: (x: 6pt, y: 4pt))[
        #align(center)[
          #text(size: 8pt)[100 MB ÷ 50 MB/s = 2 s = 2,000 ms one way] \
          #text(size: 8pt)[*swap out + swap in = 4,000 ms*]
        ]
      ]
      #v(4pt)
      #sm[axis in seconds (0, 2, 4). On a 4 GB machine with a 1 GB OS the largest possible process is 3 GB, which would take 60 s each way; a typical 100 MB process takes 2 s. Knowing how much memory is really used shortens the swap — `request_memory()` / `release_memory()` inform the OS of changing needs.]
    ]
  )
]

#example(title: "Swap-time arithmetic")[
  *One-way transfer time = process size ÷ transfer rate.* A 100 MB process on a 50 MB/s backing store takes $100 slash 50 = 2$ s = 2,000 ms to swap out; swapping it back in takes another 2,000 ms, so the swapping part of the context switch is 4,000 ms. A 3 GB process (the maximum on a 4 GB machine with a 1 GB resident OS) takes $3000 slash 50 = 60$ s each way. Our own check: a 200 MB process at 40 MB/s takes $200 slash 40 = 5$ s each way, 10 s round trip. The lesson is to swap only what is actually used, not the process's maximum possible size.
]

Swapping is constrained by other factors as well. A process to be swapped must be completely idle. In particular, *pending I/O* is a problem: a process may be waiting for an I/O operation whose buffer is in its user memory, and if that I/O is performed asynchronously it cannot survive the process being swapped out — the device could later write into memory now owned by another process. There are two main solutions: never swap a process with pending I/O, or execute I/O only into operating-system buffers, transferring the data to and from process memory only when the process is swapped in. This *double buffering* adds overhead because the data must be copied again between kernel memory and user memory.

Standard swapping is *not* used in modern operating systems: it requires too much swapping time and provides too little execution time to be a reasonable memory-management solution. Modified versions are found on many systems, including UNIX, Linux and Windows. In one common variation, swapping is normally disabled and starts only when the amount of free memory falls below a threshold; it halts when free memory increases again. Another variation swaps *portions* of processes rather than whole processes, reducing swap time. These modified forms typically work together with virtual memory (Chapter 9).

=== 8.2.2 Swapping on mobile systems

Mobile operating systems typically do *not* support swapping in any form. They generally use flash memory rather than more spacious hard disks, so the space constraint alone discourages swapping; flash memory also tolerates only a limited number of writes before becoming unreliable, and throughput between main memory and flash memory is poor. Instead:

- *Apple iOS.* When free memory falls below a threshold, iOS asks applications to *voluntarily relinquish* allocated memory. Read-only data such as code are removed from the system and later reloaded from flash if needed. Data that have been modified, such as the stack, are never removed. Any application that fails to free up sufficient memory may be *terminated* by the operating system.
- *Android.* Android does not support swapping either and adopts a similar strategy. It may terminate a process if insufficient free memory is available; before terminating a process, however, it writes the application state to flash memory so that it can be restarted quickly.

Because of these restrictions, developers for mobile systems must allocate and release memory carefully so that applications neither use too much memory nor suffer from memory leaks. Note that both iOS and Android *do* support paging, so they still have memory-management abilities (paging is covered in §8.5).

#pitfall[
  *Swapping facts that trip objective questions.* (1) 100 MB at 50 MB/s is *2 s = 2,000 ms* one way, 4,000 ms round trip — not 200 ms (the extracted 9e text's "200 milliseconds" is a typo; lecture slide 18 gives 2000 ms and 4000 ms). (2) Transfer time is proportional to the amount of memory swapped. (3) A process with pending asynchronous I/O must not be swapped unless I/O goes through OS buffers. (4) Standard swapping is not used in modern OSs, only modified versions; mobile systems do *not* swap. (5) Swapping moves whole processes between memory and a backing store; paging (Chapter 9) is a different, finer-grained mechanism.
]

#source-note[Sources: Silberschatz 9e §8.2 pp. 358–360 (Figure 8.5; §8.2.1 pp. 358–360, §8.2.2 p. 360) · Lecture 06 slides 15–19 (deck labels 8.15–8.19: swapping 8.15, schematic 8.16, transfer time 8.17, context-switch time 8.18, constraints and mobile 8.19) · Lab 5 — Memory Management p. 3 (swapping handout).]

// =============================================================================
== 8.3 Contiguous Memory Allocation

Main memory must hold both the resident operating system and the various user processes. *Contiguous memory allocation* is one early method: each process is contained in a single section of memory that is contiguous with the section holding the next process. Memory is usually divided into two partitions — one for the resident OS and one for user processes. The OS is usually placed in *low* memory (with the interrupt vector), and user processes in *high* memory; the other arrangement is similar.

=== 8.3.1 Memory protection

Protection combines the two ideas from §8.1: a relocation register together with a limit register (Figure 8.6 in the book). The *relocation register* contains the value of the smallest physical address; the *limit register* contains the range of logical addresses. For example, relocation = 100,040 and limit = 74,600. Every logical address must be less than the limit register; the MMU then maps the address dynamically by adding the relocation register, and sends the result to memory:

$ "logical address" < "limit register" quad ==> quad "physical address" = "logical address" + "relocation register" . $

When the CPU scheduler selects a process, the dispatcher loads the relocation and limit registers with that process's values as part of the context switch. Because every address generated by the CPU is checked against these registers, the OS and other users' programs and data are protected from modification by the running process. The relocation-register scheme also lets the operating-system size change dynamically: rarely used OS code and buffer space (for example, a device driver that is seldom used) can be transient, coming and going as needed.

=== 8.3.2 Memory allocation

The simplest allocation method divides memory into several *fixed-sized partitions*, each holding exactly one process (IBM OS/360's MFT); the degree of multiprogramming is limited by the number of partitions, and the method is no longer in use. The *variable-partition* scheme (MVT), a generalization of fixed partitions, is the one that leads to the allocation algorithms.

- The OS keeps a table indicating which parts of memory are available and which are occupied. Initially all memory is one large available block — a *hole*.
- As processes arrive from the input queue, each is allocated space from a hole large enough for it. If the hole is too large, it is split into two parts: one allocated to the process, the other returned to the set of holes.
- When a process terminates, it releases its block, which is returned to the set of holes. If the new hole is adjacent to other holes, they are *merged* into one larger hole; the OS then checks whether waiting processes can now be satisfied.
- If no hole is large enough for the next process, the OS can wait until a large enough block is available, or skip down the input queue to see whether a smaller process can be satisfied.

The *dynamic storage-allocation problem* is how to satisfy a request of size $n$ from a list of free holes. Three strategies are commonly used:

#dtable(
  caption: [Dynamic storage-allocation strategies (book §8.3.2). First-fit and best-fit are better than worst-fit in speed and storage utilization; first-fit is generally faster, and neither first-fit nor best-fit is clearly better than the other in storage utilization.],
  columns: (0.75fr, 1.55fr, 1.25fr),
  header: ("Strategy", "How it chooses a hole", "Consequence"),
  rows: (
    ([*First-fit*], [Allocate the *first* hole that is big enough. Search may start at the beginning of the hole list or where the previous first-fit search ended; stop as soon as a fitting hole is found.], [Fast; tends to use low-address holes first, leaving larger holes further up.]),
    ([*Best-fit*], [Allocate the *smallest* hole that is big enough. The entire list must be searched unless it is ordered by size.], [Produces the *smallest leftover* hole — often too small to be useful.]),
    ([*Worst-fit*], [Allocate the *largest* hole. The entire list must be searched unless it is sorted by size.], [Produces the *largest leftover* hole, which may be more useful than a tiny best-fit leftover.]),
  ),
)

#example(title: "First-fit, best-fit and worst-fit on the guide's own memory map")[
  A 200 KB memory holds, in address order, the OS (20 KB), then resident processes A (16 KB), B (14 KB), C (20 KB) and D (16 KB) interleaved with five free holes. Five new requests arrive in order: *R1 = 14 KB, R2 = 16 KB, R3 = 18 KB, R4 = 30 KB*. A request placed in a larger hole goes at the low-address end and leaves the remainder as a hole; worst-fit ties are broken in favour of the lower address.
  #v(2pt)
  #grid(
    columns: (1fr, 1fr),
    column-gutter: 10pt,
    [
      *Initial layout (KB):* OS 20 | *H0 24* | A 16 | *H1 40* | B 14 | *H2 14* | C 20 | *H3 26* | D 16 | *H4 10* \
      Free holes: 24 + 40 + 14 + 26 + 10 = *114 KB*; total memory 200 KB.
    ],
    [
      *Results:* first-fit places R1, R2, R3 and leaves R4 waiting (66 KB free but no hole ≥ 30 KB). Best-fit places all four (36 KB free). Worst-fit places R1, R2, R3 and leaves R4 waiting (66 KB free, largest hole 24 KB).
    ]
  )
]

#dtable(
  caption: [Step-by-step allocation for the guide's 200 KB example. Each cell shows the chosen hole (size), an arrow, and the leftover hole size. The bottom rows of Figure 5 show the resulting memory maps.],
  columns: (0.7fr, 1.1fr, 1.15fr, 1.1fr, 1.05fr, 1.15fr),
  header: ("Policy", "R1 (14 KB)", "R2 (16 KB)", "R3 (18 KB)", "R4 (30 KB)", "Free after"),
  rows: (
    ([*First-fit*], [H0 (24) \ → 10 left], [H1 (40) \ → 24 left], [H1 (24) \ → 6 left], [*waits* — \ largest hole 26], [66 KB \ holes 10, 6, \ 14, 26, 10]),
    ([*Best-fit*], [H2 (14) \ → 0 left (exact)], [H0 (24) \ → 8 left], [H3 (26) \ → 8 left], [H1 (40) \ → 10 left], [36 KB \ holes 8, 10, \ 8, 10]),
    ([*Worst-fit*], [H1 (40) \ → 26 left], [H1 (26) \ → 10 left \ (ties H3 26; \ lower address)], [H3 (26) \ → 8 left], [*waits* — \ largest hole 24], [66 KB \ holes 24, 10, \ 14, 8, 10]),
  ),
)

#diagram(caption: [Contiguous allocation on the guide's own 200 KB example. Top: initial memory with OS (grey), resident processes A–D (blue) and free holes (white, size in KB). Below: memory after serving R1 = 14, R2 = 16, R3 = 18, R4 = 30 KB under first-fit, best-fit and worst-fit. New requests are orange. First-fit and worst-fit cannot place R4 even though 66 KB is free; best-fit places all four requests.])[
  #membar((("OS 20", 20, c-os), ("24", 24, c-hole), ("A 16", 16, c-proc), ("40", 40, c-hole), ("B 14", 14, c-proc), ("14", 14, c-hole), ("C 20", 20, c-proc), ("26", 26, c-hole), ("D 16", 16, c-proc), ("10", 10, c-hole)))
  #v(4pt)
  #text(font: "DejaVu Sans", size: 7pt, fill: o-blue)[*FIRST-FIT* #h(4pt) #text(fill: o-rust)[R4 (30 KB) WAITS — largest hole 26 KB; free 66 KB]] \
  #membar((("OS 20", 20, c-os), ("R1 14", 14, c-new), ("10", 10, c-hole), ("A 16", 16, c-proc), ("R2 16", 16, c-new), ("R3 18", 18, c-new), ("6", 6, c-hole), ("B 14", 14, c-proc), ("14", 14, c-hole), ("C 20", 20, c-proc), ("26", 26, c-hole), ("D 16", 16, c-proc), ("10", 10, c-hole)))
  #v(4pt)
  #text(font: "DejaVu Sans", size: 7pt, fill: o-blue)[*BEST-FIT* #h(4pt) #text(fill: o-green)[ALL FOUR PLACED — free 36 KB in small holes]] \
  #membar((("OS 20", 20, c-os), ("R2 16", 16, c-new), ("8", 8, c-hole), ("A 16", 16, c-proc), ("R4 30", 30, c-new), ("10", 10, c-hole), ("B 14", 14, c-proc), ("R1 14", 14, c-new), ("C 20", 20, c-proc), ("R3 18", 18, c-new), ("8", 8, c-hole), ("D 16", 16, c-proc), ("10", 10, c-hole)))
  #v(4pt)
  #text(font: "DejaVu Sans", size: 7pt, fill: o-blue)[*WORST-FIT* #h(4pt) #text(fill: o-rust)[R4 (30 KB) WAITS — largest hole 24 KB; free 66 KB]] \
  #membar((("OS 20", 20, c-os), ("24", 24, c-hole), ("A 16", 16, c-proc), ("R1 14", 14, c-new), ("R2 16", 16, c-new), ("10", 10, c-hole), ("B 14", 14, c-proc), ("14", 14, c-hole), ("C 20", 20, c-proc), ("R3 18", 18, c-new), ("8", 8, c-hole), ("D 16", 16, c-proc), ("10", 10, c-hole)))
  #v(3pt)
  #grid(
    columns: (auto, auto, auto, auto, 1fr),
    column-gutter: 5pt,
    align: horizon,
    opill("OS", fill: c-os, sc: o-muted),
    opill("resident A–D", fill: c-proc, sc: o-blue),
    opill("new requests R1–R4", fill: c-new, sc: o-rust),
    opill("free hole — number = KB", fill: white, sc: o-muted),
    [#align(right)[#sm[All bars to the same scale: 200 KB.]]]
  )
]

=== 8.3.3 Fragmentation

Both first-fit and best-fit suffer from *external fragmentation*: as processes are loaded and removed, free memory is broken into many small pieces. External fragmentation exists when there is *enough total* memory to satisfy a request but the available space is *not contiguous*. In the worst case there is a free (wasted) block between every two processes; if all those pieces were one large block, several more processes could run. Whether first-fit or best-fit is used, and which end of a free block is allocated, can affect how much fragmentation occurs — but no algorithm removes it. Statistical analysis of first fit gives the *50-percent rule*: given $N$ allocated blocks, another $0.5 N$ blocks are lost to fragmentation — that is, *one-third of memory may be unusable*.

*Internal fragmentation* is different: a fixed-size block is allocated, and the memory given to a process may be slightly larger than the memory requested. The difference is unused memory *internal* to the partition. For example, with a hole of 18,464 bytes and a request of 18,462 bytes, allocating exactly the request leaves a 2-byte hole whose bookkeeping overhead would exceed its size. The general fix is to break physical memory into fixed-sized blocks and allocate in units of that block size. Paging (later in this chapter) allocates whole frames and therefore has internal fragmentation in the last frame only.

#diagram(caption: [External vs internal fragmentation. Left: after the first-fit run of the worked example, 66 KB is free but split into holes of 10, 6, 14, 26 and 10 KB, so a 30 KB request cannot fit — external fragmentation. Right: internal fragmentation is waste inside an allocated block — a 26 KB process in a fixed 30 KB partition wastes 4 KB, and the last frame of a 12,800 B process in 1 KB pages wastes 512 B.])[
  #grid(
    columns: (1.12fr, 1fr),
    column-gutter: 12pt,
    [
      #dh[EXTERNAL — between allocations] \
      #v(4pt)
      #membar((("OS", 20, c-os), ("R1", 14, c-new), ("10", 10, c-hole), ("A", 16, c-proc), ("R2", 16, c-new), ("R3", 18, c-new), ("6", 6, c-hole), ("B", 14, c-proc), ("14", 14, c-hole), ("C", 20, c-proc), ("26", 26, c-hole), ("D", 16, c-proc), ("10", 10, c-hole)), h: 20pt)
      #v(4pt)
      #block(width: 100%, fill: c-new, stroke: 0.5pt + o-rust, radius: 2pt, inset: (x: 6pt, y: 4pt))[
        #text(size: 7.8pt)[Holes = 10 + 6 + 14 + 26 + 10 = *66 KB* free, but no hole is ≥ 30 KB, so R4 (30 KB) waits. If the holes could be placed together, R4 would fit twice.]
      ]
      #v(3pt)
      #sm[Variable partitions and segmentation can have external fragmentation. *Compaction* shuffles memory into one large free block, but is possible only when relocation is dynamic and done at execution time (the base register is updated after moving the program); it is expensive and cannot help code bound at compile or load time.]
    ],
    [
      #dh[INTERNAL — inside an allocation] \
      #v(4pt)
      #sm[Fixed 30 KB partition, 26 KB process] \
      #membar((("used 26 KB", 26, c-proc), ("waste 4 KB", 4, c-new)), h: 20pt)
      #v(4pt)
      #sm[Paging: 12,800 B process, 1 KB frames → 13 frames] \
      #membar((("last frame used 512 B", 1, c-proc), ("waste 512 B", 1, c-new)), h: 20pt)
      #v(4pt)
      #block(width: 100%, fill: c-proc, stroke: 0.5pt + o-blue, radius: 2pt, inset: (x: 6pt, y: 4pt))[
        #text(size: 7.8pt)[The process is given 30 KB (or 13 × 1 KB) but uses only 26 KB (or 12,800 B). Waste is *inside* the allocated blocks and cannot be given to another process.]
      ]
      #v(3pt)
      #sm[Worst case (paging): $n$ pages + 1 byte needs $n + 1$ frames, wasting almost a whole frame; average waste is about half a frame. *Paging has internal fragmentation but no external fragmentation.*]
    ]
  )
]

#exam-note[
  *Drawing contiguous allocation (Final 2023 Q5a · Final 2024 Q2.2a).* Draw a CPU box emitting a *logical address*, a comparator box against the *limit register* (`logical < limit ?`), a `no → trap to OS` branch, and a `yes → add relocation/base register` box leading to the *physical address* and a memory rectangle. Label both registers and show the two address spaces: logical 0 … max, physical base … base + max. Do not draw any page or segment table here.
]

#pitfall[
  *Contiguous allocation traps.* (1) First-fit = first hole big enough (fast, low addresses); best-fit = smallest fitting hole (smallest leftover); worst-fit = largest hole (largest leftover). First-fit and best-fit beat worst-fit overall, and first-fit is generally faster. (2) External fragmentation is about *non-contiguous* free space despite enough total free memory; internal fragmentation is waste *inside* an allocation. (3) The 50-percent rule: with $N$ allocated blocks, about $0.5N$ blocks are lost → roughly one-third of memory may be unusable. (4) Compaction needs *dynamic* relocation at execution time; it cannot fix statically bound code. (5) A waiting request is not a failure of total memory — in the worked example 66 KB is free and a 30 KB request still waits.
]

#source-note[Sources: Silberschatz 9e §8.3 pp. 360–364 (Figure 8.6; 50-percent rule and compaction pp. 363–364) · Lecture 06 slides 20–27 (deck labels 8.20–8.27: contiguous allocation 8.20–8.24, dynamic storage allocation 8.25, fragmentation 8.26–8.27) · Lab 5 — Memory Management pp. 4–6 (first/best/worst-fit handout) · Lab 6 — Memory Management slides 10–19 (allocation policies and fragmentation; the guide uses its own 200 KB example, not the lab's holes).]

// =============================================================================
== 8.4 Segmentation

The programmer's view of memory is not a linear array of bytes. Programmers think of a program as a main program with a set of methods, procedures or functions, plus data structures — objects, arrays, stacks, variables, symbol tables — each referred to by name. A programmer talks about "the stack", "the math library" and "the main program" without caring where in memory they live or whether the stack is stored before or after `Sqrt()`. *Segmentation* is a memory-management scheme that supports this programmer view: a logical address space is a collection of *variable-sized segments*, with no necessary ordering among them. Each segment has a name and a length defined by its purpose (main program, procedure, function, method, object, local/global variables, common block, stack, symbol table, arrays). Elements within a segment are identified by their *offset* from the segment's beginning. For implementation, segments are numbered instead of named, so a logical address is the two-tuple

$ <"segment-number", "offset"> . $

=== 8.4.1 Basic method

When a program is compiled, the compiler automatically constructs segments reflecting the input program. A C compiler might create separate segments for: (1) the code, (2) global variables, (3) the heap from which memory is allocated, (4) the stacks used by each thread, and (5) the standard C library. Libraries linked in at compile time might be assigned separate segments; the loader takes all these segments and assigns them segment numbers. Because segments vary in length, allocating them in memory is a dynamic storage-allocation problem (first-fit, best-fit, worst-fit and compaction from §8.3 apply), and *external* fragmentation can occur. Pure segmentation has no internal fragmentation because a segment's size matches its contents.

=== 8.4.2 Segmentation hardware

Actual physical memory is still a one-dimensional sequence of bytes, so a *segment table* maps the two-dimensional user addresses into one-dimensional physical addresses. Each entry in the segment table has two fields:

- a *segment base* — the starting physical address where the segment resides in memory;
- a *segment limit* — the length of the segment.

Two registers support the table: the *segment-table base register (STBR)* points to the segment table's location in memory, and the *segment-table length register (STLR)* indicates the number of segments used by a process. Segment number $s$ is legal only if $s < "STLR"$.

Translation works as follows (Figure 7). The segment number $s$ is used as an index into the segment table; the offset $d$ must be between 0 and the segment limit — that is, $d < "limit"$. If it is not, the hardware traps to the OS (logical addressing attempt beyond the end of a segment). If it is legal, the offset is added to the segment base to produce the physical address of the desired byte. The segment table is essentially an array of base–limit register pairs. Notice that the *offset is never translated*: only the base changes.

#diagram(caption: [Segmentation translation with a segment table (after Figures 8.8–8.9). The logical address is split into segment number `s` and offset `d`. `s` must be below STLR and selects the entry at STBR + s; the entry supplies a limit and a base. The offset is valid only if `d < limit`; then physical address = base + d. Any failure traps. The example is segment 2, offset 53 in the book's five-segment table: 4,300 + 53 = 4,353.])[
  #grid(
    columns: (0.95fr, 1.1fr),
    column-gutter: 12pt,
    [
      #dh[Logical address] \
      #v(3pt)
      #field-row((("segment number", "s", 1), ("offset", "d", 1)))
      #v(2pt)
      #grid(
        columns: (1fr, 1fr),
        [#align(center)[#text(font: "DejaVu Sans", size: 7.4pt)[`s` = 2]]],
        [#align(center)[#text(font: "DejaVu Sans", size: 7.4pt)[`d` = 53]]],
      )
      #v(5pt)
      #block(width: 100%, fill: o-blue-soft, stroke: 0.6pt + o-blue, radius: 2pt, inset: (x: 6pt, y: 4pt))[
        #align(center)[#text(size: 7.8pt)[Check `s` < STLR: 2 < 5 → yes] \ #text(size: 7.8pt)[validation bit = 1 → legal segment]]
      ]
      #v(3pt)
      #align(center)[#varr(label: none, h: 2pt)]
      #block(width: 100%, fill: white, stroke: 0.6pt + o-muted, radius: 2pt, inset: (x: 6pt, y: 4pt))[
        #align(center)[#text(size: 7.8pt)[Index the table: entry `STBR + s` = entry 2]]
      ]
    ],
    [
      #dh[Segment table (STBR points here; STLR = 5)] \
      #v(3pt)
      #grid(
        columns: (48pt,) + (1fr,) * 5,
        gutter: 2.5pt,
        cellblk([*Segment*], fill: o-blue-soft, sc: o-blue, tc: o-blue, size: 6.6pt),
        cellblk([*0*], fill: o-blue-soft, sc: o-blue, tc: o-blue),
        cellblk([*1*], fill: o-blue-soft, sc: o-blue, tc: o-blue),
        cellblk([*2*], fill: c-new, sc: o-rust, tc: o-rust),
        cellblk([*3*], fill: o-blue-soft, sc: o-blue, tc: o-blue),
        cellblk([*4*], fill: o-blue-soft, sc: o-blue, tc: o-blue),
        cellblk([limit], fill: white, sc: o-muted, size: 6.4pt, tc: o-muted),
        cellblk([1000]), cellblk([400]),
        cellblk([400], fill: c-new, sc: o-rust, tc: o-rust),
        cellblk([1100]), cellblk([1000]),
        cellblk([base], fill: white, sc: o-muted, size: 6.4pt, tc: o-muted),
        cellblk([1400]), cellblk([6300]),
        cellblk([4300], fill: c-new, sc: o-rust, tc: o-rust),
        cellblk([3200]), cellblk([4700]),
      )
      #v(4pt)
      #block(width: 100%, fill: c-new, stroke: 0.6pt + o-rust, radius: 2pt, inset: (x: 6pt, y: 4pt))[
        #align(center)[#text(size: 7.8pt)[Selected entry 2: *limit = 400*, *base = 4300*]]
      ]
    ]
  )
  #v(5pt)
  #grid(
    columns: (1.25fr, auto, 1.25fr, auto, 0.95fr),
    column-gutter: 5pt,
    align: horizon,
    block(width: 100%, fill: o-green-soft, stroke: 0.7pt + o-green, radius: 2pt, inset: (x: 5pt, y: 5pt))[
      #align(center)[#text(font: "DejaVu Sans", size: 7pt, weight: "bold", fill: o-green)[CHECK OFFSET] \ #text(size: 7.8pt)[`d` = 53 < limit = 400 → yes]]
    ],
    harr(),
    block(width: 100%, fill: o-green-soft, stroke: 0.7pt + o-green, radius: 2pt, inset: (x: 5pt, y: 5pt))[
      #align(center)[#text(font: "DejaVu Sans", size: 7pt, weight: "bold", fill: o-green)[ADD BASE] \ #text(size: 7.8pt)[base + `d` = 4300 + 53 = *4353*]]
    ],
    harr(),
    obox("Physical address", [*4353*], fill: o-green-soft, sc: o-green),
  )
  #v(4pt)
  #block(width: 100%, fill: white, stroke: 0.6pt + o-rust, radius: 2pt, inset: (x: 6pt, y: 4pt))[
    #align(center)[#text(size: 7.8pt)[*Trap* if `s` ≥ STLR (here 5), the entry's validation bit is 0, or `d` ≥ limit (here 400) → addressing error.]]
  ]
]

#diagram(caption: [The five segments of the textbook example placed in 6,800 bytes of physical memory (after Figure 8.9). Segments are scattered and four free gaps total 2,900 bytes; each segment itself is contiguous. Segment 2 (orange) is the one translated in Figure 7.])[
  #membar((
    ("free 1400", 1400, c-hole),
    ("seg 0 · 1000", 1000, c-proc),
    ("free 800", 800, c-hole),
    ("seg 3 · 1100", 1100, c-share),
    ("seg 2", 400, c-new),
    ("seg 4 · 1000", 1000, c-proc),
    ("free 600", 600, c-hole),
    ("seg 1", 400, c-share),
    ("", 100, none),
  ), h: 22pt)
  #v(3pt)
  #grid(
    columns: (auto, 1fr),
    column-gutter: 8pt,
    align: horizon,
    [#sm[0–1399 free · 1400–2399 seg 0 · 2400–3199 free · 3200–4299 seg 3 · 4300–4699 seg 2 · 4700–5699 seg 4]],
    [#align(right)[#sm[5700–6299 free · 6300–6699 seg 1 · 6700–6799 free (dashed)]]]
  )
]

#example(title: "Segmentation translation on the textbook's five segments")[
  Using the segment table in Figure 7 (STLR = 5): segment 2, byte 53 → $4300 + 53 = 4353$; segment 3, byte 852 → $3200 + 852 = 4052$; segment 0, byte 1222 → trap because segment 0 is only 1,000 bytes long; segment 5, byte 0 → trap because $5 >= 5$ (invalid segment number). Table 3 adds boundary checks for every segment, including offset 400 in segment 2 (traps: offsets run 0 … limit − 1) and offset 999 in segment 4 (valid: $4700 + 999 = 5699$).
]

#dtable(
  caption: [Segmentation translation checks for the textbook's segment table (Figure 7). The offset must be strictly less than the limit; a segment number equal to STLR is already invalid.],
  columns: (1.05fr, 1fr, 1fr, 1.55fr),
  header: ("Reference (s, d)", "s < STLR (5)?", "d < limit?", "Physical address / result"),
  rows: (
    ([(2, 53)], [yes], [53 < 400: yes], [4300 + 53 = *4353*]),
    ([(3, 852)], [yes], [852 < 1100: yes], [3200 + 852 = *4052*]),
    ([(4, 999)], [yes], [999 < 1000: yes], [4700 + 999 = *5699*]),
    ([(1, 399)], [yes], [399 < 400: yes], [6300 + 399 = *6699*]),
    ([(0, 0)], [yes], [0 < 1000: yes], [1400 + 0 = *1400*]),
    ([(2, 400)], [yes], [400 < 400: *no*], [trap — offset beyond end of segment 2]),
    ([(0, 1222)], [yes], [1222 < 1000: *no*], [trap — offset beyond end of segment 0]),
    ([(5, 0)], [*no* (5 ≥ 5)], [—], [trap — invalid segment number]),
  ),
)

=== 8.4.3 Protection, sharing and the segmentation view

With each entry in the segment table, hardware can associate a *validation bit* (0 = illegal segment) and *read / write / execute privileges*. Illegal attempts trap to the OS. Protection bits belong to the segment as a whole, and code sharing occurs at the *segment* level: a reentrant or read-only segment can be mapped into several processes' segment tables, while writable data segments remain private. Since segments vary in length, the OS still faces the dynamic storage-allocation problem when placing them, so external fragmentation and compaction are relevant.

#exam-note[
  *Drawing segmentation translation (Final 2023 Q5c · Final 2024 Q2.2c).* Draw the logical address split `s | d`; show `STLR` guarding the segment number (`s < STLR ?` and validation bit); show `STBR + s` pointing into the *segment table*; draw an entry with *limit* and *base*; compare `d < limit ?` with a `no → trap` branch; then an adder `base + d` and the *physical address*. Label the segment table, STBR, STLR, limit and base. The offset is copied into the addition, not translated.
]

#pitfall[
  *Segmentation traps.* (1) STBR *points to* the segment table; STLR holds *the number of segments* (so a logical address maps through the *segment* table, not the page table). (2) The offset check is strict: $d < "limit"$; offset 400 in a 400-byte segment traps. (3) The segment table entry needs *both* a base and a limit; a page-table entry holds a frame number plus protection bits. (4) Segmentation has external fragmentation (variable-sized pieces) and no internal fragmentation; paging is the reverse. (5) Offset 1222 in segment 0 traps, while the same offset in segment 3 (limit 1100) would also trap — always check the entry's own limit, not a global value.
]

#source-note[Sources: Silberschatz 9e §8.4 pp. 364–366 (Figures 8.7–8.9; C-compiler segments and worked segment table p. 366) · Lecture 06 slides 28–34 (deck labels 8.28–8.34: segmentation 8.28, programmer's view 8.29–8.30, architecture and STBR/STLR 8.31, hardware 8.32, protection 8.33, example 8.34) · Lab 5 — Memory Management p. 7 · Lab 6 — Memory Management slides 25, 31.]

// =============================================================================
== 8.5 Paging

*Paging* lets the physical address space of a process be noncontiguous. Main memory is divided into fixed-size blocks called *frames*; the logical address space is divided into blocks of the same size called *pages*. To run a program of $N$ pages the OS finds $N$ free frames, loads the pages into them and builds a *page table* that translates logical to physical addresses. Any free frame will do, so paging has *no external fragmentation* and needs no compaction; the price is *internal fragmentation* in the last frame and the cost of translation.

Page size is defined by the hardware and is a power of 2 — the book gives 512 bytes to 1 GB, with 4 KB and 8 KB typical (the lecture deck quotes 512 B–16 MB and the lab uses 512 B–8 KB). A power of 2 makes the split trivial: if the logical address space is $2^m$ bytes and a page is $2^n$ bytes, the high-order $m - n$ bits are the *page number* $p$ (an index into the page table) and the low $n$ bits are the *page offset* $d$ (the same value in the logical and physical addresses).

#diagram(caption: [Paging address translation — the centrepiece (after Figures 8.10–8.11). A 16-bit logical address is split into a 6-bit page number `p` and a 10-bit offset `d` because the page size is 1 KB. `p` indexes the page table (base in PTBR, length PTLR = 12) and returns the 6-bit frame number `f`; the offset is copied unchanged. The example translates logical address 11,000 (`p` = 10, `d` = 760) through frame 41 to physical address 41 × 1024 + 760 = 42,744.])[
  #align(center)[#dh[Logical address — 16 bits (example: 11,000)]]
  #v(2pt)
  #field-row((("15–10 · 6 bits", "page number p", 6), ("9–0 · 10 bits", "offset d", 10)))
  #v(1pt)
  #grid(columns: (6fr, 10fr), gutter: 2.5pt,
    [#align(center)[#text(font: "DejaVu Sans Mono", size: 7.6pt, weight: "bold", fill: o-rust)[p = 10]]],
    [#align(center)[#text(font: "DejaVu Sans Mono", size: 7.6pt, weight: "bold")[d = 760]]],
  )
  #v(3pt)
  #align(center)[#varr(label: [index the page table with `p` — PTBR holds the table's base address, PTLR = 12], h: 2pt)]
  #v(2pt)
  #{
    let frames = (5, 9, 2, 14, 7, 19, 26, 3, 33, 12, 41, 8)
    let cells = (cellblk([page `p` →], fill: o-blue-soft, sc: o-blue, tc: o-blue, size: 6.0pt),)
    for i in range(12) {
      cells.push(cellblk([#i], fill: if i == 10 { c-new } else { white }, sc: if i == 10 { o-rust } else { o-blue }, tc: if i == 10 { o-rust } else { o-ink }, size: 6.4pt))
    }
    cells.push(cellblk([frame `f`], fill: o-green-soft, sc: o-green, tc: o-green, size: 6.0pt))
    for (idx, v) in frames.enumerate() {
      cells.push(cellblk([#v], fill: if idx == 10 { c-new } else { o-green-soft }, sc: if idx == 10 { o-rust } else { o-green }, tc: if idx == 10 { o-rust } else { o-ink }, size: 6.6pt))
    }
    grid(columns: (44pt,) + (1fr,) * 12, gutter: 2pt, ..cells)
  }
  #v(1pt)
  #align(center)[#sm[page table of the 12 KB process — 12 entries, `p` = 0 … 11; the orange entry `p` = 10 gives frame 41]]
  #v(4pt)
  #align(center)[#varr(label: [take frame `f` = 41 from entry `p` = 10; copy offset `d` = 760 unchanged], h: 2pt)]
  #v(2pt)
  #align(center)[#dh[Physical address — 16 bits]]
  #v(2pt)
  #field-row((("15–10 · 6 bits", "frame number f = 41", 6), ("9–0 · 10 bits", "offset d = 760", 10)))
  #v(3pt)
  #block(width: 100%, fill: o-green-soft, stroke: 0.6pt + o-green, radius: 2pt, inset: (x: 6pt, y: 4pt))[
    #align(center)[#text(size: 8.2pt)[physical address = `f` × page size + `d` = 41 × 1024 + 760 = *42,744*]]
  ]
  #v(3pt)
  #block(width: 100%, fill: white, stroke: (paint: o-muted, thickness: 0.6pt, dash: "dashed"), radius: 2pt, inset: (x: 6pt, y: 4pt))[
    #align(center)[#text(size: 7.8pt)[*Bounds check:* `p` < PTLR = 12 — logical 12,288 (`p` = 12), 40,000 (`p` = 39), 65,535 (`p` = 63) trap; `d` = 760 < 1024 fits the page.]]
  ]
]

#example(title: "Paging arithmetic on a 64 KB memory")[
  A system has 64 KB of physical memory (65,536 bytes) and a 1 KB page/frame size (1,024 bytes); a process of 12 KB (12,288 bytes) is to be loaded.
  - *Frames:* 65,536 ÷ 1,024 = 64 frames, numbered 0 … 63 → 6 bits.
  - *Pages:* 12,288 ÷ 1,024 = 12 pages, numbered 0 … 11; the last page is exactly full, so this process happens to waste no space.
  - *Logical address split:* a 16-bit logical address (64 KB logical space) = 6-bit page number + 10-bit offset, because $2^10 = 1024$ and $2^6 = 64$. The 6-bit page field could name 64 pages, but PTLR = 12 makes only pages 0–11 legal.
  - *Page table:* entries 0 → 5, 1 → 9, 2 → 2, 3 → 14, 4 → 7, 5 → 19, 6 → 26, 7 → 3, 8 → 33, 9 → 12, 10 → 41, 11 → 8. A frame number is also 6 bits; combining frame 41 with offset 760 gives 41 × 1024 + 760 = 42,744.
]

#dtable(
  caption: [Sample translations for the 64 KB example. `p` = logical ÷ 1,024 (integer part), `d` = logical mod 1,024, physical address = frame × 1,024 + `d`. Any logical address whose `p` reaches 12 (PTLR) traps.],
  columns: (1fr, 0.5fr, 0.55fr, 0.65fr, 0.7fr, 1.5fr),
  header: ("Logical address", "p", "d", "frame f", "f × 1024", "Physical address"),
  rows: (
    ([0], [0], [0], [5], [5120], [*5,120* = 5 × 1024 + 0]),
    ([1,030], [1], [6], [9], [9216], [*9,222*]),
    ([4,100], [4], [4], [7], [7168], [*7,172*]),
    ([11,000], [10], [760], [41], [41984], [*42,744*]),
    ([12,287], [11], [1023], [8], [8192], [*9,215*]),
    ([12,288], [12], [0], [—], [—], [*trap*: `p` = PTLR = 12]),
    ([40,000], [39], [64], [—], [—], [*trap*: `p` = 39 ≥ 12]),
    ([65,535], [63], [1023], [—], [—], [*trap*: `p` = 63 ≥ 12]),
  ),
)

#example(title: "The book's 32-byte paging example (Figure 8.12)")[
  Physical memory is 32 bytes with 4-byte frames (8 frames); the logical memory is 16 bytes with 4-byte pages (4 pages), so $m = 4$, $n = 2$ offset bits and $m - n = 4 - 2 = 2$ page-number bits. A process has page table 0 → 5, 1 → 6, 2 → 1, 3 → 2. Then logical 0 = (0, 0) → 5 × 4 + 0 = 20; logical 3 = (0, 3) → 20 + 3 = 23; logical 4 = (1, 0) → 6 × 4 = 24; logical 13 = (3, 1) → 2 × 4 + 1 = 9; logical 9 = (2, 1) → 1 × 4 + 1 = 5. The offset never changes; only the page → frame part does.
]

=== 8.5.1 Hardware support: page-table registers and the TLB

The page table lives in main memory. The *page-table base register (PTBR)* points to it and the *page-table length register (PTLR)* gives its size; both are reloaded on every context switch (a privileged operation). Keeping the table in registers only works when it is small: the DEC PDP-11 has 16-bit addresses, 8 KB pages and a page table of just 8 entries held in fast registers. With the table in memory, every instruction or data access needs *two* memory accesses — one for the page-table entry, one for the data — so the translation is cached in a small hardware *translation lookaside buffer (TLB)*.

#diagram(caption: [TLB hit and miss paths (after Figures 8.13–8.14). The CPU still emits a logical address `p` | `d`; the TLB is a small associative memory that compares `p` with every stored page number at once. A hit returns frame `f` without touching the page table (one memory access for the data); a miss reads the page table in memory, loads the translation into the TLB and then reads the data (two memory accesses). The box at the bottom is the effective-access-time formula that weights the two paths by the hit ratio α.])[
  #grid(
    columns: (0.85fr, auto, 1.75fr, auto, 1fr),
    column-gutter: 4pt,
    align: horizon,
    obox("CPU", [logical `p` | `d`], fill: c-proc, sc: o-blue),
    harr(),
    block(width: 100%, fill: c-new, stroke: 0.8pt + o-rust, radius: 2pt, inset: (x: 5pt, y: 4pt))[
      #align(center)[
        #text(font: "DejaVu Sans", size: 6.9pt, weight: "bold", fill: o-rust)[TLB — ASSOCIATIVE LOOKUP] \
        #text(size: 7.2pt)[compare `p` with every tag in parallel]
      ]
      #v(2pt)
      #align(center)[
        #grid(columns: (42pt, 28pt, 28pt, 28pt), gutter: 2pt,
          cellblk([*tag `p`*], fill: white, sc: o-rust, tc: o-rust, size: 6.1pt),
          cellblk([10], size: 6.4pt), cellblk([1], size: 6.4pt), cellblk([4], size: 6.4pt),
          cellblk([*frame `f`*], fill: white, sc: o-rust, tc: o-rust, size: 6.1pt),
          cellblk([41], fill: c-new, sc: o-rust, tc: o-rust, size: 6.5pt), cellblk([9], size: 6.4pt), cellblk([7], size: 6.4pt),
        )
      ]
    ],
    harr(label: [hit], w: 32pt),
    obox("Physical address", [`f` | `d` \\ *1 memory access*], fill: o-green-soft, sc: o-green),
  )
  #v(3pt)
  #grid(
    columns: (1fr, 1.75fr),
    column-gutter: 8pt,
    block(width: 100%, fill: o-green-soft, stroke: 0.6pt + o-green, radius: 2pt, inset: (x: 6pt, y: 4pt))[
      *HIT* (probability $alpha$): tag `p` matches, so frame `f` comes straight from the TLB and is joined to offset `d`. Cost: $t_"TLB" + t_"mem"$.
    ],
    block(width: 100%, fill: c-new, stroke: 0.6pt + o-rust, radius: 2pt, inset: (x: 6pt, y: 4pt))[
      *MISS* (probability $1 - alpha$): read the page table at PTBR to get frame `f`, load `(p → f)` into the TLB (evicting a victim by LRU, round-robin or random), then read the data. Cost: $t_"TLB" + 2 t_"mem"$. An invalid `p` traps (page fault, Chapter 9).
    ],
  )
  #v(3pt)
  #block(width: 100%, fill: o-blue-soft, stroke: 0.7pt + o-blue, radius: 2pt, inset: (x: 6pt, y: 5pt))[
    #align(center)[
      #text(size: 8.8pt)[$ "EAT" = alpha (t_"TLB" + t_"mem") + (1 - alpha)(t_"TLB" + 2 t_"mem") = 2 t_"mem" + t_"TLB" - alpha t_"mem" $]
    ]
    #align(center)[#sm[$alpha$ = TLB hit ratio · $t_"TLB"$ = TLB lookup time · $t_"mem"$ = main-memory access time · EAT = effective access time per reference]]
  ]
]

#example(title: "Effective access time with a TLB")[
  Take main-memory access time $t_"mem" = 100$ ns and TLB lookup time $t_"TLB" = 20$ ns. With hit ratio $alpha = 0.80$:
  $ "EAT" = 0.80 (20 + 100) + 0.20 (20 + 200) = 96 + 44 = 140 "ns" $ — a *40% slowdown* over the 100 ns ideal. With $alpha = 0.99$: $0.99(120) + 0.01(220) = 118.8 + 2.2 = 121$ ns, only a 21% slowdown. If the TLB lookup is effectively free ($t_"TLB" = 0$), the same formula gives $0.8(100) + 0.2(200) = 120$ ns and $0.99(100) + 0.01(200) = 101$ ns — the book's 9e figures (20% and 1% slowdown). With *no TLB* every reference reads the page table and then the data: $2 times 100 = 200$ ns, 100% slower. Solving for a target: $130 >= 20 + 200 - 100 alpha$ needs $alpha >= 0.90$; a 150 ns budget needs $alpha >= 0.70$.
]

#dtable(
  caption: [Effective access time at different hit ratios for $t_"TLB" = 20$ ns and $t_"mem" = 100$ ns (slowdown measured against the 100 ns one-access ideal). The last row is the no-TLB case; the formula is $2t_"mem" + t_"TLB" - alpha t_"mem"$.],
  columns: (0.8fr, 0.8fr, 1.05fr, 2.1fr),
  header: ("Hit ratio α", "EAT", "Slowdown", "Comment"),
  rows: (
    ([0.50], [170 ns], [70%], [half the references miss]),
    ([0.80], [140 ns], [40%], [the standard textbook example]),
    ([0.90], [130 ns], [30%], [minimum hit ratio for a 130 ns budget]),
    ([0.99], [121 ns], [21%], [realistic hit rate]),
    ([1.00], [120 ns], [20%], [best possible with $t_"TLB" = 20$ ns]),
    ([*no TLB*], [*200 ns*], [*100%*], [page-table read + data read on every reference]),
  ),
)

#exam-note[
  *Final 2025 Q3 (PDF p. 4; Silberschatz 9e §8.5.1; Lecture 06 slides 44–47).* With hit ratio $H = 0.90$, TLB lookup 20 ns and memory access 100 ns: hit = 120 ns, miss = 220 ns, so EAT = $0.90(120) + 0.10(220) = 130$ ns. Count the TLB lookup on *both* paths.
]

*TLB facts worth remembering.* The TLB is a small associative memory, typically *32 to 1,024 entries*, searched in parallel as part of the instruction pipeline; some CPUs have separate instruction and data TLBs. Each entry holds a page number (tag) and its frame number, plus housekeeping bits. A miss either loads the entry (if the TLB is full, a victim is chosen by LRU, round-robin or random policy) — some entries can be *wired down* so they are never evicted, typically for kernel code. The TLB also stores *address-space identifiers (ASIDs)* so that entries from several processes can coexist; without ASIDs the TLB must be *flushed on every context switch* or it would translate with stale entries from the old process. Modern example: the Intel Core i7 has a 128-entry L1 instruction TLB, a 64-entry L1 data TLB and a 512-entry L2 TLB; an L2 miss means a hardware page-table walk or an interrupt to the OS.

=== 8.5.2 Memory protection and shared pages

Protection under paging has two parts. Each page-table entry carries a *valid–invalid bit* (valid = the page belongs to the process's logical address space and is legal; invalid = any reference traps) and often protection bits for *read-only*, *read-write* or *execute-only* access. Protection is per page and lives in every process's own page table; the hardware checks it on every reference, where the PTLR can also reject out-of-range page numbers for a sparse address space. (In a virtual-memory system an invalid entry may also mean "valid but not in memory"; that is a page fault, Chapter 9.)

#diagram(caption: [Protection with the valid–invalid bit (after Figure 8.15). A 14-bit logical address space (0 … 16,383), 2 KB pages and a process occupying 0 … 10,468. Pages 0–5 are valid; the last valid page has 1,819 bytes that are legal but unused. Pages 6–7 are invalid, so any reference from 12,288 to 16,383 traps.])[
  #grid(columns: (1fr, 1.15fr), column-gutter: 12pt,
    [
      #dh[Page table — valid bit] \
      #v(3pt)
      #grid(columns: (1fr, 1fr, 1fr), gutter: 2pt,
        cellblk([*page*], fill: o-blue-soft, sc: o-blue, tc: o-blue, size: 6.4pt),
        cellblk([*frame*], fill: o-blue-soft, sc: o-blue, tc: o-blue, size: 6.4pt),
        cellblk([*valid*], fill: o-blue-soft, sc: o-blue, tc: o-blue, size: 6.4pt),
        cellblk([0]), cellblk([2]), cellblk([v], fill: o-green-soft, sc: o-green, tc: o-green),
        cellblk([1]), cellblk([5]), cellblk([v], fill: o-green-soft, sc: o-green, tc: o-green),
        cellblk([2]), cellblk([1]), cellblk([v], fill: o-green-soft, sc: o-green, tc: o-green),
        cellblk([3]), cellblk([7]), cellblk([v], fill: o-green-soft, sc: o-green, tc: o-green),
        cellblk([4]), cellblk([4]), cellblk([v], fill: o-green-soft, sc: o-green, tc: o-green),
        cellblk([5]), cellblk([9]), cellblk([v], fill: o-green-soft, sc: o-green, tc: o-green),
        cellblk([6], fill: c-os), cellblk([—], fill: c-os), cellblk([i], fill: c-new, sc: o-rust, tc: o-rust),
        cellblk([7], fill: c-os), cellblk([—], fill: c-os), cellblk([i], fill: c-new, sc: o-rust, tc: o-rust),
      )
    ],
    [
      #dh[Logical addresses — where references are legal] \
      #v(3pt)
      #membar((("program 0–10,468", 10469, c-proc), ("unused", 1819, c-new), ("invalid → trap", 4096, c-os)), h: 26pt)
      #v(3pt)
      #sm[Valid range 0 … 12,287 (pages 0–5); invalid range 12,288 … 16,383 (pages 6–7, grey) → trap. In page 5 the program ends at offset 228: 229 bytes are used and 2,048 − 229 = 1,819 bytes are unused but still legal (orange) — internal fragmentation.]
    ]
  )
]

#example(title: "Valid-bit arithmetic on a 2 KB-page system")[
  A 14-bit logical address space holds $2^14 = 16,384$ bytes (0 … 16,383). With 2 KB pages, the 11 low bits are the offset (2,048 bytes) and the 3 high bits are the page number (8 pages, 0–7). Address 10,468 lies in page 10,468 ÷ 2,048 = 5 (remainder 228), so pages 0–5 are valid and every address below 6 × 2,048 = 12,288 is legal. Addresses 10,469 … 12,287 (1,819 bytes) map to a valid page but are unused; 12,288 … 16,383 (pages 6–7) are invalid and trap.
]

*Shared pages.* Paging makes sharing natural: if several processes run the same program (a text editor, a compiler, a window system), the *same physical frames* can be mapped into each process's page table, as long as the shared code is *reentrant (pure)* — it never changes itself during execution. Each process keeps its own page table, so its private data pages still map to private frames, and the OS just makes the shared frame entries read-only. This is the classic way to run many users of one program while storing only one copy of the code.

#diagram(caption: [Shared pages (after Figure 8.16). Three processes run the same editor: their page tables map the reentrant code pages 0, 1 and 2 to the same physical frames 4, 6 and 9 (one copy of the code in memory), while each process's private data page maps to its own frame (1, 7 and 2). Frames 0, 3, 5 and 8 are free.])[
  #grid(columns: (1fr, 1fr, 1fr), column-gutter: 8pt,
    block(width: 100%, fill: white, stroke: 0.6pt + o-muted, radius: 2pt, inset: (x: 4pt, y: 4pt))[
      #align(center)[#text(font: "DejaVu Sans", size: 6.8pt, weight: "bold", fill: o-blue)[PROCESS P1]] \
      #v(2pt)
      #grid(columns: (1fr, 1fr, 1fr), gutter: 2pt,
        cellblk([code 0→4], fill: c-share, sc: o-green, size: 6.2pt),
        cellblk([code 1→6], fill: c-share, sc: o-green, size: 6.2pt),
        cellblk([code 2→9], fill: c-share, sc: o-green, size: 6.2pt),
        cellblk([data 3→1], fill: c-data, sc: o-blue, size: 6.2pt),
      )
    ],
    block(width: 100%, fill: white, stroke: 0.6pt + o-muted, radius: 2pt, inset: (x: 4pt, y: 4pt))[
      #align(center)[#text(font: "DejaVu Sans", size: 6.8pt, weight: "bold", fill: o-blue)[PROCESS P2]] \
      #v(2pt)
      #grid(columns: (1fr, 1fr, 1fr), gutter: 2pt,
        cellblk([code 0→4], fill: c-share, sc: o-green, size: 6.2pt),
        cellblk([code 1→6], fill: c-share, sc: o-green, size: 6.2pt),
        cellblk([code 2→9], fill: c-share, sc: o-green, size: 6.2pt),
        cellblk([data 3→7], fill: c-data, sc: o-blue, size: 6.2pt),
      )
    ],
    block(width: 100%, fill: white, stroke: 0.6pt + o-muted, radius: 2pt, inset: (x: 4pt, y: 4pt))[
      #align(center)[#text(font: "DejaVu Sans", size: 6.8pt, weight: "bold", fill: o-blue)[PROCESS P3]] \
      #v(2pt)
      #grid(columns: (1fr, 1fr, 1fr), gutter: 2pt,
        cellblk([code 0→4], fill: c-share, sc: o-green, size: 6.2pt),
        cellblk([code 1→6], fill: c-share, sc: o-green, size: 6.2pt),
        cellblk([code 2→9], fill: c-share, sc: o-green, size: 6.2pt),
        cellblk([data 3→2], fill: c-data, sc: o-blue, size: 6.2pt),
      )
    ],
  )
  #v(4pt)
  #dh[Physical frames 0–9] \
  #v(2pt)
  #grid(columns: (1fr,) * 10, gutter: 1.5pt, ..range(10).map(i => [#align(center)[#text(font: "DejaVu Sans Mono", size: 6.2pt, fill: o-muted)[#i]]]))
  #membar((("", 1, none), ("P1 data", 1, c-data), ("P3 data", 1, c-data), ("", 1, none), ("code", 1, c-share), ("", 1, none), ("code", 1, c-share), ("P2 data", 1, c-data), ("", 1, none), ("code", 1, c-share)), h: 20pt)
  #v(2pt)
  #sm[Every process has its own page table; the three code entries point to the same physical frames (4, 6, 9). Shared code must be reentrant (read-only), so data pages stay private. Frames 0, 3, 5 and 8 (dashed) are free.]
]

#example(title: "How much memory does sharing save?")[
  Forty users each run an editor with 150 KB of code and 50 KB of private data. Without sharing the system needs 40 × (150 + 50) = 8,000 KB. With shared code: one 150 KB copy plus 40 private data areas = 150 + 40 × 50 = 2,150 KB. The saving is 8,000 − 2,150 = 5,850 KB, i.e. 5,850 ÷ 8,000 = 73.1% of the memory that would otherwise have been used.
]

#exam-note[
  *Drawing paging translation (Final 2023 Q5b · Final 2024 Q2.2b).* Draw the logical address as two boxes `p` | `d`; an arrow from `p` to a *page table* drawn as an indexed table (index → frame); an arrow from the selected entry to a frame box `f`; join `f` with a copy of `d` into a physical bar `f` | `d`; write *physical address = frame × page size + offset*. Label the page table, `p` (page number), `d` (offset), `f` (frame number) and stress that `d` is unchanged.
]

#exam-note[
  *Paging arithmetic (Final 2023 Q3.65–67 pattern).* A physical memory of 64 KB is split into 16 frames and the kernel occupies 12 KB. *Page size* = frame size = 64 KB ÷ 16 = *4 KB*. *Offset bits*: a 4 KB page spans $2^12 = 4,096$ bytes, so the offset is *12 bits*. *Maximum pages per process*: the kernel takes 12 KB ÷ 4 KB = 3 frames, leaving 16 − 3 = 13 frames → *13 pages*. Always check: 16 frames × 4 KB = 64 KB.
]

#pitfall[
  *Paging traps.* (1) The offset is never translated — `d` enters the physical address unchanged; only `p` → `f` changes. (2) The page number is checked against the page-table length (PTLR), not against the number of frames; a 16-bit address has 6 page-number bits even when the process has only 12 pages. (3) A 64 KB memory with 16 frames does not mean 16-bit addresses: the frame number is 4 bits and the offset 12 bits. (4) TLB hit = 1 memory access; TLB miss = 2 memory accesses (plus the lookup time $t_"TLB"$ in both cases); EAT without a TLB is $2 t_"mem"$, not $t_"mem"$. (5) Paging removes external fragmentation, not internal fragmentation: on average half of the last page is wasted. (6) Shared pages are shared at the frame level through identical page-table entries; the shared code must be reentrant.
]

#source-note[Sources: Silberschatz 9e §8.5 pp. 366–377 (Figures 8.10–8.16; paging hardware and TLB pp. 372–375, protection pp. 375–376, shared pages pp. 376–377) · Lecture 06 slides 35–51 (deck labels 8.35–8.51: paging 8.35–8.43, TLB and EAT 8.44–8.47, protection 8.48–8.49, shared pages 8.50–8.51) · Lab 5 — Memory Management pp. 8–9 · Lab 6 — Memory Management slides 26–33.]

// =============================================================================
== 8.6 Structure of the Page Table

A single-level page table becomes huge. With a 32-bit logical address space and 4 KB pages the page number has 20 bits, so the table has $2^20 = 1,048,576$ entries; at 4 bytes an entry that is *4 MB per process*, and in the simplest design the table must be contiguous in physical memory. (A 32-bit page-table entry pointing to 4 KB frames would also let a machine address $2^32$ frames = $2^44$ bytes = 16 TB of physical memory.) Three structures keep page tables manageable: *hierarchical*, *hashed* and *inverted*.

=== 8.6.1 Hierarchical page tables

*Two-level paging* pages the page table itself. For a 32-bit address and 4 KB pages the 20-bit page number is split into a 10-bit outer index `p1` and a 10-bit inner index `p2`, giving the split 10 | 10 | 12. `p1` indexes the *outer page table* (page directory), whose entry gives the page holding an *inner page table*; `p2` indexes that inner table. Each table is one 4 KB page (1,024 × 4-byte entries), and inner tables exist only for the regions a process actually uses. Because translation works from the outer table inward, the scheme is also called a *forward-mapped page table*.

A 64-bit address space needs more levels. With 4 KB pages a two-level split 42 | 10 | 12 would need an outer table of $2^42$ entries × 4 B = 16 TB, so the book moves to three levels: 32 | 10 | 10 | 12, with an outer table of $2^32$ entries × 4 B = 16 GB. Every added level costs another memory access during translation.

#dtable(
  caption: [Address splits for hierarchical page tables. Only the outermost table size is shown; each inner table is one page of 1,024 four-byte entries. "Refs" counts the page-table memory reads before the data read.],
  columns: (1.05fr, 0.6fr, 1.1fr, 1.45fr, 1.0fr),
  header: ("Architecture", "Page", "Split", "Outermost table", "Refs"),
  rows: (
    ([32-bit, 2 levels (book)], [4 KB], [10 | 10 | 12], [$2^10 times 4$ B = 4 KB], [2 + data]),
    ([32-bit, 2 levels (slide)], [1 KB], [12 | 10 | 10], [$2^12 times 4$ B = 16 KB], [2 + data]),
    ([64-bit, 2 levels], [4 KB], [42 | 10 | 12], [$2^42 times 4$ B = 16 TB], [2 + data]),
    ([64-bit, 3 levels], [4 KB], [32 | 10 | 10 | 12], [$2^32 times 4$ B = 16 GB], [3 + data]),
    ([DEC VAX], [512 B], [2 | 21 | 9], [4 section tables, $2^21 times 4$ B = 8 MB each], [2 + data]),
  ),
)

#diagram(caption: [Two-level 32-bit paging walk (after Figures 8.17–8.18). Logical address 0x00403004 splits as `p1` = 1, `p2` = 3, `d` = 4. The outer page table (base in PTBR) is indexed by `p1` to find the base of inner page table 500; `p2` = 3 indexes that table to give frame 7; the physical address is frame 7 | offset 4 = 0x7004 = 28,676.])[
  #align(center)[#dh[Logical address — 32 bits (example 0x00403004)]]
  #v(2pt)
  #field-row((("31–22 · 10 bits", "p1 = 1", 10), ("21–12 · 10 bits", "p2 = 3", 10), ("11–0 · 12 bits", "d = 4", 12)))
  #v(4pt)
  #grid(columns: (0.9fr, auto, 1.25fr), column-gutter: 6pt, align: horizon,
    [
      #dh[Outer page table] \
      #v(2pt)
      #grid(columns: (auto, 1fr, 1fr, 1fr, 1fr), gutter: 2pt,
        cellblk([*idx*], fill: o-blue-soft, sc: o-blue, tc: o-blue, size: 6.0pt),
        cellblk([0], size: 6.2pt), cellblk([1], fill: c-new, sc: o-rust, tc: o-rust, size: 6.2pt), cellblk([2], size: 6.2pt), cellblk([3], size: 6.2pt),
        cellblk([*→ p.*], fill: o-blue-soft, sc: o-blue, tc: o-blue, size: 6.0pt),
        cellblk([12], size: 6.2pt), cellblk([500], fill: c-new, sc: o-rust, tc: o-rust, size: 6.2pt), cellblk([708], size: 6.2pt), cellblk([900], size: 6.2pt),
      )
      #v(2pt)
      #align(center)[#sm[`p1` = 1 → inner table in page 500]]
    ],
    harr(label: [p2], w: 26pt),
    [
      #dh[Inner page table — page 500] \
      #v(2pt)
      #grid(columns: (auto,) + (1fr,) * 8, gutter: 2pt,
        cellblk([*idx*], fill: o-blue-soft, sc: o-blue, tc: o-blue, size: 6.0pt),
        cellblk([0], size: 6.1pt), cellblk([1], size: 6.1pt), cellblk([2], size: 6.1pt),
        cellblk([3], fill: c-new, sc: o-rust, tc: o-rust, size: 6.1pt),
        cellblk([4], size: 6.1pt), cellblk([5], size: 6.1pt), cellblk([6], size: 6.1pt), cellblk([7], size: 6.1pt),
        cellblk([*f*], fill: o-blue-soft, sc: o-blue, tc: o-blue, size: 6.0pt),
        cellblk([2], size: 6.1pt), cellblk([0], size: 6.1pt), cellblk([9], size: 6.1pt),
        cellblk([7], fill: c-new, sc: o-rust, tc: o-rust, size: 6.1pt),
        cellblk([4], size: 6.1pt), cellblk([1], size: 6.1pt), cellblk([8], size: 6.1pt), cellblk([5], size: 6.1pt),
      )
      #v(2pt)
      #align(center)[#sm[`p2` = 3 → frame 7]]
    ],
  )
  #v(4pt)
  #grid(columns: (1fr, auto, 1.1fr), column-gutter: 5pt, align: horizon,
    block(width: 100%, fill: o-green-soft, stroke: 0.6pt + o-green, radius: 2pt, inset: (x: 5pt, y: 4pt))[
      #align(center)[#text(size: 7.8pt)[physical = frame × 4096 + `d` = 7 × 4096 + 4]]
    ],
    harr(),
    block(width: 100%, fill: o-green-soft, stroke: 0.6pt + o-green, radius: 2pt, inset: (x: 5pt, y: 4pt))[
      #align(center)[#text(size: 8pt)[*0x7004 = 28,676*]]
    ]
  )
]

=== 8.6.2 Hashed page tables

A *hashed page table* suits address spaces larger than 32 bits. The virtual page number is hashed into a table; each bucket heads a linked list of entries that hash to the same slot, and each entry holds *(virtual page number, frame number, next pointer)*. To translate, hash the page number, walk that chain comparing stored virtual page numbers, and take the frame from the matching entry; if no entry matches, the reference is illegal (or faults). A *clustered page table*, a variant for 64-bit sparse address spaces, hashes one entry per group of pages (for example 16 pages), so one entry stores several mappings.

#diagram(caption: [Hashed page table (after Figure 8.19) on the guide's 12-page example with `h(p) = p mod 4`. Virtual page 4 hashes to bucket 0; the first entry (VPN 8) misses, the second (VPN 4) matches and supplies frame 7, so the physical address is 7 × 1024 + `d`. For space the other buckets show one representative entry each (bucket 1: 9 → 12, with 1 → 9 and 5 → 19 omitted; bucket 2: 10 → 41, with 2 → 2 and 6 → 26 omitted; bucket 3: 7 → 3, with 3 → 14 and 11 → 8 omitted).])[
  #grid(columns: (0.8fr, auto, 1.45fr), column-gutter: 8pt, align: horizon,
    [
      #obox("CPU", [logical `p` | `d` \\ *p = 4*], fill: c-proc, sc: o-blue)
      #v(3pt)
      #align(center)[#varr(label: [hash], h: 2pt)]
      #block(width: 100%, fill: c-new, stroke: 0.8pt + o-rust, radius: 2pt, inset: (x: 6pt, y: 4pt))[
        #align(center)[#text(font: "DejaVu Sans", size: 7pt, weight: "bold", fill: o-rust)[h(p) = p mod 4] \\ #text(size: 7.6pt)[h(4) = 0 → bucket 0]]
      ]
    ],
    harr(),
    [
      #grid(columns: (26pt, 1fr), gutter: 3pt, align: horizon,
        cellblk([*0*], fill: c-new, sc: o-rust, tc: o-rust),
        grid(columns: (1fr, 1fr, 1fr), gutter: 2pt,
          cellblk([VPN 8 | f 33 | →], size: 6.4pt),
          cellblk([VPN 4 | f 7 | →], fill: c-new, sc: o-rust, tc: o-rust, size: 6.4pt),
          cellblk([VPN 0 | f 5 | ∅], size: 6.4pt),
        ),
        cellblk([*1*], fill: o-blue-soft, sc: o-blue, tc: o-blue),
        cellblk([VPN 9 | f 12 | …], size: 6.4pt),
        cellblk([*2*], fill: o-blue-soft, sc: o-blue, tc: o-blue),
        cellblk([VPN 10 | f 41 | …], size: 6.4pt),
        cellblk([*3*], fill: o-blue-soft, sc: o-blue, tc: o-blue),
        cellblk([VPN 7 | f 3 | …], size: 6.4pt),
      )
      #v(3pt)
      #sm[Bucket 0: compare VPN 8 → miss; follow `next` → VPN 4 → hit, frame 7. The lookup reads the hash table, then the data (at least two memory reads unless the TLB hits first).]
    ]
  )
]

=== 8.6.3 Inverted page tables

An *inverted page table* has one entry per *physical frame* instead of one per virtual page. The table is indexed by frame number, and each entry stores the virtual page occupying that frame together with its owner — the pair `<process-id, page-number>`, where the process-id acts as the address-space identifier. There is only *one* table for the whole system, and its size depends on physical memory, not on the size of virtual address spaces. The cost is on lookups: because the table is ordered by frame rather than by virtual page, a reference must search it. A hash table limits the search to one or a few entries, and the TLB is checked first; each hash-table access still adds a memory read. Systems that use inverted tables include the 64-bit UltraSPARC and PowerPC; the IBM RT used virtual addresses of the form `<process-id, page-number, offset>` and an inverted table searched for `<process-id, page-number>`.

#diagram(caption: [Inverted page table (after Figure 8.20) for a 6-frame physical memory with 1 KB frames. Each entry names the (process, page) occupying that frame: frame 0 → (P2, 1), 1 → (P1, 0), 2 → (P3, 0), 3 → (P1, 2), 4 → (P2, 0), 5 → (P3, 1). The reference (P1, page 2, offset 100) matches frame 3, giving physical address 3 × 1024 + 100 = 3,172; (P2, page 3) matches no entry → illegal address or page fault.])[
  #grid(columns: (1fr, auto, 1.15fr), column-gutter: 6pt, align: horizon,
    obox("CPU", [pid | page `p` | offset `d` \\ *P1 | 2 | 100*], fill: c-proc, sc: o-blue),
    harr(label: [search], w: 40pt),
    block(width: 100%, fill: white, stroke: (paint: o-muted, thickness: 0.6pt, dash: "dashed"), radius: 2pt, inset: (x: 5pt, y: 4pt))[
      #align(center)[#text(size: 7.6pt)[*one table for all processes* — look up the pair `(P1, 2)`; hash limits the search to one or a few entries]]
    ]
  )
  #v(3pt)
  #{
    let cells = (cellblk([*frame `i`*], fill: o-blue-soft, sc: o-blue, tc: o-blue, size: 6.2pt),)
    for i in range(6) {
      cells.push(cellblk([#i], fill: if i == 3 { c-new } else { white }, sc: if i == 3 { o-rust } else { o-muted }, tc: if i == 3 { o-rust } else { o-ink }, size: 6.6pt))
    }
    cells.push(cellblk([*entry*], fill: o-blue-soft, sc: o-blue, tc: o-blue, size: 6.2pt))
    let ents = (("P2","1"), ("P1","0"), ("P3","0"), ("P1","2"), ("P2","0"), ("P3","1"))
    for (idx, e) in ents.enumerate() {
      cells.push(cellblk([#e.at(0) | #e.at(1)], fill: if idx == 3 { c-new } else { o-green-soft }, sc: if idx == 3 { o-rust } else { o-green }, tc: if idx == 3 { o-rust } else { o-ink }, size: 6.5pt))
    }
    grid(columns: (40pt,) + (1fr,) * 6, gutter: 2pt, ..cells)
  }
  #v(3pt)
  #grid(columns: (1fr, 1fr), column-gutter: 8pt,
    block(width: 100%, fill: o-green-soft, stroke: 0.6pt + o-green, radius: 2pt, inset: (x: 6pt, y: 4pt))[
      #align(center)[#text(size: 7.8pt)[*match at frame 3* → physical = `i` | `d` = 3 × 1024 + 100 = *3,172*]]
    ],
    block(width: 100%, fill: c-new, stroke: 0.6pt + o-rust, radius: 2pt, inset: (x: 6pt, y: 4pt))[
      #align(center)[#text(size: 7.8pt)[*no entry* for (P2, 3) → illegal address access / page fault]]
    ]
  )
]

#dtable(
  caption: [Page-table structures compared. "Size" is what the OS stores; the last column is the trade-off to quote in an objective question.],
  columns: (0.72fr, 1.3fr, 1.15fr, 1.0fr, 1.45fr),
  header: ("Structure", "One entry maps", "Size", "Lookup", "Trade-off / examples"),
  rows: (
    ([Single-level], [page number → frame], [one per virtual page; 4 MB for 32-bit / 4 KB], [1 read at PTBR + `p`], [simple, but contiguous and huge; sparse spaces waste it]),
    ([Hierarchical], [outer: page number → inner table; inner: page number → frame], [outer table + inner tables actually used], [one read per level + data], [no single contiguous 4 MB block; more levels in 64-bit; VAX, UltraSPARC (7 levels)]),
    ([Hashed], [virtual page → frame in a chained bucket], [hash table + collision chains], [hash + chain comparisons], [good above 32 bits; clustered tables map ~16 pages per entry]),
    ([Inverted], [frame → (pid, page)], [one per physical frame, system-wide], [hash search or TLB], [small, but lookup costly and sharing hard; UltraSPARC, PowerPC]),
  ),
)

=== 8.6.4 Oracle SPARC Solaris (book only)

The book closes with Solaris on the 64-bit SPARC CPU, which solves the 64-bit problem with *hashed page tables*: two hash tables, one for the kernel and one for all user processes. Each hash entry represents a contiguous area of virtual memory — a base address plus a span (number of pages) — rather than a single page. Speed comes from a TLB of *translation table entries (TTEs)* and a cache of TTEs called the *translation storage buffer (TSB)*, with one entry per recently accessed page. On a TLB miss the hardware walks the TSB; on a TSB miss the kernel is interrupted, searches the hash table, stores the new TTE in the TSB, and returns control to the MMU to complete the translation. The lecture deck jumps from inverted tables straight to Chapter 9, so this subsection is background from the book only.

#source-note[Sources: Silberschatz 9e §8.6 pp. 378–383 (Figures 8.17–8.20; hierarchical pp. 378–380, hashed pp. 380–381, inverted pp. 381–382, Oracle SPARC Solaris pp. 382–383) · Lecture 06 slides 52–61 (deck labels 8.52–8.61: overview 8.52, hierarchical 8.53–8.57, hashed 8.58–8.59, inverted 8.60–8.61; §8.6.4 is not on the slides).]

// =============================================================================
== Exam focus

Chapter 8 is examined on both published finals in the same two ways. The big item is a *drawing* question — Final 2023 Q5 (9 marks) and Final 2024 Q2.2 (10 marks) — that asks you to illustrate, *by drawing only the process of logical-to-physical address translation*, for (a) contiguous allocation, (b) paging and (c) segmentation. The rest of the chapter appears as objective items (0.5 mark each): Final 2023 T/F 12–18 and MCQ 47–49, 51, 58, Final 2024 Q1 #9–23, and the paging-arithmetic cluster Final 2023 Q3.65–67 (64 KB memory, 16 frames, 12 KB kernel → page size, offset bits, maximum pages). No midterm in the corpus has a substantive Chapter 8 question (Midterm 2021 Q1.13 mentions swapping only in passing). The labs practise the same skills with different numbers (Lab 5; Lab 6 slides 10–33).

#diagram(caption: [The three sketches for Final 2023 Q5 / Final 2024 Q2.2 — draw them separately, each with every register and table labelled. (a) Contiguous allocation: `A < limit ?` then add the relocation (base) register. (b) Paging: `p` | `d` → page table → `f` | `d`. (c) Segmentation: `s` | `d` → segment-table entry (limit, base) → check `d < limit`, then base + `d`.])[
  #grid(columns: (1fr, 1fr, 1fr), column-gutter: 8pt,
    block(width: 100%, fill: white, stroke: 0.6pt + o-blue, radius: 2pt, inset: (x: 5pt, y: 5pt))[
      #align(center)[#text(font: "DejaVu Sans", size: 7.4pt, weight: "bold", fill: o-blue)[(a) CONTIGUOUS ALLOCATION]] \
      #v(3pt)
      #cellblk([logical address `A`], fill: c-proc, sc: o-blue)
      #v(1pt)
      #align(center)[#varr(h: 2pt)]
      #cellblk([compare `A` < limit ? \\ no → trap to OS], fill: c-new, sc: o-rust)
      #v(1pt)
      #align(center)[#varr(label: [yes], h: 2pt)]
      #cellblk([add relocation (base) register], fill: o-green-soft, sc: o-green)
      #v(1pt)
      #align(center)[#varr(h: 2pt)]
      #cellblk([physical address = base + `A`], fill: o-green-soft, sc: o-green)
    ],
    block(width: 100%, fill: white, stroke: 0.6pt + o-blue, radius: 2pt, inset: (x: 5pt, y: 5pt))[
      #align(center)[#text(font: "DejaVu Sans", size: 7.4pt, weight: "bold", fill: o-blue)[(b) PAGING]] \
      #v(3pt)
      #cellblk([logical `p` | `d` — `p` = page number], fill: c-proc, sc: o-blue)
      #v(1pt)
      #align(center)[#varr(label: [index with `p`], h: 2pt)]
      #cellblk([page table (PTBR) \\ entry `p` → frame `f`], fill: c-new, sc: o-rust)
      #v(1pt)
      #align(center)[#varr(h: 2pt)]
      #cellblk([physical `f` | `d` \\ = `f` × page size + `d`], fill: o-green-soft, sc: o-green)
    ],
    block(width: 100%, fill: white, stroke: 0.6pt + o-blue, radius: 2pt, inset: (x: 5pt, y: 5pt))[
      #align(center)[#text(font: "DejaVu Sans", size: 7.4pt, weight: "bold", fill: o-blue)[(c) SEGMENTATION]] \
      #v(3pt)
      #cellblk([logical `s` | `d` — `s` = segment number], fill: c-proc, sc: o-blue)
      #v(1pt)
      #align(center)[#varr(label: [`s` < STLR, then index], h: 2pt)]
      #cellblk([segment table (STBR): entry `s` → limit, base \\ check `d` < limit ? no → trap], fill: c-new, sc: o-rust)
      #v(1pt)
      #align(center)[#varr(h: 2pt)]
      #cellblk([physical address = base + `d`], fill: o-green-soft, sc: o-green)
    ],
  )
]

#keypoint[
  *Formulas to write from memory.* *Paging:* logical = `p` × page size + `d`; physical = `f` × page size + `d`; frames = physical memory ÷ frame size; page size = $2^"offset bits"$; page-number bits = logical-address bits − offset bits. *Segmentation:* physical = base + `d`, legal only when `s` < STLR and `d` < limit. *EAT:* $ "EAT" = alpha (t_("TLB") + t_("mem")) + (1 - alpha)(t_("TLB") + 2 t_("mem")) = 2 t_("mem") + t_("TLB") - alpha t_("mem") $ Without a TLB, EAT = $2 t_("mem")$. *Fragmentation:* the 50-percent rule makes about one-third of memory unusable; best-fit leaves the smallest leftover, worst-fit the largest, first-fit is fastest.
]

#block(breakable: false)[
#example(title: "Paging arithmetic drill — Final 2023 Q3.65–67 style")[
  A system has 64 KB of physical memory partitioned into 16 frames. (1) *Page (frame) size* = 64 KB ÷ 16 = *4 KB*. (2) A 4 KB page spans $2^12 = 4,096$ bytes, so the offset needs *12 bits* (the 64 KB machine has 16-bit addresses: 4-bit page number + 12-bit offset, matching 16 frames). (3) With a 12 KB kernel: 12 KB ÷ 4 KB = 3 frames for the kernel, leaving 16 − 3 = 13 frames → at most *13 pages* per process. Check: 16 × 4 KB = 64 KB. *Try it yourself:* 32 KB memory with 8 frames and a 12 KB kernel → 4 KB pages, 12 offset bits, 5 pages; 64 KB with 32 frames and a 6 KB kernel → 2 KB pages, 11 offset bits, 29 pages.
]
]

#dtable(
  caption: [Map of every Chapter 8 item in the published finals and where this guide covers it. Objective items carry 0.5 mark each (Final 2023 Q1: 30 true/false = 15 marks; Q2: 30 MCQs = 15 marks; Q3: 10 problems = 15 marks at 1.5 each; Final 2024 Q1: 60 MCQs = 30 marks); the drawing marks are as printed.],
  columns: (0.68fr, 0.72fr, 0.5fr, 1.8fr, 1.0fr),
  header: ("Paper", "Item", "Marks", "What is asked / tested", "Revise in this guide"),
  rows: (
    ([Final 2023], [Q5 a–c], [9], [Draw only the logical → physical translation for contiguous allocation, paging and segmentation], [§8.1.1, §8.3.1, §8.4, §8.5; Figures 1, 3, 7, 9; the three-sketch diagram (Figure 16) above]),
    ([Final 2024], [Q2.2 a–c], [10], [Same three drawings: contiguous allocation, paging, segmentation], [same as above]),
    ([Final 2023], [Q3.65–67], [4.5 (3 × 1.5)], [Paging arithmetic: 64 KB memory, 16 frames, 12 KB kernel → page size, offset bits, max pages], [Exam focus drill above; §8.5 worked example]),
    ([Final 2023], [T/F 12–18], [3.5 (7 × 0.5)], [Base/limit check order; compaction; 2-D → 1-D mapping uses a segment table, not a page table; STLR; segmentation = user view / paging = system view; TLB double access; which fragmentation each removes], [§8.1.1, §8.3.3, §8.4.2–8.4.3, §8.5, §8.5.2]),
    ([Final 2023], [MCQ 47–49, 51, 58], [2.5 (5 × 0.5)], [Logical vs physical addresses; benefit of dynamic loading; external fragmentation of contiguous allocation; purpose of the TLB; definition of internal fragmentation], [§8.1, §8.3.2–8.3.3, §8.5.1–8.5.2]),
    ([Final 2024], [Q1 #9–23], [7.5 (15 × 0.5)], [Base and limit registers; dynamic linking for shared libraries; paging avoids external fragmentation; best-fit leftover; fixed-size blocks; hole; internal-fragmentation arithmetic; relocation register; TLB caching; logical vs physical; advantage of dynamic loading; dynamic linking deferred to execution; 50-percent rule; segment count (STLR); inverted-page-table trade-off], [§8.1–8.6]),
    ([Midterms], [—], [—], [No substantive Chapter 8 item in the corpus; Midterm 2021 Q1.13 mentions swapping in passing only], [§8.2]),
    ([Lab 5 / Lab 6], [—], [—], [First-fit, best-fit and worst-fit on the lab's own 6-hole map; paging and segmentation translation; then demand paging (Chapter 9)], [§8.3, §8.4, §8.5]),
  ),
)

#dtable(
  caption: [The three drawings compared — tick every row in your answer. Each translation has its own address split, its own registers, its own check and its own formula.],
  columns: (0.85fr, 1.2fr, 1.2fr, 1.3fr),
  header: ("What to show", "Contiguous allocation", "Paging", "Segmentation"),
  rows: (
    ([Logical address], [one number `A`], [`p` | `d` (page number, offset)], [`s` | `d` (segment number, offset)]),
    ([Registers], [base (relocation) + limit], [PTBR + PTLR (and optionally TLB)], [STBR + STLR]),
    ([Lookup], [compare `A` < limit, then add base], [index page table with `p` → frame `f`], [index segment table with `s` → (limit, base)]),
    ([Check / trap], [`A` < limit else trap], [`p` < PTLR and valid bit else trap], [`s` < STLR and `d` < limit else trap]),
    ([Physical address], [base + `A`], [`f` × page size + `d` (i.e. `f` | `d`)], [base + `d`]),
    ([Offset changed?], [no offset — whole address relocated], [no — `d` copied unchanged], [no — `d` copied unchanged, then added to base]),
  ),
)

#block(breakable: false)[
#pitfall[
  *What loses marks in the drawing question.* (1) Drawing a page table for segmentation or a segment table for paging — each sub-part gets its own diagram. (2) Forgetting the check/trap branch: `A` < limit for contiguous, `p` < PTLR for paging, `s` < STLR and `d` < limit for segmentation. (3) Labelling a register without naming the box it points to (PTBR → page table, STBR → segment table). (4) Writing `base + offset` for paging: the offset is *concatenated* with the frame (`f` × page size + `d`), not added to a base. (5) Mixing up the tables: page-table entries hold a *frame number* plus valid/protection bits; segment-table entries hold a *limit and a base*. (6) In the arithmetic items: forgetting that frame size = page size, using the number of frames (16) as the number of page-number bits, or subtracting the kernel in KB instead of in frames.
]
]

#exam-note[
  *Spending the 9–10 marks.* Give each of the three drawings its own mini-diagram and roughly equal space: logical address split (1 mark), the table or registers it uses (1 mark), the check or lookup arrow (1 mark), the physical address formula (1 mark). Write the three formulas beside the drawings. For the objective items the recurring traps are: base is *added*, limit is *compared* and is a size; paging removes external but not internal fragmentation, segmentation the reverse; dynamic loading needs no OS support while dynamic linking does; a TLB hit needs one memory access; the 50-percent rule loses one-third of memory, not one-half.
]

#dtable(
  caption: [Rapid-fire recall — cover the right column and answer. These are the facts the objective items (Final 2023 T/F 12–18, MCQ 47–49, 51, 58; Final 2024 Q1 #9–23) turn on.],
  columns: (1fr, 2.05fr),
  header: ("Prompt", "Answer to give"),
  rows: (
    ([Base vs limit register], [Base (relocation) is *added*; limit is *compared* (legal if address < limit); both checked by the MMU in hardware.]),
    ([Logical vs physical address], [Logical (virtual) is generated by the CPU; physical is what the memory unit sees; the MMU translates at execution time.]),
    ([Compile / load / execution binding], [Absolute code cannot move / relocatable but fixed once loaded / movable during execution — most OSs use execution-time binding.]),
    ([Dynamic loading vs linking], [Loading: load a routine only when called; no special OS support. Linking: defer library linking until execution; needs OS help (stubs).]),
    ([First-fit / best-fit / worst-fit], [First-fit: first hole big enough, fastest. Best-fit: smallest leftover. Worst-fit: largest leftover; leaves tiny unusable fragments.]),
    ([External vs internal fragmentation], [External: enough total free memory but not contiguous (contiguous allocation, variable segments). Internal: allocated block larger than the request (paging, fixed partitions).]),
    ([Paging vs segmentation], [Paging removes external but keeps internal; segmentation removes internal but keeps external. Segmentation = user's view; paging = system's view.]),
    ([50-percent rule], [First-fit wastes about half of memory to fragmentation; roughly *one-third* of memory is unusable. Compaction fixes external fragmentation (execution-time binding only).]),
    ([Swapping], [Move a whole process between memory and backing store; transfer time is dominated by disk (100 MB at 50 MB/s = 2 s each way).]),
    ([TLB], [Associative cache of page-table entries; hit = 1 memory access, miss = 2; flushed on context switch unless ASIDs; some entries wired down.]),
    ([Valid–invalid bit], [One bit per entry; an invalid-page reference traps. Page-table entry = frame number + valid/protection bits; segment-table entry = limit + base.]),
    ([Page-table structures], [Hierarchical: outer → inner tables (more levels for 64-bit). Hashed: hash page number → chained buckets. Inverted: one entry per frame holding (pid, page); TLB first.]),
    ([Paging arithmetic], [Page size = $2^"offset bits"$; frames = memory ÷ frame size; physical = frame × page size + offset; page-number bits = address bits − offset bits.]),
  ),
)

== Final 2025 exam map

#dtable(
  caption: [Final 2025 Chapter 8 alignment. The question descriptions are paraphrased; the paper has no official answer key.],
  columns: (1.1fr, 2.15fr, 1.65fr),
  header: ("Exam item", "What to know", "Source / revision"),
  rows: (
    ([Q1 #5–6, #8 (PDF p. 1)], [Base/limit protection; paging still has internal fragmentation; segmentation does not eliminate external fragmentation.], [§§8.1.1, 8.3.3, 8.4 · Lecture 06 slides 5–6, 26, 28–34]),
    ([Q2 #33–38 (PDF pp. 3–4)], [Paging permits non-contiguous physical memory; best-fit selects the smallest sufficient hole (often leaving a tiny remainder); small pages reduce internal waste; worst-fit takes the largest hole; reentrant segments can be shared; maximum internal waste is one frame minus one byte.], [§§8.3.2–8.5 · Lecture 06 slides 25–26, 28–34, 35–51]),
    ([Q3 TLB EAT (PDF p. 4)], [At H = 90%, TLB = 20 ns and memory = 100 ns, EAT = 130 ns (120 ns hit, 220 ns miss).], [§8.5.1 · Lecture 06 slides 44–47]),
  ),
)

#source-note[Source: OS Final 2025.pdf pp. 1, 3–4 (120-minute duration assumed; no official key supplied) · Silberschatz 9e §§8.1.1, 8.3.2–8.5 · Lecture 06 slides 5–6, 25–51.]

