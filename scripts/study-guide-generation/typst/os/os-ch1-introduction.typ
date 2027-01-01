#import "../lib/os.typ": *

#show: os-guide-doc.with(
  chapter-label: "Chapter 1",
  title: "Introduction",
  range: "Sections 1.1–1.12",
  description: "What an operating system is and what it does: the layered computer system, interrupts and I/O, the storage hierarchy and caching, multiprocessor and clustered architectures, multiprogramming and time sharing, dual-mode operation and the timer, resource management, protection and security, computing environments, and open-source operating systems.",
  lectures: "Lecture 01",
  exam-matters: "Chapter 1 is a dependable source of easy marks. The midterms open with True/False or completion items on interrupts and traps, dual-mode operation, privileged instructions, synchronous vs asynchronous I/O, the storage hierarchy, multiprocessor types and multiprogramming (Midterm 2019 Q1, 2019b Q1, 2021 Q2, 2022 Q1–Q2, 2026 Q1). Finals repeat the same ideas as objective questions and add a short comparison essay (for example multiprocessor vs multicore, or multiprogramming vs time sharing).",
)

// Tighter body typography to keep the guide within its page budget.
#set text(size: 10pt)
#set par(leading: 0.68em, spacing: 0.9em)

// ---- Local diagrams helpers -------------------------------------------------
#let dbox(title, body, fill: g-accent-soft, sc: g-accent, w: 100%) = block(
  width: w,
  inset: (x: 5pt, y: 4pt),
  radius: 2pt,
  stroke: 0.75pt + sc,
  fill: fill,
)[
  #align(center)[
    #if title != "" [
      #text(font: "DejaVu Sans", size: 7.2pt, weight: "bold", fill: sc)[#title] \
    ]
    #text(size: 8.1pt)[#body]
  ]
]

#let dcap(txt, al: center) = align(al)[
  #text(font: "DejaVu Sans", size: 6.7pt, fill: g-muted)[#txt]
]

#let panel(title, note, body) = block(
  width: 100%,
  inset: 6pt,
  radius: 2pt,
  stroke: 0.6pt + g-rule,
  fill: rgb("#fbfaf7"),
)[
  #text(font: "DejaVu Sans", size: 7.3pt, weight: "bold", fill: g-accent)[#title]
  #v(3pt)
  #body
  #v(2.5pt)
  #text(size: 7pt, fill: g-muted)[#note]
]

#let tc(body) = text(size: 7.6pt, body)

#let tier(name, note, w, fill: o-blue-soft, sc: o-blue) = align(center)[
  #block(width: w, inset: (x: 3pt, y: 2.5pt), radius: 1.5pt, stroke: 0.7pt + sc, fill: fill)[
    #align(center)[
      #text(font: "DejaVu Sans", size: 7pt, weight: "bold", fill: sc)[#name] \
      #text(font: "DejaVu Sans", size: 6pt, fill: o-muted)[#note]
    ]
  ]
]

// =============================================================================
== 1.1 What Operating Systems Do

A computer system is more than hardware. The textbook opens by dividing it into four components — *hardware*, the *operating system*, *application programs*, and *users* — and asking where the operating system sits and what it is for.

#diagram(caption: [The layered view of a computer system (§1.1). Users ask application programs for results; applications reach the hardware only through the operating system, chiefly via system calls. The kernel is the part of the OS that is always running.])[
  #grid(
    columns: (1fr,),
    row-gutter: 2.5pt,
    align: center + horizon,
    obox("USERS", [People, machines, other computers — the *user view* asks for convenience and ease of use], fill: o-green-soft, sc: o-green, w: 100%),
    [#varr(label: "uses")],
    obox("APPLICATION PROGRAMS", [Word processors · compilers · Web browsers · database systems · video games — define *how* resources are used to solve user problems], fill: o-warm, sc: o-rust, w: 100%),
    [#varr(label: "system calls (the OS interface)")],
    block(width: 100%, inset: 6pt, radius: 2pt, stroke: 0.8pt + o-blue, fill: rgb("#f4f7fb"))[
      #align(center)[#text(font: "DejaVu Sans", size: 7pt, weight: "bold", fill: o-blue)[OPERATING SYSTEM — everything a vendor ships, between applications and hardware]]
      #v(2pt)
      #grid(
        columns: (1fr, 1.5fr),
        column-gutter: 6pt,
        align: center + horizon,
        obox("SYSTEM PROGRAMS", [Shell, compilers, editors, system daemons — ship with the OS, not part of the kernel], fill: white, sc: o-blue),
        obox("KERNEL", [The *one program running at all times*: process, memory, file, I/O and protection management], fill: o-blue-soft, sc: o-blue),
      )
    ],
    [#varr(label: "privileged instructions · hardware interface")],
    obox("HARDWARE", [CPU · main memory · disks · printers · keyboard, mouse, display · network interface — provides the basic computing resources], fill: o-blue-soft, sc: o-blue, w: 100%),
  )
]

#definition(title: "Operating system")[
  A program that acts as an *intermediary between a user of a computer and the computer hardware*. Its goals are to execute user programs and make solving user problems easier, to make the computer system convenient to use, and to use the computer hardware in an efficient manner.
]

=== Two views: the user and the system

*User view.* What users want depends on the machine. On a personal computer one user monopolises the resources, so the OS is designed for *ease of use*, with some attention to performance and almost none to resource utilisation. On a shared mainframe or minicomputer, many users share the machine and the OS is designed to *maximise resource utilisation* — every user gets a fair share of CPU time, memory, and I/O. Workstations connected to servers want a compromise between individual usability and resource utilisation. Mobile computers trade power and size for battery life and a touch interface; embedded computers often have little or no user interface and are designed to run without user intervention.

*System view.* From the computer's point of view the OS is the program most intimately involved with the hardware, and it has two roles:

- *Resource allocator.* It manages CPU time, memory space, file-storage space, and I/O devices, and decides between conflicting requests so that the system operates efficiently and fairly.
- *Control program.* It controls the execution of user programs to prevent errors and improper use of the computer, especially the operation and control of I/O devices.

#figure(
  kind: "table",
  supplement: [Table],
  caption: [The user view across computing contexts (§1.1.1).],
  [#data-table(
    columns: (1.25fr, 1.55fr, 1.9fr),
    header: ("Context", "Who dominates the user view?", "OS design emphasis"),
    rows: (
      ([Single-user PC], [One user monopolises the machine], [Ease of use; performance matters, resource utilisation does not]),
      ([Shared mainframe / minicomputer], [Many users at terminals share resources], [Maximise resource utilisation; fair share for every user]),
      ([Networked workstation], [Individual plus shared servers], [Compromise between individual usability and resource utilisation]),
      ([Mobile device], [Single user, touch screen, battery], [Usability, battery life, limited memory and CPU speed]),
      ([Embedded computer], [Often no user interface at all], [Run without user intervention; monitor and control hardware]),
    ),
  )],
)

=== Defining operating systems: kernel, system programs, applications

There is no universally accepted definition of what is part of the operating system. "Everything a vendor ships when you order an operating system" is a fair approximation, but it varies wildly: some systems fit in under a megabyte, others need gigabytes and are built around a graphical windowing system. The definition the course follows is narrower: the operating system is *the one program running at all times on the computer* — usually called the *kernel*. Everything else is either a *system program* (associated with the OS but not necessarily part of the kernel: shell, compilers, editors, daemons) or an *application program* (everything else). Mobile operating systems such as iOS and Android bundle a kernel with *middleware* — frameworks that provide extra services to application developers. The boundary matters in practice: the 1998 US Department of Justice case against Microsoft turned on whether a Web browser was part of the operating system.

#keypoint[
  *Kernel* = the one program running at all times. *System programs* ship with the OS but are not the kernel. *Application programs* are everything else. The *bootstrap* is firmware, not part of the kernel.
]

=== Boot and the lab view

When a computer is powered up or rebooted it needs an initial program: the *bootstrap program*, typically stored in ROM or EEPROM (together called *firmware*). It initialises all aspects of the system — CPU registers, device controllers, memory contents — locates the OS kernel, loads it into memory, and starts its execution. Once the kernel is running, system programs can become system processes (system *daemons*); on UNIX the first is `init`. The kernel is therefore the first part of the *operating system* to enter memory, but the firmware bootstrap runs before it.

Lab 1 gives the same picture in one sentence: an operating system acts as an intermediary between the user and the hardware, and its main functions are providing a user interface (graphical, command-line, or batch), executing programs and providing services for them, and allocating and managing resources. The lab uses GNU/Linux — an open-source OS run either in a virtual machine (VirtualBox, VMware) or through Windows Subsystem for Linux.

#exam-note[
  Completion items are almost always one word: "the one program running at all times" → *kernel*; "software stored in EPROM and loaded when a computer is powered up" → *bootstrap* (Midterm 2022 Q2). True/False items test the boot order (Midterm 2026 Q1, Final 2023 Q2) and the misconception that one common device driver serves all controllers (Midterm 2019 Q1, 2026 Q1). Know that the kernel is loaded by the bootstrap and remains in memory for the whole session.
]

#source-note[Source: §1.1 pp. 3–7; §1.2.1 pp. 7–8 (bootstrap) · Lecture 01 slides 3–10 · Lab 1 p. 1.]

// =============================================================================
== 1.2 Computer-System Organization

A modern general-purpose computer consists of one or more *CPUs* and several *device controllers* connected through a common *bus* that gives access to *shared memory*. Each controller manages one type of device (disk, audio, display, USB) and keeps a local buffer and registers; a *memory controller* arbitrates access to memory. The CPU and the controllers execute in parallel and compete for memory cycles. Each controller is driven by a device-specific *device driver* inside the OS — there is no single common driver for all controllers.

#diagram(caption: [A modern computer system (§1.2): CPU and device controllers share a common bus and main memory. Controllers run in parallel with the CPU; the memory controller synchronises access, and each controller has its own device driver in the OS.])[
  #grid(
    columns: (1fr, 1.35fr, 1fr),
    column-gutter: 6pt,
    row-gutter: 4pt,
    align: center + horizon,
    obox("CPU", [registers · cache · executes instructions], fill: o-blue-soft, sc: o-blue),
    box(width: 100%, inset: (x: 5pt, y: 7pt), radius: 2pt, stroke: 0.8pt + o-blue, fill: o-blue-soft)[
      #align(center)[#text(font: "DejaVu Sans", size: 7.6pt, weight: "bold", fill: o-blue)[COMMON BUS]] \
      #text(size: 7.2pt)[CPU and controllers run in parallel, competing for memory cycles]
    ],
    obox("MEMORY CONTROLLER + MAIN MEMORY", [shared memory; the controller arbitrates memory access], fill: o-blue-soft, sc: o-blue),
    grid.cell(colspan: 3)[
      #align(center)[#text(size: 7pt, fill: o-muted)[Each device controller has a *local buffer* and *special-purpose registers*, and is driven by a device-specific *device driver* in the OS.]]
    ],
    obox("DISK CONTROLLER", [local buffer + registers], fill: o-green-soft, sc: o-green),
    obox("USB CONTROLLER", [local buffer + registers], fill: o-green-soft, sc: o-green),
    obox("GRAPHICS ADAPTER", [local buffer + registers], fill: o-green-soft, sc: o-green),
    grid.cell(align: center)[#opill("disks", fill: white, sc: o-green)],
    grid.cell(align: center)[#opill("mouse · keyboard · printer", fill: white, sc: o-green)],
    grid.cell(align: center)[#opill("monitor", fill: white, sc: o-green)],
  )
]

=== Interrupts: an interrupt-driven OS

The occurrence of an event is signalled by an *interrupt* from hardware or software. Hardware may raise an interrupt at any time by sending a signal to the CPU (usually over the system bus); software raises one either by an error or by executing a special operation, the *system call*. An operating system is *interrupt driven*: with no process to run, no I/O to service, and no user to answer, it sits quietly waiting for an event.

#definition(title: "Interrupt, trap, and system call")[
  A *hardware interrupt* is an asynchronous signal from a device controller that an operation (usually I/O) has finished. A *trap* (or *exception*) is a *software-generated* interrupt caused by an error (division by zero, invalid memory access) or by a specific request from a user program — a *system call*. Both transfer control through the *interrupt vector*, a table of pointers to the service routines stored in low memory and indexed by a unique device number.
]

When the CPU is interrupted it stops what it is doing, saves the address of the interrupted instruction (on the system stack in modern machines) and the processor state, and transfers control to the appropriate *interrupt service routine* (ISR). The ISR runs; on completion the saved state is restored, the return address is loaded into the program counter, and the interrupted computation resumes as if nothing had happened. To identify the interrupt quickly, a *vectored interrupt system* indexes the interrupt vector directly with the device number; the alternative, *polling*, invokes a generic routine that examines the interrupt information and calls the specific handler. Separate code segments handle each interrupt type.

#diagram(caption: [Interrupt timeline for one process doing output (§1.2, after Figure 1.3). The CPU runs the process while the device transfers in parallel; when the transfer finishes the device interrupts, the CPU runs the short ISR, and the process resumes. Axis values are schematic time units.])[
  #grid(
    columns: (92pt, 1fr),
    column-gutter: 6pt,
    row-gutter: 5pt,
    align: (left + horizon, left + horizon),
    [#text(font: "DejaVu Sans", size: 7.2pt, weight: "bold", fill: o-blue)[CPU] #text(size: 7pt)[(process / ISR)]],
    gantt((("user process executing", 4, o-blue-soft), ("ISR", 1, o-warm), ("user process executing", 4, o-blue-soft), ("ISR", 1, o-warm), ("user process", 3, o-blue-soft))),
    [#text(font: "DejaVu Sans", size: 7.2pt, weight: "bold", fill: o-green)[DEVICE]],
    gantt((("I/O idle", 1, white), ("transferring", 3, o-green-soft), ("I/O idle", 2, white), ("transferring", 3, o-green-soft), ("I/O idle", 4, white))),
  )
  #v(1pt)
  #align(center)[#text(size: 7.2pt, fill: o-muted)[I/O request issued → transfer runs concurrently with the process → transfer done raises an interrupt → ISR runs → process resumes]]
]

#example(title: "Interrupt handling: tracing one disk read from request to resume")[
  A user process has issued a read system call and the disk controller has just finished copying the block into its local buffer. The interrupt path then runs as follows:
  + *Device signals completion.* The controller asserts the interrupt request with its unique device number; the event is asynchronous to the running program.
  + *CPU acknowledges.* It completes the current instruction, then transfers control to the fixed interrupt entry point; the hardware switches to kernel mode.
  + *State is saved.* The program counter (return address) and registers of the interrupted program are saved so that it can be resumed later.
  + *Interrupt identified.* In a vectored system the device number indexes the interrupt vector in low memory to obtain the address of the correct ISR; in a polling system a generic routine examines the interrupt information.
  + *ISR executes.* The disk driver reads the controller status, copies the data (or returns a pointer), updates the device-status table entry, and signals any waiting process.
  + *State restored.* Saved registers are reloaded and the return address is placed in the program counter; control returns to user mode.
  + *Process resumes.* Execution continues exactly where it was interrupted; the only visible cost is the time spent in the ISR.
  A *trap* (software interrupt from an error or system call) follows the same path through the interrupt vector; a system call is the controlled way for a user program to enter the kernel.
]

=== Storage structure

The CPU can load instructions only from memory, so every program that runs must be stored there. *Main memory* (RAM, usually DRAM) is the only large storage the CPU can access directly. It is an array of bytes, each with its own address, accessed by explicit load and store instructions and by automatic instruction fetches; access is random, and it is typically *volatile* (loses its contents without power). ROM cannot be changed and holds mostly static programs such as the bootstrap; EEPROM can be changed but not frequently.

Why is main memory not enough? It is usually too small for all programs and data, and it is volatile. *Secondary storage* extends main memory and holds large quantities of data permanently. The most common secondary device is the *magnetic disk*: rigid platters covered with magnetic material, logically divided into *tracks*, each subdivided into *sectors*. The disk controller handles the logical interaction between the device and the computer. *Solid-state disks* (flash memory, or DRAM with a hidden disk and battery) are nonvolatile and faster than magnetic disks.

#diagram(caption: [Schematic view of how a disk address is built (§1.2.2): the controller translates a (track, surface, sector) selection into a physical location. Widths are illustrative; the disk-controller design fixes the real bit fields.])[
  #field-row((("track / cylinder", "track number", 2), ("head", "surface", 1), ("sector", "sector number", 3)))
  #v(1pt)
  #align(center)[#dcap[track → surface (head) → sector: the controller selects the platter surface, moves the arm to the track, and waits for the sector to pass under the head.]]
]

==== The storage hierarchy

Storage systems are organised in a hierarchy according to *speed* and *cost*, and classified as *volatile* or *nonvolatile*. The higher levels are fast and expensive; as we move down, cost per bit generally decreases, access time generally increases, and capacity grows. Levels above the solid-state disk are volatile; the solid-state disk and everything below it are nonvolatile. The top four levels can be built from semiconductor memory. *Caching* (copying information into a faster storage system temporarily) is the principle that exploits this hierarchy; it is treated in §1.8. Device drivers and the I/O subsystem complete the picture.

#diagram(caption: [The storage hierarchy (§1.2.2, after Figures 1.4 and 1.11). Moving *down*: access time grows, cost per bit falls, capacity grows. The solid-state disk is the first nonvolatile level; registers, cache, and main memory are volatile. Speed and capacity figures are the textbook's 2012 values.])[
  #grid(
    columns: (1.5fr, 1.5fr, 0.85fr, 1.0fr, 1.15fr),
    column-gutter: 5pt,
    row-gutter: 3pt,
    align: (center + horizon, center + horizon, center + horizon, center + horizon, center + horizon),
    [#text(font: "DejaVu Sans", size: 6.9pt, weight: "bold", fill: o-blue)[TIER (small, fast, costly at top)]],
    [#text(font: "DejaVu Sans", size: 6.9pt, weight: "bold", fill: o-blue)[SPEED: ACCESS TIME / BANDWIDTH]],
    [#text(font: "DejaVu Sans", size: 6.9pt, weight: "bold", fill: o-blue)[COST PER BIT]],
    [#text(font: "DejaVu Sans", size: 6.9pt, weight: "bold", fill: o-blue)[CAPACITY]],
    [#text(font: "DejaVu Sans", size: 6.9pt, weight: "bold", fill: o-blue)[VOLATILITY]],
    tier("Registers", "managed by compiler", 44%, fill: o-blue-soft, sc: o-blue),
    tc[0.25–0.5 ns \ 20k–100k MB/s], tc[highest], tc[< 1 KB], tc[volatile],
    tier("Cache", "managed by hardware", 54%, fill: o-blue-soft, sc: o-blue),
    tc[0.5–25 ns \ 5k–10k MB/s], tc[very high], tc[< 16 MB], tc[volatile],
    tier("Main memory", "DRAM, managed by OS", 64%, fill: o-blue-soft, sc: o-blue),
    tc[80–250 ns \ 1k–5k MB/s], tc[high], tc[< 64 GB], tc[volatile],
    tier("Solid-state disk", "flash, managed by OS", 74%, fill: o-green-soft, sc: o-green),
    tc[25–50 µs \ 500 MB/s], tc[moderate], tc[< 1 TB], tc[*nonvolatile* (boundary)],
    tier("Magnetic disk", "managed by OS", 84%, fill: o-green-soft, sc: o-green),
    tc[5 ms = 5,000,000 ns \ 20–150 MB/s], tc[low], tc[< 10 TB], tc[nonvolatile],
    tier("Optical disk / tape", "tertiary storage", 96%, fill: o-warm, sc: o-rust),
    tc[slower than disk], tc[lowest], tc[archival / very large], tc[nonvolatile],
  )
]

#example(title: "Reading the hierarchy numbers")[
  * (a) How much bigger is a 64 GB main memory than a 16 MB cache?* $64 "GB" \/ 16 "MB" = (64 times 2^30) \/ (16 times 2^20) = 4 times 2^10 = 4096$. The memory is about four thousand times larger.
  * (b) How many times slower is a 5 ms disk access than a 0.5 ns register access?* $5 "ms" = 5,000,000 "ns"$, so the ratio is $5,000,000 \/ 0.5 = 10^7$ — ten million times slower. This gap is exactly why caches exist.
  * (c) How large can the interval of a timer built from a 10-bit counter with a 1 ms clock be?* It counts $2^10 = 1024$ steps, so intervals from 1 ms to 1024 ms in 1 ms steps (used in §1.5).
]

=== I/O structure: synchronous, asynchronous, and DMA

To start an I/O operation the device driver loads the controller's registers; the controller examines them, moves data between the device and its local buffer, and raises an interrupt when finished. There are two ways to return control to the user program after the request:

- *Synchronous I/O.* After I/O starts, control returns to the user program *only when the I/O completes*. A `wait` instruction idles the CPU until the next interrupt; a wait loop wastes cycles testing memory. At most one I/O request is outstanding at a time, so no simultaneous I/O processing happens.
- *Asynchronous I/O.* After I/O starts, control returns to the user program *without waiting* for completion. The OS tracks every device in the *device-status table* (type, address, state); when the interrupt arrives, the OS indexes the table, updates the entry, and signals the waiting process.

#diagram(caption: [Synchronous vs asynchronous I/O (§1.2.3). Synchronous: the user program waits until the transfer completes. Asynchronous: the system call returns immediately, the user program does useful work, and the interrupt is handled later. Times are schematic units; the device timeline is the same in both cases.])[
  #grid(
    columns: (108pt, 1fr),
    column-gutter: 6pt,
    row-gutter: 3.5pt,
    align: (left + horizon, left + horizon),
    [#text(font: "DejaVu Sans", size: 7pt, weight: "bold", fill: o-blue)[SYNC · user program]],
    gantt((("syscall", 1, o-blue-soft), ("blocked waiting for I/O", 4, o-warm), ("resumes", 3, o-blue-soft)), axis: false),
    [#text(font: "DejaVu Sans", size: 7pt, weight: "bold", fill: o-green)[SYNC · device]],
    gantt((("idle", 2, white), ("transfer", 3, o-green-soft), ("idle", 3, white)), axis: false),
    [#text(font: "DejaVu Sans", size: 7pt, weight: "bold", fill: o-blue)[ASYNC · user program]],
    gantt((("syscall", 1, o-blue-soft), ("continues useful work", 4, o-blue-soft), ("ISR", 1, o-warm), ("resumes", 2, o-blue-soft)), axis: false),
    [#text(font: "DejaVu Sans", size: 7pt, weight: "bold", fill: o-green)[ASYNC · device]],
    gantt((("idle", 2, white), ("transfer", 3, o-green-soft), ("idle", 3, white))),
  )
]

*Direct memory access (DMA).* Interrupt-driven I/O is fine for moving small amounts of data, but for bulk transfers such as disk I/O, one interrupt per byte would overwhelm the CPU. With DMA, the driver sets up buffers, pointers, and counters, and the controller transfers an entire *block* directly between its buffer and main memory with no CPU intervention. Only *one interrupt per block* is generated, to tell the driver the operation has finished, and the CPU is free for other work meanwhile. High-end systems use a switch architecture instead of a shared bus so several components can talk concurrently, making DMA even more effective.

#example(title: "Per-byte interrupts vs DMA (illustrative numbers)")[
  Suppose a 4 KB block is read one byte at a time, and each interrupt costs about 1 µs of CPU time to handle.
  - Number of interrupts per byte: $4096$ bytes $= 4096$ interrupts.
  - CPU overhead: $4096 times 1 "µs" = 4096 "µs" = 4.096 "ms"$.
  - Pure transfer time of 4096 bytes at 100 MB/s: $4096 \/ (100 times 10^6) "s" = 40.96 "µs"$.
  Per-byte interrupt handling would cost about *100 times* more CPU time than the transfer itself. With DMA the controller moves the block and raises *one* interrupt (≈1 µs), freeing the CPU during the 40.96 µs transfer.
]

#exam-note[
  *T/F and completion patterns.* "An OS is interrupt driven" is true; "the asynchronous method returns control before the request completes" is true; "the synchronous method allows the user to continue while I/O runs" is false. The device controller informs the CPU that it has finished by raising an *interrupt*, and the OS uses the *device-status table* to track devices. Expect the contrast between one-interrupt-per-byte (interrupt-driven I/O) and one-interrupt-per-block (DMA).
]

#source-note[Source: §1.2 pp. 7–13; Figures 1.2–1.5, 1.11 · Lecture 01 slides 11–24.]

// =============================================================================
== 1.3 Computer-System Architecture

Computer systems are categorised by the number and role of their general-purpose processors. Most systems still have one main CPU, almost all have special-purpose processors too, and multiprocessor (parallel) systems now dominate servers, desktops, laptops, and even phones.

#diagram(caption: [Ways of organising processors (§1.3): single processor, asymmetric multiprocessing (boss–worker), symmetric multiprocessing (SMP), multicore on one chip, and clustered systems. SMP and multicore share physical memory; clustered nodes are separate systems that share storage over a network.])[
  #grid(
    columns: (1fr, 1fr),
    column-gutter: 6pt,
    row-gutter: 6pt,
    panel("Single-processor system", [One general-purpose CPU; extra special-purpose processors do not make it a multiprocessor.])[
      #grid(columns: (1fr, 1fr), column-gutter: 5pt,
        obox("MAIN CPU", [general-purpose instruction set], fill: o-blue-soft, sc: o-blue, w: 100%),
        obox("SPECIAL-PURPOSE", [disk · keyboard · graphics · I/O processors], fill: white, sc: o-green, w: 100%),
      )
    ],
    panel("Asymmetric multiprocessing (ASMP)", [Boss–worker: each processor is assigned a specific task.])[
      #obox("BOSS PROCESSOR", [schedules and allocates work], fill: o-blue-soft, sc: o-blue, w: 100%)
      #varr(label: "assigns tasks")
      #grid(columns: (1fr, 1fr), column-gutter: 5pt,
        obox("WORKER 1", [predefined or assigned task], fill: o-warm, sc: o-rust, w: 100%),
        obox("WORKER 2", [predefined or assigned task], fill: o-warm, sc: o-rust, w: 100%),
      )
    ],
    panel("Symmetric multiprocessing (SMP)", [All processors are peers; no boss–worker relationship; every processor can run OS tasks.])[
      #grid(columns: (1fr, 1fr, 1fr), column-gutter: 4pt,
        obox("CPU 0", [registers + cache], fill: o-blue-soft, sc: o-blue, w: 100%),
        obox("CPU 1", [registers + cache], fill: o-blue-soft, sc: o-blue, w: 100%),
        obox("CPU 2", [registers + cache], fill: o-blue-soft, sc: o-blue, w: 100%),
      )
      #varr(label: "shared bus")
      #block(width: 100%, inset: 4pt, radius: 2pt, stroke: 0.7pt + o-green, fill: o-green-soft)[#align(center)[#text(size: 7.4pt)[*shared physical memory*]]]
    ],
    panel("Multicore (dual-core chip)", [Several cores on one chip: faster on-chip communication and lower power than separate chips.])[
      #block(width: 100%, inset: 5pt, radius: 3pt, stroke: 0.8pt + o-blue, fill: rgb("#f4f7fb"))[
        #align(center)[#text(font: "DejaVu Sans", size: 6.6pt, weight: "bold", fill: o-blue)[ONE CHIP]]
        #v(1pt)
        #grid(columns: (1fr, 1fr), column-gutter: 5pt,
          obox("Core 0", [registers + local cache], fill: o-blue-soft, sc: o-blue, w: 100%),
          obox("Core 1", [registers + local cache], fill: o-blue-soft, sc: o-blue, w: 100%),
        )
      ]
      #varr(label: "shared bus")
      #block(width: 100%, inset: 4pt, radius: 2pt, stroke: 0.7pt + o-green, fill: o-green-soft)[#align(center)[#text(size: 7.4pt)[*shared physical memory*]]]
    ],
    grid.cell(colspan: 2)[
      #panel("Clustered system", [Multiple systems working together; loosely coupled nodes sharing storage; used for high availability and high-performance computing.])[
        #grid(columns: (1fr, 1fr, 1fr, 1.3fr), column-gutter: 5pt, align: center + horizon,
          obox("NODE A", [own CPU(s) + OS], fill: o-blue-soft, sc: o-blue, w: 100%),
          obox("NODE B", [own CPU(s) + OS], fill: o-blue-soft, sc: o-blue, w: 100%),
          obox("NODE C", [own CPU(s) + OS], fill: o-blue-soft, sc: o-blue, w: 100%),
          obox("SHARED STORAGE", [storage-area network (SAN)], fill: o-green-soft, sc: o-green, w: 100%),
        )
        #v(2pt)
        #text(size: 7.2pt)[Interconnect: LAN or InfiniBand · *asymmetric clustering* = one machine in hot-standby mode · *symmetric clustering* = all nodes run applications and monitor each other · *DLM* = distributed lock manager for parallel clusters]
      ]
    ],
  )
]

=== Single-processor systems

A single-processor system has one main CPU capable of executing a general-purpose instruction set, including user processes. Almost all such systems also contain *special-purpose processors* — disk, keyboard, and graphics controllers, or I/O processors on mainframes. They run a limited instruction set and do not run user processes; some are managed by the OS (which sends a task and monitors status), others work autonomously. Their presence does *not* turn the machine into a multiprocessor: if there is only one general-purpose CPU, the system is single-processor.

=== Multiprocessor systems and their three advantages

*Multiprocessor* (also called *parallel* or *multicore*) systems have two or more processors in close communication, sharing the computer bus and sometimes the clock, memory, and peripheral devices. They have three classic advantages:

+ *Increased throughput.* More processors should mean more work done in less time, but the speed-up with $N$ processors is *less than $N$*: coordination overhead and contention for shared resources eat into the gain.
+ *Economy of scale.* Multiprocessors can cost less than the equivalent set of single-processor systems because they share peripherals, mass storage, and power supplies — and one copy of shared data on one disk is cheaper than many copies on local disks.
+ *Increased reliability.* If functions are distributed properly, the failure of one processor does not halt the system, it only slows it down. The ability to continue at a level proportional to the surviving hardware is *graceful degradation*; a system that survives the failure of any single component is *fault tolerant* (it must detect, diagnose, and if possible correct the failure). The HP NonStop system, for example, runs pairs of CPUs in lockstep and compares results.

=== Symmetric and asymmetric multiprocessing

- *Asymmetric multiprocessing (ASMP).* Each processor is assigned a specific task. A *boss* processor controls the system; the other processors either look to the boss for instructions or have predefined tasks. The boss schedules and allocates work to the workers — a *boss–worker* relationship.
- *Symmetric multiprocessing (SMP).* The most common form. Every processor performs all tasks within the operating system; all processors are *peers* and no boss–worker relationship exists. Each processor has its own registers and a private (local) cache, but all processors share physical memory. Many processes can run simultaneously (N processes on N CPUs) without much deterioration. The OS must control I/O carefully so data reach the right processor, and it must share data structures so that one CPU is not idle while another is overloaded. Windows, Mac OS X, and Linux all support SMP. Whether a system is asymmetric or symmetric can be decided by hardware or by software: SunOS 4 was asymmetric, Solaris (version 5) is symmetric on the same hardware.

*UMA vs NUMA.* If every CPU reaches every part of RAM in the same time, the system has *uniform memory access* (UMA). Adding CPUs (especially with integrated memory controllers) can make some memory closer to one CPU than another — *non-uniform memory access* (NUMA), where some accesses take longer and the OS tries to minimise the penalty through resource management.

=== Multicore, blade servers, and clusters

*Multicore.* A recent trend is to put multiple computing *cores* on a single chip. On-chip communication is faster than between-chip communication, and one chip with several cores uses significantly less power than several single-core chips. In a dual-core design each core has its own register set and local cache (other designs add a shared cache). The OS sees the cores as $N$ standard processors. Remember the direction: every multicore system is a multiprocessor, but not every multiprocessor system is multicore.

*Blade servers.* Multiple processor boards, I/O boards, and networking boards sit in one chassis. Each blade boots independently and runs its own OS; a blade can itself be multiprocessor. In effect, a blade server is several independent multiprocessor systems in one box.

*Clustered systems.* Two or more individual systems — *nodes* — are joined together to work as one; the nodes may be single-processor or multicore machines. Clusters are *loosely coupled*: they share storage (often through a *storage-area network*, SAN) and are linked by a LAN or a faster interconnect such as InfiniBand. The usual goal is *high availability*: cluster software lets each node monitor one or more of the others, and if a monitored machine fails, the monitor takes over its storage and restarts its applications, so clients see only a brief interruption.

- *Asymmetric clustering*: one machine runs applications while the other is in *hot-standby* mode, doing nothing but monitoring the active server.
- *Symmetric clustering*: two or more hosts all run applications and monitor each other; more efficient because all hardware is used, but at least two applications must be available.
- *High-performance computing (HPC)*: a cluster can run one application concurrently across all nodes. The application must be written for it — *parallelization* divides the program into components that run on separate computers and combines the results. *Parallel clusters* let multiple hosts access shared data and usually need special software plus a *distributed lock manager* (DLM) to avoid conflicting operations. *Beowulf clusters* are HPC clusters built from commodity PCs, a simple LAN, open-source Linux, and no special hardware.

#figure(
  kind: "table",
  supplement: [Table],
  caption: [Processor architectures at a glance (§1.3).],
  [#data-table(
    columns: (1.15fr, 2.05fr, 1.55fr),
    header: ("Architecture", "Distinguishing property", "Key phrase for the exam"),
    rows: (
      ([Single processor], [One general-purpose CPU; special-purpose controllers do not count], [Still a single-processor system]),
      ([Asymmetric MP], [Each processor has a specific task; boss schedules workers], [Boss–worker relationship]),
      ([Symmetric MP (SMP)], [All processors are peers and run OS tasks; private cache, shared memory], [No boss–worker relationship]),
      ([Multicore], [Multiple cores on a single chip; OS sees $N$ standard processors], [On-chip communication; lower power]),
      ([Clustered], [Separate systems (nodes) share storage over a network; loosely coupled], [High availability; hot-standby vs symmetric]),
    ),
  )],
)

#example(title: "Why $N$ processors give less than $N$× throughput — and what one failure costs")[
  * (a) Throughput with overhead.* Four independent jobs each need 100 ms of CPU time. On one processor the four jobs finish in $4 times 100 "ms" = 400 "ms"$, so throughput is $4 \/ 0.4 "s" = 10$ jobs/s. On four processors each job runs on its own CPU in 100 ms, but suppose coordination overhead adds 10 ms to the batch, so the batch takes 110 ms. Throughput is $4 \/ 0.110 "s" approx 36.36$ jobs/s — a speed-up of $36.36 \/ 10 approx 3.64$, not 4. Overhead and contention lower the gain.
  * (b) Reliability with ten processors.* Let total work be $W$. With 10 processors each does $W \/ 10$ in time proportional to $W \/ 10$. If one fails, the remaining nine each take $W \/ 9$, so the time ratio is $(W \/ 9) \/ (W \/ 10) = 10 \/ 9 approx 1.111$: the system runs about 11% slower (the textbook rounds this to "only 10 percent slower") rather than failing. That is graceful degradation.
]

#exam-note[
  *Midterm 2019 Q3 (5 marks)* asks for the two types of multiprocessor systems and the advantages of multiprocessors. Answer template: name *asymmetric* (boss–worker, each processor has a specific task) and *symmetric* (all processors are peers, each performs all OS tasks), then list *increased throughput, economy of scale, increased reliability* with one explanatory line each — exactly the three headings above. *Midterm 2021 Q2* asks you to distinguish multiprocessor from multicore (multiple processors vs multiple cores on one chip). *Midterm 2022* tests the two types as a completion item and states in T/F that multiprocessors increase throughput while decreasing reliability — *false*, reliability increases. Finals ask objective items on multiprocessor scheduling challenges such as load balancing and cache coherence.
]

#source-note[Source: §1.3 pp. 12–18; Figures 1.6–1.8 · Lecture 01 slides 25–29.]

// =============================================================================
== 1.4 Operating-System Structure

An operating system provides the environment within which programs run. It does so in two closely related ways: *multiprogramming* and *time sharing*.

*Multiprogramming* increases CPU utilisation by organising jobs so that the CPU always has one to execute. A subset of the jobs in the job pool on disk is kept in memory at once; when one job has to wait (for I/O, for example), the OS switches to another. Since the CPU can execute only one process at a time, the system needs *CPU scheduling*. Multiprogramming therefore keeps several jobs in memory simultaneously and switches whenever the running job stalls — it was developed for *batch* systems where jobs rarely need user interaction.

*Time sharing* (also called *multitasking*) is a logical extension of multiprogramming: the CPU switches among jobs so frequently that users can interact with each program while it is running. A time-sharing OS allows many users to share the computer simultaneously, since each executes in short bursts and the CPU is multiplexed among them. To be responsive, it needs a *response time* of less than about one second. The process is a *program loaded into memory and executing*.

#diagram(caption: [Multiprogramming vs time sharing (§1.4). *Top:* multiprogramming keeps several jobs in memory and switches away when the running job waits for I/O, so the CPU is never idle. *Bottom:* time sharing adds a *time slice* (timer interrupt) so the CPU returns to each job frequently enough for interactive users to feel they own the machine. Axis is schematic time.])[
  #grid(
    columns: (96pt, 1fr),
    column-gutter: 6pt,
    row-gutter: 3.5pt,
    align: (left + horizon, left + horizon),
    [#text(font: "DejaVu Sans", size: 7.2pt, weight: "bold", fill: o-blue)[MEMORY]],
    membar((("Job 1", 3, o-blue-soft), ("Job 2", 2, o-warm), ("Job 3", 3, o-green-soft))),
    [#text(font: "DejaVu Sans", size: 7.2pt, weight: "bold", fill: o-blue)[CPU · multiprogramming]],
    gantt((("Job 1", 3, o-blue-soft), ("Job 2 (1 waits for I/O)", 2, o-warm), ("Job 1", 3, o-blue-soft))),
    [#text(font: "DejaVu Sans", size: 7.2pt, weight: "bold", fill: o-blue)[JOB 1 · I/O]],
    gantt((("request", 1, o-green-soft), ("waiting", 2, white), ("resumes later", 5, o-green-soft))),
    [#text(font: "DejaVu Sans", size: 7.2pt, weight: "bold", fill: o-blue)[CPU · time sharing]],
    gantt((("P1", 1, o-blue-soft), ("P2", 1, o-warm), ("P3", 1, o-green-soft), ("P1", 1, o-blue-soft), ("P2", 1, o-warm), ("P3", 1, o-green-soft), ("P1", 1, o-blue-soft))),
    [#text(font: "DejaVu Sans", size: 7pt, fill: o-muted)[timer interrupt]],
    gantt((("", 1, none), ("tick", 1, o-warm), ("", 1, none), ("tick", 1, o-warm), ("", 1, none), ("tick", 1, o-warm), ("", 1, none)), axis: false),
  )
]

#definition(title: "Multiprogramming vs time sharing (multitasking)")[
  *Multiprogramming* keeps several jobs in memory at once so the CPU always has work; the running job is switched out when it waits (for example on I/O). *Time sharing* (multitasking) extends this by switching the CPU among jobs frequently enough — typically on a timer interrupt — that users can interact with each program while it runs. Multiprogramming maximises CPU utilisation; time sharing minimises response time for interactive users.
]

A time-sharing system must provide a much richer set of functions than a batch system: *CPU scheduling* to choose the next job, *memory management* (including *swapping* and *virtual memory*), a *file system*, *protection* between processes, *synchronisation and communication*, and *deadlock* handling. These are the subjects of the rest of the book.

#exam-note[
  Comparison questions are common. *Midterm 2021 Q2* asks you to differentiate multiprogramming from multitasking; the kernel of the answer is the box above: multiprogramming keeps several programs in memory so the CPU is always busy, while multitasking/time sharing switches them back and forth rapidly enough that users interact with each running program. *Final 2023* asks which environment has more than one process resident in memory (multiprogramming) and why time sharing needs a timer interrupt (to give each job a slice and keep response time low). *Final 2024* asks for the objective of multiprogramming (maximise CPU utilisation) and for the *degree of multiprogramming* (the number of processes in memory) — *Midterm 2019* marks "the number of processes in the ready queue" as false.
]

#source-note[Source: §1.4 pp. 19–21; Figure 1.9 · Lecture 01 slides 30–32.]

// =============================================================================
== 1.5 Operating-System Operations

Modern general-purpose operating systems are *interrupt driven*: if no process is ready to execute, no I/O device needs service, and no user is requesting service, the OS sits idle waiting for an event. The event is always signalled by an interrupt or a trap.

=== Traps and exceptions

A *trap* (or *exception*) is a software-generated interrupt, caused either by an *error* (division by zero, an invalid memory access, an attempt to execute an illegal instruction) or by a *specific request* from a user program — a *system call*. A trap transfers control to the OS, which checks the request, performs the service, and returns control to the instruction after the trap. System calls are the controlled entry points from user code into the kernel.

=== Dual-mode operation

To protect the OS and other programs from errant or malicious code, hardware provides two modes: *user mode* and *kernel mode* (also called *supervisor*, *system*, or *privileged* mode). A *mode bit* in the hardware records the current mode — the book labels kernel mode 0 and user mode 1. When a system call, interrupt, or trap occurs, hardware switches to kernel mode; the OS runs; before returning to user code it sets the mode bit back to user mode. The instruction to switch to kernel mode is itself a *privileged instruction*.

#diagram(caption: [Dual-mode operation and the controlled transition into the kernel (§1.5). A user program cannot jump into kernel code directly; it raises a trap (system call or exception), hardware switches to kernel mode, the kernel validates and executes the service, and a privileged return instruction restores user mode.])[
  #grid(
    columns: (1fr, 46pt, 1fr),
    column-gutter: 4pt,
    row-gutter: 5pt,
    align: center + horizon,
    obox("USER MODE (mode bit = 1)", [Application code runs; only non-privileged instructions are allowed. Hardware I/O, timer writes, interrupt-flag changes and mode switches are forbidden], fill: o-green-soft, sc: o-green, w: 100%),
    [#harr(label: "trap")],
    obox("KERNEL MODE (mode bit = 0)", [System call handler · interrupt service routine · error handler. All instructions are legal; the kernel validates arguments before acting], fill: o-blue-soft, sc: o-blue, w: 100%),
    obox("Privileged instruction attempted", [Illegal in user mode → the hardware traps to the OS, which usually terminates the offending process], fill: o-warm, sc: o-rust, w: 100%),
    [#harr(label: "trap")],
    obox("Kernel decides", [Repair, provide the service, or terminate the program; then returns to user mode], fill: o-warm, sc: o-rust, w: 100%),
    grid.cell(colspan: 3)[
      #align(center)[#text(size: 7.4pt)[*Return path:* the kernel restores the saved program counter and state and executes a privileged return-from-trap that sets the mode bit back to 1. Without this hardware-enforced boundary, a user program could overwrite the interrupt vector or halt the machine.]]
    ],
    grid.cell(colspan: 3)[
      #align(center)[#block(width: 100%, inset: 4pt, radius: 2pt, stroke: 0.6pt + o-rule, fill: rgb("#fbfaf7"))[
        #text(font: "DejaVu Sans", size: 6.8pt, weight: "bold", fill: o-muted)[SYSTEM CALL PATH] \
        #text(size: 7.3pt)[user program calls `read(fd, buf, n)` → trap to a specific entry in the *interrupt vector* → kernel verifies arguments and executes the driver → returns count; parameters are passed in registers, on the stack, or in memory]
      ]]
    ],
  )
]

#keypoint[
  *Privileged instructions* may execute only in kernel mode. The book's examples: switching to kernel mode, I/O control, timer management, and interrupt management. If a user program tries one, the hardware traps to the OS as an illegal instruction.
]

=== No mode bit: the MS-DOS exception

Not every system has two modes. The Intel 8088 CPU used by early MS-DOS had no mode bit and no dual-mode operation. The OS therefore had no hardware protection against user programs overwriting OS code or device drivers; it relied on the good behaviour of programs. The textbook cites MS-DOS as the example of what dual-mode operation prevents.

=== The timer

The OS must keep control of the CPU. It cannot allow a user program to loop forever or to keep it from servicing other processes or I/O. The defence is a *timer* that interrupts the CPU after a specified period. A *fixed timer* interrupts at a fixed interval (for example every 1/60 second); a *variable timer* is implemented with a fixed-rate clock and a counter that the OS decrements on each tick.

Every timer instruction is *privileged*, so a user program cannot change the interval. When the timer interrupts, control transfers to the kernel, which treats the event as a fatal error for the running program or reschedules the CPU. Interactive time-sharing systems use the timer to give each process a slice (time quantum); this is the mechanism behind the "timer interrupt" lane in Figure 2.

#example(title: "Programming a variable timer")[
  A counter is driven by a clock tick.
  * (a) *10-bit counter, 1 ms clock.* The counter can hold $2^10 = 1024$ values, so the timer can be set from 1 ms to 1024 ms in 1 ms steps: load the counter with $k$ and the interrupt fires after $k$ ticks.
  * (b) *7-minute limit with a 1-second clock.* $7 times 60 = 420$ ticks. Load 420; the counter is decremented every second; when it reaches zero (or goes negative) the timer raises an interrupt.
  Thus the range grows with the counter width, and the resolution is set by the clock rate. Choosing a wider counter or a faster clock is a hardware decision; the OS only sets the initial value.
]

#pitfall[
  Do not say that a *user program* can switch itself to kernel mode. The switch is triggered by hardware on a trap or interrupt, and the instruction that performs it is itself privileged — a user program can only *request* a switch via a system call. Also keep the book's convention straight: *kernel mode = 0*, *user mode = 1*.
]

#exam-note[
  *T/F patterns.* "A switch from user to kernel mode is non-privileged" — *false* (Midterm 2022; Midterm 2019 marks the privileged-switch statement true). "The OS lets a program execute privileged instructions by switching it to user mode" — *false*, privileged instructions need *kernel* mode (Midterm 2026). "An OS is interrupt driven" — true. *Completion:* a software-generated interrupt is a *trap*; "the timer is set by privileged instructions" is a standard reason for keeping timer code in the kernel. Expect a short explanation of dual-mode operation and the timer as part of an essay question on OS protection.
]

#source-note[Source: §1.5 pp. 21–24 · Lecture 01 slides 33–34.]

// =============================================================================
== 1.6 Process Management

A *program* is a passive entity — an executable file on disk. A *process* is a program in execution: an active entity with a program counter, a stack, a data section, and a heap, plus the resources the OS has granted it (CPU registers, memory, open files, I/O status). A single-threaded process has one program counter; a multithreaded process has one program counter per thread.

A process needs CPU time, memory, files, and I/O devices to accomplish its task. The OS is responsible for:

- *Creating and deleting* both user and system processes. (A process creates new processes with a system call such as `fork`; a process ends itself with `exit`; a parent may terminate a child with `abort` — see Chapters 3–4.)
- *Scheduling* processes and threads on the CPU.
- *Suspending and resuming* processes (for example, saving state while waiting for I/O).
- Providing mechanisms for *process synchronisation* and *interprocess communication*.
- Handling *deadlock*.

#diagram(caption: [Process management in one sentence (§1.6): the OS turns passive program files into running processes, gives each the resources it needs (CPU, memory, files, I/O), and schedules, synchronises, communicates and cleans up among them.])[
  #grid(
    columns: (1fr, 18pt, 1.4fr, 18pt, 1fr),
    column-gutter: 2pt,
    row-gutter: 4pt,
    align: center + horizon,
    obox("PROGRAM", [passive text file on disk], fill: o-warm, sc: o-rust, w: 100%),
    [#harr(label: "load")],
    obox("PROCESS = PROGRAM IN EXECUTION", [*active entity*: program counter · registers · stack · data · heap · open files · I/O state], fill: o-blue-soft, sc: o-blue, w: 100%),
    [#harr(label: "needs")],
    obox("RESOURCES", [CPU time · memory · files · I/O devices], fill: o-green-soft, sc: o-green, w: 100%),
    grid.cell(colspan: 5)[
      #block(width: 100%, inset: 4pt, radius: 2pt, stroke: 0.6pt + o-rule, fill: rgb("#fbfaf7"))[
        #align(center)[#text(size: 7.3pt)[*OS process-management jobs:* create / delete (user and system) · schedule on CPU · suspend / resume · synchronise · communicate · handle deadlock]]
      ]
    ],
  )
]

#keypoint[
  A single-threaded process has *one* program counter; a multithreaded process has *one per thread*. "A multithreaded process has a single program counter" is false (Midterm 2022).
]

#source-note[Source: §1.6 pp. 24–25 · Lecture 01 slides 35–37.]

// =============================================================================
== 1.7 Memory Management

Main memory is a large array of words or bytes, each with its own address. It is the storehouse of data and instructions that the CPU fetches directly. Every instruction and every item of data used by a running program must be in main memory. To improve CPU utilisation and response time, the OS keeps *several* programs in memory at once, sharing it.

Memory management is the set of OS activities that:

- *Track* which parts of memory are currently in use and by whom.
- *Decide* which processes and data to move into and out of memory (for example, choosing which process to load when memory becomes free).
- *Allocate and reclaim* memory space as processes are created, run, and terminate.

The memory-management scheme interacts with the hardware. The CPU has built-in hardware to enforce access rules (a *base* register and a *limit* register, or relocation and bounds registers), so that a user process cannot reach outside its own memory. The OS chooses what to place in memory and the hardware checks each access at run time. In a time-sharing system, memory managed in this way lets each process run as if it had its own memory while several processes share physical RAM.

#pitfall[
  Virtual memory lets programs use an address space larger than physical memory, but it does *not* mean a process can execute without being in memory at the moment it runs. "Virtual memory lets processes execute even if they are stored completely outside main memory" is false (Midterm 2022); the page currently executing must be resident.
]

#source-note[Source: §1.7 pp. 25–26 · Lecture 01 slide 38.]

// =============================================================================
== 1.8 Storage Management

To make the computer convenient to use, the OS provides a uniform, logical view of storage. A *file* is a logical storage unit — a named collection of related information recorded on secondary storage. The OS abstracts the physical properties of its devices into the logical storage unit, the file.

=== File-system management

The file-system component of the OS is responsible for:

- Creating and deleting files and directories.
- Providing primitives for manipulating files and directories (create, open, read, write, seek, delete).
- Mapping files onto secondary storage (translating a file name and offset into disk blocks).
- Backing up files on stable (nonvolatile) storage media.

=== Mass-storage management

The main memory is too small and too volatile to hold all data and programs permanently, so secondary storage is the backbone of the computer. The OS's mass-storage management is responsible for *free-space management* (which blocks are free), *storage allocation* (where a file's blocks go), and *disk scheduling* (the order in which requests are served). Secondary storage is also used for *tertiary storage* on removable media such as optical discs and magnetic tape — slower and cheaper, used for backup and archival; WORM (write-once, read-many) drives and rewriteable media are the two classes.

=== Caching

*Caching* is the principle of copying information from slower storage into faster storage temporarily; the faster device is the *cache*. When information is needed, the system first checks the cache: a *cache hit* means the information is there and is used directly from the fast device; a *cache miss* means the information must first be copied into the cache and then used. A cache is smaller than the storage it caches, so when it fills up a *replacement policy* decides what to evict.

#diagram(caption: [Caching: the migration of an item of data between storage levels (§1.8, after Figure 1.12). To read integer `A` the system brings it from disk into main memory, then into cache, and finally into a register; if `A` is updated, it must be written back down the chain (or the copies become inconsistent).])[
  #grid(
    columns: (1fr, 22pt, 1fr, 22pt, 1fr, 22pt, 1fr),
    column-gutter: 3pt,
    row-gutter: 4pt,
    align: center + horizon,
    obox("DISK", [nonvolatile; slowest], fill: o-warm, sc: o-rust, w: 100%),
    [#harr(label: "load")],
    obox("MAIN MEMORY", [volatile; caches disk blocks], fill: o-blue-soft, sc: o-blue, w: 100%),
    [#harr(label: "load")],
    obox("CACHE", [SRAM; hardware managed], fill: o-blue-soft, sc: o-blue, w: 100%),
    [#harr(label: "load")],
    obox("REGISTER", [fastest; CPU accesses directly], fill: o-green-soft, sc: o-green, w: 100%),
    grid.cell(colspan: 7)[
      #align(center)[#text(size: 7.3pt)[*Write-back path:* when a value is modified at a higher level it must propagate down (immediately or later before the lower copy is read), otherwise the copies disagree. Keeping all copies consistent is a central problem of caching — and a hardware cache-coherence problem in multiprocessors.]]
    ],
    grid.cell(colspan: 7)[
      #align(center)[#text(size: 7.1pt, fill: o-muted)[A cache is smaller than the storage it caches; a replacement policy chooses which item to evict on a miss.]]
    ],
  )
]

#example(title: "Average access time across the hierarchy (illustrative hit ratios)")[
  Use the textbook's 2012 hierarchy numbers: L1 cache 1 ns, L2 cache 5 ns, main memory 80 ns, solid-state disk 25,000 ns (25 µs), magnetic disk 5,000,000 ns (5 ms). Suppose *90%* of accesses hit L1; of the misses, 80% hit L2; of the rest, 99% hit main memory; of the rest, 95% hit the SSD; the remainder go to disk. The expected access time is
  $1 + 0.1 [5 + 0.2 (80 + 0.01 (25,000 + 0.05 times 5,000,000))] \
    = 1 + 0.1 [5 + 0.2 (80 + 0.01 times 275,000)] \
    = 1 + 0.1 [5 + 0.2 times 2830] = 58.1 "ns"$.
  *Where the time goes.* A disk access is needed for only $0.1 times 0.2 times 0.01 times 0.05 = 0.00001$ (one in 100,000) of accesses, yet it contributes $0.00001 times 5,000,000 = 50$ ns of average time — about 86% of the total. The SSD level contributes $0.00019 times 25,000 approx 4.75$ ns, main memory $1.584$ ns, L2 $0.4$ ns, and L1 $0.9$ ns. This is why hit ratios at the top levels matter so much, and why the disk is kept for what cannot be cached above it.
]

#pitfall[
  Caching is not the same as *buffering* (temporarily holding data while they are transferred) or *spooling* (holding jobs for a device, such as a printer queue). Caching exists specifically to make repeated access to the same data faster. Also, the *highest* levels are volatile, the *lower* levels nonvolatile — and a solid-state disk sits at the boundary as the first nonvolatile level.
]

#source-note[Source: §1.8 pp. 26–30; Figures 1.11–1.12 · Lecture 01 slides 39–43.]

// =============================================================================
== 1.9 Protection and Security

If a computer system has several processes and many users, access to the system must be regulated. *Protection* is any mechanism that controls the access of processes or users to the resources defined by the computer system. This control must provide a means for specifying the controls to be imposed and for enforcing them. *Security*, by contrast, is the defence of the system from external or internal attacks — denial-of-service attacks, worms, viruses, identity theft, and theft of service.

A system is *protected* if it enforces its access-control policies; it is *secure* if it also defends against attacks that are not part of those policies. Protection is therefore an internal mechanism for enforcing rules among cooperating processes and users, while security must consider adversaries.

=== User identity and privilege

To distinguish users, the OS attaches a *user ID* (UID) to every process and file — on Windows a *security ID* (SID). In UNIX a numeric UID is mapped to a user name for display. A user may also belong to *group IDs*, which let a set of users share resources and permissions without listing each one. A process runs with the identity of its owner and may be granted additional privileges only in controlled ways.

*Privilege escalation* is the act of gaining more privilege than intended — for example a normal user running a program that needs to modify a protected file. UNIX implements controlled escalation with the *setuid* bit: a program owned by root with setuid runs with the owner's *effective UID* (the identity used for permission checks) rather than the invoking user's real UID. The kernel must validate every privileged operation.

#example(title: "Protection vs security in one scenario")[
  A student's program tries to open a file in another student's directory. The OS checks the process's UID against the file's owner and permission bits and refuses the open. That refusal is *protection* — an internal rule enforced by the kernel. If the student instead exploits a bug in the file server over the network to read the file without permission, or floods the machine with packets so that no one can use it, that is an *attack* and falls under *security* (including denial of service). The same mechanism, the access-control check, must be correct in both cases, but security must also assume the rules are being attacked.
]

#source-note[Source: §1.9 pp. 30–31 · Lecture 01 slide 44.]

// =============================================================================
== 1.10 Kernel Data Structures (coverage-exempt)

*Coverage-exempt brown-out.* The course outline flags the detailed data-structure implementations here as lower-priority than the rest of Chapter 1. You should still recognise the names and one-line properties, because later chapters on scheduling (queues, trees), memory (lists, bitmaps) and file systems (trees, hash tables) use them constantly.

#data-table(
  columns: (1.0fr, 2.5fr),
  header: ("Structure", "What it does / where the kernel uses it"),
  rows: (
    ([List (singly, doubly, circular linked)], [Arbitrary-length sequence with O(n) search; doubly linked lists let items be removed in O(1) once found. Used for process and device lists.]),
    ([Stack (LIFO)], [Push/pop at one end; used for function-call frames and interrupt contexts.]),
    ([Queue (FIFO)], [Enqueue at the tail, dequeue at the head; used for ready queues, I/O request queues.]),
    ([Tree (binary search tree, balanced tree)], [Ordered search; balanced BSTs give O(lg n) search/insert/delete. Used for memory-region and file-system structures.]),
    ([Hash function and hash map], [Key → bucket; O(1) expected lookup, collisions handled by chaining. Used for symbol tables, file lookups, locks.]),
    ([Bitmap], [String of bits, one per resource; `001011101` marks resources 2, 4, 5, 6, 8 unavailable. Used for free-space tracking.]),
  ),
)

#source-note[Source: §1.10 pp. 31–35.]

// =============================================================================
== 1.11 Computing Environments

Operating systems have adapted to many settings. The exam expects you to recognise each environment from a one-line description and to know which ones are distributed or networked.

#diagram(caption: [Computing environments summarised (§1.11). Each panel names the setting, its organising idea, and a typical example; real-time embedded systems are set apart because correctness depends on meeting *time constraints* (Midterm 2019 marks "space constraints" as false).])[
  #grid(
    columns: (1fr, 1fr, 1fr, 1fr),
    column-gutter: 5pt,
    row-gutter: 5pt,
    panel("Traditional", [Stand-alone PCs; portals; thin clients / network computers; firewalls.])[
      #grid(columns: (1fr, 1fr), column-gutter: 3pt,
        opill("PC · portal", fill: o-blue-soft, sc: o-blue),
        opill("thin client", fill: white, sc: o-blue),
        opill("firewall", fill: o-warm, sc: o-rust),
        opill("server", fill: o-green-soft, sc: o-green),
      )
    ],
    panel("Mobile", [Handheld wireless devices: iOS, Android; GPS, accelerometer, gyroscope; 802.11 and cellular.])[
      #grid(columns: (1fr, 1fr), column-gutter: 3pt,
        opill("phone · tablet", fill: o-blue-soft, sc: o-blue),
        opill("iOS / Android", fill: white, sc: o-blue),
        opill("sensors · GPS", fill: o-green-soft, sc: o-green),
        opill("Wi-Fi / 4G", fill: o-warm, sc: o-rust),
      )
    ],
    panel("Distributed", [Separate, possibly heterogeneous systems connected by a network (TCP/IP; LAN, WAN, MAN, PAN).])[
      #grid(columns: (1fr, 1fr), column-gutter: 3pt,
        opill("network OS", fill: o-blue-soft, sc: o-blue),
        opill("distributed OS", fill: white, sc: o-blue),
        opill("TCP/IP", fill: o-green-soft, sc: o-green),
        opill("heterogeneous hosts", fill: o-warm, sc: o-rust),
      )
    ],
    panel("Client–server", [Clients request services; servers provide them: compute server (database), file server (Web server).])[
      #grid(columns: (1fr, 16pt, 1fr), column-gutter: 2pt, align: center + horizon,
        opill("client", fill: o-blue-soft, sc: o-blue),
        [#text(size: 8pt)[→]],
        opill("server", fill: o-green-soft, sc: o-green),
      )
      #v(1pt)
      #text(size: 6.8pt, fill: o-muted)[request / response over a network]
    ],
    panel("Peer-to-peer (P2P)", [All nodes are peers; no client–server distinction. Centralised lookup (Napster index) vs broadcast discovery (Gnutella) vs hybrid (Skype).])[
      #grid(columns: (1fr, 1fr, 1fr), column-gutter: 3pt,
        opill("peer", fill: o-blue-soft, sc: o-blue),
        opill("peer", fill: o-blue-soft, sc: o-blue),
        opill("peer", fill: o-blue-soft, sc: o-blue),
      )
      #v(1pt)
      #text(size: 6.8pt, fill: o-muted)[each peer may serve and request]
    ],
    panel("Virtualisation", [A VMM lets several guest OSs run on one host, each natively on the same CPU (VMware); emulation when the source CPU differs (Rosetta) is slowest; interpretation is slower still.])[
      #grid(columns: (1fr, 1fr), column-gutter: 3pt,
        opill("VMM / hypervisor", fill: o-blue-soft, sc: o-blue),
        opill("guest OS 1 · 2", fill: white, sc: o-blue),
        opill("host hardware", fill: o-green-soft, sc: o-green),
        opill("emulation", fill: o-warm, sc: o-rust),
      )
    ],
    panel("Cloud computing", [Public, private, hybrid clouds; services as SaaS, PaaS, IaaS; load balancers and firewalls; Amazon EC2 is the textbook's example.])[
      #grid(columns: (1fr, 1fr), column-gutter: 3pt,
        opill("SaaS", fill: o-blue-soft, sc: o-blue),
        opill("PaaS", fill: white, sc: o-blue),
        opill("IaaS", fill: o-blue-soft, sc: o-blue),
        opill("EC2 · load balancer", fill: o-green-soft, sc: o-green),
      )
    ],
    panel("Real-time embedded", [Most prevalent form; little or no UI; fixed, well-defined *time* constraints — correct only if the result is produced on time.])[
      #grid(columns: (1fr, 1fr), column-gutter: 3pt,
        opill("hard real-time", fill: o-warm, sc: o-rust),
        opill("time-sharing (soft)", fill: white, sc: o-blue),
        opill("batch", fill: o-green-soft, sc: o-green),
        opill("no time constraint", fill: white, sc: o-green),
      )
    ],
  )
]

=== Details worth a sentence each

- *Traditional.* Personal computers, portals (Web pages acting as a gateway), thin clients/network computers that rely on a server for computation and storage, and firewalls that filter traffic between trusted and untrusted networks.
- *Mobile.* Handheld devices with a touch interface and battery constraints; the OS is designed for usability and power economy, and the device senses location, tilt and motion (GPS, accelerometer, gyroscope).
- *Distributed.* Separate systems connected by a network; users see a collection of machines. A *network operating system* gives each machine its own OS and provides remote access (file sharing, remote login); a *distributed operating system* presents a single system image across the machines. Networks range from a *PAN* (personal area network) through *LAN* (local) and *MAN* (metropolitan) to *WAN* (wide area).
- *Client–server.* The client–server model divides roles: a *compute server* provides processing (for example a database), a *file server* provides storage (for example a Web server serving pages).
- *Peer-to-peer.* Every node acts as both client and server; there is no central authority. Finding resources needs a lookup mechanism: a centralised index (Napster) or a broadcast discovery protocol (Gnutella); some systems are hybrid (Skype uses supernodes).
- *Virtualisation.* A *virtual machine manager* (VMM, hypervisor) runs guest operating systems on one physical host as if each had the hardware to itself. Guest OSs must be native to the same CPU for full speed; *emulation* runs code for a different CPU and is the slowest option, while *interpretation* translates instructions one at a time (slowest of the three styles).
- *Cloud.* Resources are delivered as services over a network. Deployment models: public, private, hybrid. Service models: *SaaS* (application), *PaaS* (platform), *IaaS* (infrastructure, for example Amazon EC2). Clouds rely on load balancers, firewalls, and management tools that move or grow resources on demand.
- *Real-time embedded.* Embedded systems appear in cars, home appliances, robots and industrial controllers, often with little or no user interface. A *real-time* system has well-defined fixed time constraints: processing must be done within the constraint or the system has failed. *Hard real-time* systems guarantee a task finishes on time (for example a car's airbag controller). *Time-sharing* (soft real-time) makes a best effort to be responsive; *batch* systems have no time constraint.

#keypoint[
  The three-way comparison to reproduce in an essay: *batch* — no user interaction, no time constraint, maximise CPU utilisation; *time-sharing* — interactive, response time is desirable and typically under a second, minimise response time; *real-time* — correctness depends on meeting a hard deadline.
]

#exam-note[
  *Midterm 2019* T/F: a real-time OS must operate within *time* constraints, not "space" constraints (*false*). *Midterm 2022*: P2P nodes have no client–server distinction; virtualisation runs guest OSs on a VMM. Finals ask classification items (which environment matches a description) and a definition of hard real-time. When a question names a "distributed" system, remember it can be heterogeneous and network-based; a cluster is a tighter, shared-storage form covered in §1.3.
]

#source-note[Source: §1.11 pp. 35–43 · Lecture 01 slides 45–56.]

// =============================================================================
== 1.12 Open-Source Operating Systems

Open-source operating systems are those whose source code is made available for anyone to study, modify, and redistribute. The textbook uses them for two reasons: they are increasingly common in servers, phones and embedded devices, and they are the best learning tool because the source code is the real implementation of every idea in this book. Linux and BSD UNIX are the main examples; Microsoft Windows and Mac OS X are proprietary (though the Darwin core of Mac OS X is based on BSD).

=== Free software and licensing

The *Free Software Foundation* (FSF), founded by *Richard Stallman* in 1983, sponsors the *GNU* project, which by 1991 had produced nearly all the components of a UNIX-like system except the kernel. The *GNU General Public License* (GPL) introduced *copyleft*: anyone may redistribute GPL software, but must supply the source code, may not restrict others from using it, and must apply the same license to derived works. The 1985 *GNU Manifesto* set out the philosophy: software should be free to study, share and improve.

=== Linux

*Linux* began in 1991 as a kernel written by *Linus Torvalds*, combined with the GNU tools to form a complete operating system. Linux is distributed by many *distributions* (Red Hat, SUSE, Fedora, Debian, Slackware, Ubuntu, and others), each bundling the kernel with utilities, an installer, and often a desktop environment. The kernel is released under the GPL.

=== BSD UNIX and its descendants

*BSD* (Berkeley Software Distribution) began in 1978 as a derivative of AT&T UNIX from the University of California, Berkeley. *4.4BSD-lite* (1994) was a release without AT&T code, and it became the ancestor of *FreeBSD*, *NetBSD*, *OpenBSD* and *DragonFly BSD*. *Darwin*, the core of Mac OS X, is derived from BSD as well.

=== Running open-source systems

Because the source is open, you can study, rebuild and instrument the OS itself. You can run one inside a virtual machine on your own computer (VMware, VirtualBox, or QEMU), or through Windows Subsystem for Linux (WSL) — the approach Lab 1 takes with Linux. Open-source systems also support *containers* and cloud images, which is why most cloud servers run Linux.

#keypoint[
  *Linux* = kernel by Linus Torvalds (1991) + GNU tools; *GPL* = copyleft (source travels with the binary; derived works stay under the same license); *BSD* = Berkeley derivative of UNIX (1978), with FreeBSD/NetBSD/OpenBSD/DragonflyBSD descendants; *Mac OS X* = proprietary, though Darwin is BSD-derived.
]

#source-note[Source: §1.12 pp. 43–47 · Lecture 01 slide 57 · Lab 1 p. 2 (WSL, VirtualBox, Linux commands).]

// =============================================================================
== Exam focus

Chapter 1 is tested mainly as short objective items plus one or two short-answer comparisons. The fastest way to prepare is to memorise the one-line definitions and the traps in the table below, then rehearse the essay skeletons.

=== One-line definitions to know cold

#figure(
  kind: "table",
  supplement: [Table],
  caption: [Chapter 1 definitions that appear as completion or T/F items.],
  [#data-table(
    columns: (1.05fr, 2.55fr),
    header: ("Term", "Answer to give"),
    rows: (
      ([Operating system], [Intermediary between user and hardware; resource allocator and control program.]),
      ([Kernel], [The one program running at all times; the part of the OS always in memory.]),
      ([Bootstrap], [Firmware in ROM/EPROM that initialises the system and loads the kernel at power-up/reboot.]),
      ([Interrupt], [Hardware or software signal that changes the flow of execution; the OS is interrupt driven.]),
      ([Trap / exception], [Software-generated interrupt from an error or a system-call request.]),
      ([System call], [Controlled request from a user program to the kernel, entering via a trap to the interrupt vector.]),
      ([Device driver], [OS module that controls one specific device controller — one per controller, not one for all.]),
      ([DMA], [Controller moves a whole block directly to/from main memory, interrupting the CPU once per block.]),
      ([Multiprogramming], [Several jobs kept in memory so the CPU always has one to execute; raises utilisation.]),
      ([Time sharing], [Rapid CPU switching on timer interrupts so interactive users can use the system; lowers response time.]),
      ([Degree of multiprogramming], [Number of processes currently in memory.]),
      ([Process], [A program in execution — an active entity.]),
      ([Caching], [Copying data into faster temporary storage; check the cache first (hit = use it, miss = copy then use).]),
      ([Symmetric / asymmetric MP], [All processors are peers (SMP) vs boss–worker processors with specific tasks (ASMP).]),
      ([Real-time system], [Correctness depends on meeting fixed, well-defined *time* constraints.]),
      ([Protection vs security], [Internal access control vs defence against internal/external attacks.]),
    ),
  )],
)

=== True/False traps and how to reason them out

#figure(
  kind: "table",
  supplement: [Table],
  caption: [Common Chapter 1 trap patterns, paraphrased from the past papers.],
  [#data-table(
    columns: (2.45fr, 0.55fr, 1.9fr),
    header: ("Statement pattern", "Verdict", "Why"),
    rows: (
      ([One common device driver handles all device controllers], [F], [Each controller has its own device driver.]),
      ([Solid-state disks are nonvolatile but slower than magnetic disks], [F], [SSD is nonvolatile and *faster* than magnetic disk.]),
      ([Switching from user mode to kernel mode is non-privileged], [F], [Mode switching is a privileged operation triggered by a trap or interrupt.]),
      ([The OS lets a user program execute privileged instructions by putting it in user mode], [F], [Privileged instructions require *kernel* mode.]),
      ([An atomic instruction can be interrupted midway], [F], [Atomic means non-interruptible.]),
      ([Asynchronous I/O returns control before the request completes], [T], [That is the definition; synchronous waits until completion.]),
      ([Multiprocessors increase throughput but reduce reliability], [F], [They increase reliability through graceful degradation / fault tolerance.]),
      ([Virtual memory lets a process execute while stored completely outside main memory], [F], [The executing page must be in memory.]),
      ([A multithreaded process has a single program counter], [F], [One program counter per thread.]),
      ([Creating, deleting and scheduling both user and system processes is process management], [T], [That is exactly the process-management list in §1.6.]),
      ([The ready state means a process is waiting for an event], [F], [Ready = waiting for the CPU; blocked/waiting = waiting for an event.]),
      ([Multiprogramming keeps several programs in main memory so the CPU always has one to run], [T], [Its definition and purpose.]),
      ([Multiprogramming guarantees every process a fast response for interactive users], [F], [That is time sharing; multiprogramming maximises utilisation.]),
      ([A real-time system only has to work within space constraints], [F], [Time constraints; hard real-time misses a deadline = failure.]),
      ([The degree of multiprogramming is the number of processes in the ready queue], [F], [It is the number of processes in memory.]),
      ([The kernel is loaded by the bootstrap and stays in memory for the whole session], [T], [The kernel is the one program always running.]),
      ([A kernel module cannot be loaded while the system is running], [F], [Modules can be loaded/unloaded at run time.]),
    ),
  )],
)

=== Essay skeletons

*1. Main types of multiprocessor systems and their advantages.*
- Define multiprocessor: two or more processors in close communication sharing the bus and sometimes clock, memory, peripherals.
- *Asymmetric (ASMP):* each processor is assigned a specific task; a boss processor controls the system and allocates work; worker processors execute predefined/assigned tasks (boss–worker relationship).
- *Symmetric (SMP):* all processors are peers; each performs all OS tasks; each has its own registers and local cache, all share physical memory; OS must manage I/O and shared data structures carefully.
- Advantages, one line each: *increased throughput* (more work per unit time, though speed-up < N because of overhead and contention); *economy of scale* (share peripherals, mass storage, power supplies); *increased reliability* (graceful degradation; fault tolerance — failure of one processor slows rather than halts the system).

*2. Multiprocessor vs multicore.* Multiprocessor = multiple processor chips/sockets in one system; multicore = multiple cores on a *single chip*, communicating on-chip (faster, lower power). Every multicore system is a multiprocessor, but not every multiprocessor is multicore.

*3. Multiprogramming vs multitasking (time sharing).* Multiprogramming keeps several programs in main memory and switches when the running one waits (for example on I/O), maximising CPU utilisation (batch roots). Multitasking/time sharing adds rapid timer-driven switching so each program gets slices frequently and users can interact with all of them; objective is response time.

*4. Operations of an operating system.* As intermediary/user interface (GUI, CLI, batch); program execution and services (loading, I/O, file access, communication); resource allocation and management (CPU scheduling, memory management, storage, I/O devices); protection and security; error detection.

*5. Interrupt handling steps.* Device raises interrupt → CPU finishes current instruction and switches to kernel mode → saves PC and registers → identifies the handler via interrupt vector (vectored) or polling → ISR runs, updates device-status table and signals waiter → restore state, return to user mode, resume.

*6. Caching.* Copy information from slower to faster storage (e.g. disk → memory → cache → register); check faster storage first; hit = use directly; miss = copy into cache and use; cache smaller than cached store, replacement policy on full; must keep copies consistent on writes. Why it works: locality and the huge speed/cost gap in the hierarchy.

#exam-note[
  *Where each paper leans.* *Midterm 2019*: T/F on drivers, SSDs, privileged mode switching, real-time constraints, multiprogramming/ready queue; essay on multiprocessor types and advantages. *Midterm 2019b*: fill-in the storage hierarchy (volatility, size, cost, speed directions); T/F on atomic instructions. *Midterm 2021*: distinguish multiprocessor vs multicore and multiprogramming vs multitasking.
]

#exam-note[
  *Midterm 2022*: T/F on interrupt-driven OS, mode switching, asynchronous I/O, multiprocessor reliability, virtual memory, threads, process management and process states; fill-ins on kernel, bootstrap, interrupt, two multiprocessing types, file-system mapping; definitions of OS, process and caching. *Midterm 2026*: T/F on atomic instructions, process termination (`abort` not `exit` for a parent ending a child), bootstrap vs kernel, device drivers, multiprogramming, privileged instructions and throughput definition.
]

#exam-note[
  *Final 2023*: T/F on kernel/modules and OS concepts, MCQs on multiprogramming environment, multiprogramming vs time sharing, bootstrap and OS layers. *Final 2024*: MCQs on the objective of multiprogramming, degree of multiprogramming, round-robin time sharing and policy/mechanism separation. *Final 2025* (PDF pp. 1–2): Q1 #11, #16, #18–19 and Q2 #21 revisit OS functions, privileged-mode enforcement, trap direction and interrupts. For Q1 #11, use the textbook pair *resource allocator and control program*, not application development (§1.1, pp. 3–7; Lecture 01 slides 3–10). Review interrupts in §§1.2, 1.5 (pp. 7–13, 21–24; Lecture 01 slides 11–24, 33–34).
]

#pitfall[
  Read each T/F statement for its *one wrong word*: "all controllers" vs "each controller", "non-privileged" vs "privileged", "user" vs "kernel", "space" vs "time", "decreases" vs "increases", "one" vs "one per thread", "stored completely outside memory". Mark the word, then decide.
]

#source-note[Source: all facts above are drawn from §1.1–§1.12 of Silberschatz 9e and Lecture 01; exam patterns paraphrased from Midterm 2019, 2019b, 2021, 2022, 2026 and Finals 2023–2025 (no question text copied verbatim). Final 2025 Q1 #11, #16, #18–19 and Q2 #21: `OS Final 2025.pdf`, pp. 1–2.]
