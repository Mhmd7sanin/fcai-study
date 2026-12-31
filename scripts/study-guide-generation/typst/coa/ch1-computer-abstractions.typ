#import "../lib/guide.typ": *

#show: guide-doc.with(
  chapter-label: "Chapter 1",
  title: "Computer Abstractions and Technology",
  range: "Sections 1.1–1.11",
  description: "How a program written in C becomes signals in silicon: the abstraction stack, the five classic components, the memory hierarchy, the CPU performance equation, the power wall, and the multicore turn — with worked exam-style problems.",
  lectures: "Lectures 01–02",
  exam-matters: "Chapter 1 supplies the formulas and concepts behind several recurring questions: Amdahl's law and parallel speedup (Final 2009 Q1, Final 2013 Q1–Q2), CPU-time and performance equations (Final 2013 Q3, Final 2017 Q3), the 20 s → 16.8 s compiler/CPI puzzle (Midterm 2026 Part 1 Q4), and locality / programming-concepts essays (Final 2014 Q1, 2016 Q3, 2017 Q4). The worked examples and the Exam focus section are built around these patterns.",
)

// Slightly tighter body typography to keep the guide within its page budget.
#set text(size: 10pt)
#set par(leading: 0.65em, spacing: 0.88em)

// ---- Local diagram helpers --------------------------------------------------
#let dbox(title, body, fill: g-accent-soft, sc: g-accent, w: 100%) = block(
  width: w,
  inset: (x: 5pt, y: 4pt),
  radius: 2pt,
  stroke: 0.75pt + sc,
  fill: fill,
)[
  #align(center)[
    #text(font: "DejaVu Sans", size: 7.2pt, weight: "bold", fill: sc)[#title] \
    #text(size: 8.1pt)[#body]
  ]
]

#let dcap(txt) = text(font: "DejaVu Sans", size: 6.7pt, fill: g-muted)[#txt]

// =============================================================================
== 1.1 Introduction

Chapter 1 sets the frame for the whole course. It explains why computer performance has improved so explosively since electronic computing began in the late 1940s, fixes the vocabulary used in every later chapter, and ends with the two forces that dominate modern design: *parallelism* and the *memory hierarchy*. Before touching any hardware, the textbook classifies computers by the applications they serve, because different markets demand different trade-offs among performance, cost, and power.

=== Classes of computing applications

Although everything from a smart appliance to a supercomputer is built from the same core hardware technologies (Sections 1.4–1.5), the technologies are combined in different ways for different design goals.

#figure(
  kind: "table",
  supplement: [Table],
  caption: [Classes of computers in Section 1.1.],
  [#data-table(
    columns: (1.15fr, 2.15fr, 1.7fr),
    header: ("Class", "What it is / who uses it", "Design emphasis"),
    rows: (
      ([*Personal computer (PC)*], [Single-user machine with graphics display, keyboard, mouse; runs third-party software.], [Good performance for one user at low cost; drives technology volume.]),
      ([*Server*], [Runs larger programs for many users simultaneously, typically reached only through a network; spans low-end (\$1,000) machines to supercomputers.], [Large workloads, storage, I/O capacity, and *dependability* (a crash is expensive).]),
      ([*Supercomputer*], [Tens of thousands of processors and many terabytes of memory; weather forecasting, oil exploration, protein structure.], [Highest capability; costs tens to hundreds of millions of dollars; a small fraction of the server market.]),
      ([*Embedded computer*], [A computer inside another device running one predetermined application (car, TV, aircraft, cargo ship).], [Minimum adequate performance under stringent cost and power limits; high dependability, often by simplicity or redundancy.]),
    ),
  )],
)

Two newer categories extend the list. *Personal mobile devices* (PMDs) — smartphones and tablets — are battery-operated, wirelessly connected devices costing hundreds of dollars, with touch or speech input; they are replacing the PC in the PostPC era (smartphones passed PCs in unit sales in 2011). *Cloud computing* replaces the traditional server: warehouse-scale computers (WSCs) such as Amazon's and Google's contain on the order of 100,000 servers, and companies rent capacity from them to deliver *Software as a Service* (SaaS) to PMDs. A modern application often runs partly on the PMD and partly in the cloud.

#keypoint[
  Embedded computers are the *largest* class by number of units sold. PCs and PMDs are tuned for single-user *response time* at low cost/battery budget; servers and WSCs for *throughput* and dependability; embedded systems for doing one job inside a tight cost/power envelope.
]

=== Decimal and binary prefixes

Memory sizes and communication rates mix two prefix systems, and the gap grows with each step. The textbook's Figure 1.1 resolves the ambiguity by naming binary prefixes separately: a *kilobyte* (KB) is $10^3$ bytes while a *kibibyte* (KiB) is $2^10 = 1024$ bytes (about 2% larger); *megabyte* (MB) $10^6$ vs *mebibyte* (MiB) $2^20$ (about 5%); *gigabyte* (GB) $10^9$ vs *gibibyte* (GiB) $2^30$ (about 7%); *terabyte* (TB) $10^12$ vs *tebibyte* (TiB) $2^40$ (about 10%). The same prefixes apply to bits (Gb $= 10^9$ bits, Gib $= 2^30$ bits). Network rates are normally decimal, whereas memory capacity is often binary.

#keypoint[
  Convert units before comparing numbers: $1 "byte" = 8 "bits"$, $1 "GHz" = 10^9 "cycles/s"$, $1 "ps" = 10^(-12) "s"$. Mixing MB/MiB or Mbit/s with bytes is a classic source of a factor-of-8 or factor-of-1.05 error.
]

=== What determines program performance

The first *Understanding Program Performance* summary in the book makes the division of labour explicit: a program's performance is the product of choices made at every level, from the algorithm down to the I/O subsystem.

#figure(
  kind: "table",
  supplement: [Table],
  caption: [How hardware and software components affect performance (§1.1).],
  [#data-table(
    columns: (1.5fr, 2.6fr),
    header: ("Hardware or software component", "What it determines"),
    rows: (
      ([Algorithm], [Number of source-level statements executed, and the number of I/O operations]),
      ([Programming language, compiler, architecture], [Number of machine instructions executed per source-level statement]),
      ([Processor and memory system], [How fast instructions can be executed]),
      ([I/O system (hardware and operating system)], [How fast I/O operations can be executed]),
    ),
  )],
)

To prove that these layers matter, the book follows one C program (matrix–vector multiplication) across later chapters and reports an overall speedup of roughly 200×, built from subword parallelism (factor 3.8×), loop unrolling for instruction-level parallelism (2.3×), cache blocking for the memory hierarchy (2.5×), and OpenMP loops for multicore thread-level parallelism (14×). None of those gains comes from raising the clock rate alone; each comes from understanding one layer of the system below the program.

#source-note[Source: §1.1, pp. 3–10.]

// =============================================================================
== 1.2 Eight Great Ideas in Computer Architecture

Eight ideas have shaped computer architecture over the last 60 years and are still the themes behind nearly every technique in the book. They are worth memorising as a checklist: when a later chapter introduces a mechanism, ask which of the eight ideas it implements.

+ *Design for Moore's Law.* Integrated-circuit resources double every 18–24 months (Gordon Moore's 1965 prediction). Because a computer design takes years, architects must aim at the technology that will exist when the product ships, not the technology available when the project starts — the textbook compares them to a skeet shooter who aims ahead of the target.
+ *Use abstraction to simplify design.* Represent a system at several levels, with each higher level hiding lower-level detail. Abstraction makes both hardware and software designers productive; the instruction set architecture is the prime example (§1.3).
+ *Make the common case fast.* Optimizing the frequent case improves performance more than optimizing the rare one, and the common case is often simpler and therefore easier to speed up. The catch is that you must first *measure* to know what is common — which is why benchmarks (§1.9) matter. Immediate operands in MIPS (Chapter 2) are a small example.
+ *Performance via parallelism.* Get more work done by performing operations simultaneously. The book later distinguishes data-level, instruction-level, and thread-level parallelism.
+ *Performance via pipelining.* A particular pattern of parallelism in which work flows through stages, like a bucket brigade carrying water to a fire. Pipelining raises throughput by overlapping instructions (Chapter 4).
+ *Performance via prediction.* It can be faster on average to guess and start working than to wait for certainty, provided the prediction is usually right and recovery from a wrong guess is cheap. Branch prediction and speculation (Chapter 4) are the main examples.
+ *Hierarchy of memories.* Memory should be fast, large, and cheap, which no single technology delivers. Put the fastest, smallest, most expensive-per-bit memory at the top of a hierarchy and the slowest, largest, cheapest at the bottom; caches then give the illusion of memory nearly as fast as the top and nearly as big and cheap as the bottom (Chapter 5).
+ *Dependability via redundancy.* Any physical device can fail, so systems include redundant components that detect failures and take over — the textbook's icon is the dual rear tires on a tractor-trailer.

#keypoint[
  The "concept" questions in past finals (e.g., Final 2014 Q1, Final 2017 Q4) essentially ask you to recognise one of these ideas inside a small C program or design, name it, describe the mechanism, and say which term of the performance equation it improves.
]

#source-note[Source: §1.2, pp. 11–13.]

// =============================================================================
== 1.3 Below Your Program

A modern application such as a word processor or database may contain millions of lines of code and rely on sophisticated libraries, yet the hardware can execute only extremely simple low-level instructions. Several layers of software interpret or translate high-level operations into those simple instructions — an example of the great idea of abstraction. Figure 1 shows the translation ladder and where the instruction set architecture sits.

#diagram(caption: [The translation ladder from a C program to hardware (after the textbook's Figure 1.4), and the instruction set architecture (ISA) as the interface between software and hardware.])[
  #grid(
    columns: (1.25fr, 1fr),
    column-gutter: 12pt,
    row-gutter: 4.5pt,
    align: left + horizon,
    dbox("High-level language program (C)", [`swap(int v[], int k) { int t = v[k]; v[k] = v[k+1]; v[k+1] = t; }`]),
    [#dcap[Application software: portable, close to the problem domain]],
    grid.cell(align: center)[#text(fill: g-rust, size: 9pt)[↓] #text(size: 7pt, fill: g-rust)[compiler]],
    [#dcap[Translates high-level statements into assembly language]],
    dbox("Assembly language program (MIPS)", [`swap: multi $2, $5, 4` \ `add $2, $4, $2` \ `lw $15, 0($2)` \ `lw $16, 4($2)` \ `sw $16, 0($2)` \ `sw $15, 4($2)` \ `jr $31`], sc: g-green, fill: g-green-soft),
    [#dcap[Symbolic representation: one line per machine instruction]],
    grid.cell(align: center)[#text(fill: g-rust, size: 9pt)[↓] #text(size: 7pt, fill: g-rust)[assembler]],
    [#dcap[Translates symbolic instructions into binary numbers]],
    dbox("Binary machine language program", [MIPS instruction words, e.g. `0000000010100010...` — the bit patterns the hardware obeys]),
    [#dcap[What the programmer and compiler must know is the ISA]],
    grid.cell(colspan: 2)[
      #block(width: 100%, stroke: (dash: "dashed", paint: g-accent, thickness: 0.8pt), inset: 5pt, radius: 2pt)[
        #text(font: "DejaVu Sans", size: 7pt, weight: "bold", fill: g-accent)[INSTRUCTION SET ARCHITECTURE (ISA) — THE HARDWARE/SOFTWARE INTERFACE] \
        #text(size: 8.2pt)[Everything needed to make binary machine code work: the instruction set, registers, memory access, I/O, and calling conventions. Together with the operating-system interface this forms the ABI.]
      ]
    ],
    grid.cell(colspan: 2)[
      #dbox("Hardware implementation", [Datapath + control built from transistors. Many implementations of different cost, clock rate, and CPI can obey the same ISA and run identical software.], sc: g-rust, fill: g-warm)
    ],
  )
]

=== System software and application software

System software provides services that are commonly useful: operating systems, compilers, loaders, and assemblers. Two types are central to every computer today:

- The *operating system* interfaces between a user's program and the hardware. It handles basic input/output, allocates storage and memory, and provides protected sharing of the computer among multiple applications running simultaneously. Examples given in the text: Linux, iOS, and Windows.
- The *compiler* translates a program written in a high-level language (C, C++, Java, Visual Basic) into assembly language statements that the hardware can execute. Because modern languages are sophisticated and hardware instructions are simple, this translation is complex; later chapters (and Appendix A) open up the process.

=== From high-level language to the language of hardware

To speak to electronic hardware you send electrical signals; the easiest distinction for a computer is on versus off, so its alphabet is 0 and 1. Each digit is a *binary digit*, or *bit*, and an *instruction* — a command the hardware understands and obeys — is a collection of bits. The book's illustrative 16-bit pattern `1000110010100000` tells one computer to add two numbers (real MIPS instructions are 32 bits; Chapter 2 explains the encoding).

Early programmers wrote binary directly, which was tedious. They invented symbolic notation — *assembly language* — and programs to translate it: an *assembler* turns a symbolic instruction such as `add A,B` into the binary *machine language* pattern `1000110010100000`. Because assembly still forces one line per machine instruction, a *compiler* was added above it to translate a high-level expression such as `A+B` into `add A,B`; some compilers emit binary directly.

High-level languages give three advantages:

- *Natural notation.* Programs look like text and algebra rather than tables of cryptic symbols, and languages can be designed for a domain: Fortran for scientific computation, Cobol for business data processing, Lisp for symbol manipulation, plus narrower domain-specific languages.
- *Programmer productivity.* It takes less time to develop a program when fewer lines express an idea; conciseness is a clear advantage over assembly.
- *Portability.* The same high-level program can be recompiled for different computers, because compilers and assemblers can target any machine's instruction set. Today little programming is done in assembly language.

=== The instruction set architecture and the ABI

#definition(title: "Instruction set architecture (ISA)")[
  The *abstract interface between the hardware and the lowest-level software*. It includes everything programmers need to know to make a binary machine-language program work correctly — instructions, registers, memory access, I/O, and so on — and is also called simply the *architecture* of a computer. An *implementation* is hardware that obeys the architecture abstraction.
]

An ISA lets designers discuss *function* independently of the hardware that performs it, like the functions of a digital clock versus its quartz crystal and LED display. Keeping the ISA constant means many implementations of varying cost and performance run identical software — a crucial economic fact. The *application binary interface* (ABI) is the user-visible portion of the instruction set plus the operating-system interfaces application programmers use; it defines binary portability across computers. Examples of instruction sets: x86, MIPS, ARM, SPARC, PowerPC.

#keypoint[
  The compiler targets the *ISA*, and the hardware *implements* the ISA. The three code levels — high-level language, assembly, and binary machine code — are three levels of abstraction over the same computation.
]

#exam-note[
  The C → MIPS → machine-code ladder in Figure 1 is exactly what later finals test directly (Final 2014 Q2–Q3, 2016 Q3, 2017 Q2–Q3, Midterm 2026 Part 1 Q1–Q3): write MIPS, then encode fields (opcode, registers, immediate) into decimal/binary. Chapter 1 gives you the vocabulary (assembler, ISA, machine language); Chapter 2 gives the encoding rules.
]

#source-note[Source: §1.3, pp. 13–16.]
// =============================================================================
== 1.4 Under the Covers

Whatever the technology, hardware in a computer performs four basic functions: *inputting* data, *outputting* data, *processing* data, and *storing* data. The textbook's first Big Picture statement is that every computer, past or present, is built from the same *five classic components*: input, output, memory, datapath, and control, with the last two often combined and called the *processor* (CPU). Figure 2 shows the standard organization; it is independent of hardware technology.

#diagram(caption: [The five classic components of a computer and their connections (after the textbook's Figure 1.5). The processor fetches instructions and data from memory; input writes data to memory; output reads data from memory; control sends the signals that operate the datapath, memory, input, and output.])[
  #grid(
    columns: (1fr, auto, 1.55fr, auto, 1fr),
    column-gutter: 4pt,
    row-gutter: 5pt,
    align: center + horizon,
    grid.cell(colspan: 5)[
      #block(width: 82%, inset: 5pt, radius: 2pt, stroke: 0.8pt + g-accent, fill: g-accent-soft)[
        #text(font: "DejaVu Sans", size: 7.6pt, weight: "bold", fill: g-accent)[PROCESSOR (CPU)] \
        #v(1pt)
        #grid(
          columns: (1fr, 1fr),
          column-gutter: 8pt,
          dbox("Datapath", [performs arithmetic and logic operations — the "brawn"], fill: white, sc: g-accent),
          dbox("Control", [commands datapath, memory, input, output — the "brain"], fill: white, sc: g-accent),
        )
      ]
    ],
    grid.cell(colspan: 5)[
      #text(size: 7.5pt, fill: g-accent)[↕ instructions and data]
    ],
    dbox("Input", [keyboard, microphone, camera, network], sc: g-green, fill: g-green-soft),
    [#text(size: 15pt, fill: g-accent)[→]],
    dbox("Memory", [DRAM main memory + SRAM cache + secondary storage], sc: g-accent, fill: g-accent-soft),
    [#text(size: 15pt, fill: g-accent)[→]],
    dbox("Output", [display, speaker, printer, network], sc: g-green, fill: g-green-soft),
    grid.cell(colspan: 5)[
      #dcap[Input feeds the computer; output conveys results to the user or another computer; some devices (e.g., wireless networks) do both.]
    ],
  )
]

The *processor* is the active part: it follows a program's instructions, adding and testing numbers and signalling I/O devices. Its *datapath* performs arithmetic, and its *control* tells datapath, memory, and I/O what to do. *Input devices* feed the computer (microphone, keyboard, camera); *output devices* convey results (display, speaker); some, such as wireless networks, do both.

=== Through the looking glass: displays and I/O

The graphics display is the textbook's showcase I/O device. Most PMDs use *liquid crystal displays* (LCDs): rod-shaped molecules in a liquid form a twisting helix that bends light; current straightens the rods so light is no longer bent, and between polarizing screens at 90 degrees a pixel is either transmissive or dark. Most LCDs use an *active matrix* with a transistor switch at every pixel (three per colour pixel with a red-green-blue mask). The image is a matrix of picture elements (*pixels*); its bit representation is a *bit map*; the hardware stores it in a *frame buffer* that is read out at the refresh rate. A typical tablet screen in the book ranges from 1024 × 768 to 2048 × 1536, and colour uses 8 bits each for red, green, and blue — 24 bits per pixel. Touchscreens usually use *capacitive sensing*: a finger, a conductor, distorts the screen's electrostatic field and changes capacitance, supporting multi-touch gestures.

*Opening the box.* The textbook tears down an Apple iPad 2: a capacitive multitouch LCD, cameras, microphone, speakers, accelerometer, gyroscope, Wi-Fi, and Bluetooth (I/O dominates); an Apple A5 package with two ARM cores at 1 GHz plus a GPU and two 2-gibibit chips giving 512 MiB of DRAM; and a separate 32 GB flash chip for nonvolatile storage — every component except a traditional disk.

=== Memory: volatile, nonvolatile, and the hierarchy

#definition(title: "Volatile vs. nonvolatile memory")[
  *Volatile memory* (DRAM, SRAM) retains data only while receiving power. *Nonvolatile memory* (flash, magnetic disk) keeps data without power and is used to store programs and data between runs. *Main memory* (primary memory) holds programs while they run and the data they need — today built from DRAM. *Secondary memory* is the nonvolatile layer below it — flash in PMDs, magnetic disks in servers.
]

Computer memory is built from DRAM chips. The "RAM" in *dynamic random-access memory* means access time is basically the same no matter which portion is read (unlike sequential memories such as magnetic tape). Inside the processor sits *cache memory*, a small fast buffer for DRAM built from *static random-access memory* (SRAM), which is faster but less dense and therefore more expensive than DRAM. Flash is slower than DRAM but cheaper and nonvolatile; it costs more per bit than magnetic disks but is smaller, more rugged, and more power-efficient, making it the standard secondary memory for PMDs. Its drawback is wear: bits wear out after 100,000 to 1,000,000 writes, so file systems track writes and spread popular data around. Figure 3 and Table 3 summarise the hierarchy (2012 textbook figures).

#diagram(caption: [The memory hierarchy. Moving down, capacity grows, cost per bit falls, and access time lengthens. Access times and costs are the textbook's 2012 order-of-magnitude values (§1.4).])[
  #grid(
    columns: (1.05fr, 1.65fr, 1.25fr),
    column-gutter: 8pt,
    row-gutter: 3.5pt,
    align: (right + horizon, center + horizon, left + horizon),
    dcap[Top: smallest, fastest, costliest per bit],
    [#align(center)[#block(width: 34%, inset: 4pt, radius: 2pt, stroke: 0.75pt + g-accent, fill: g-accent-soft)[#text(size: 8pt)[*Cache (SRAM)*]]]],
    dcap[Faster, less dense, more expensive than DRAM],
    dcap[↓],
    [#align(center)[#block(width: 54%, inset: 4pt, radius: 2pt, stroke: 0.75pt + g-accent, fill: rgb("#dce7f2"))[#text(size: 8pt)[*Main memory (DRAM)* — running programs + data]]]],
    dcap[~50 ns; \$5–\$10 per GB (2012); volatile],
    dcap[↓],
    [#align(center)[#block(width: 74%, inset: 4pt, radius: 2pt, stroke: 0.75pt + g-green, fill: g-green-soft)[#text(size: 8pt)[*Flash* — secondary memory in PMDs]]]],
    dcap[5–50 μs; \$0.75–\$1.00 per GB; nonvolatile],
    dcap[Bottom: largest, slowest, cheapest per bit],
    [#align(center)[#block(width: 94%, inset: 4pt, radius: 2pt, stroke: 0.75pt + g-rust, fill: g-warm)[#text(size: 8pt)[*Magnetic disk* — secondary memory in servers]]]],
    dcap[5–20 ms; \$0.05–\$0.10 per GB; nonvolatile],
  )
]

#figure(
  kind: "table",
  supplement: [Table],
  caption: [Memory technologies compared (textbook margin definitions and §1.4).],
  [#data-table(
    columns: (1.05fr, 0.75fr, 1.1fr, 1.15fr, 1.95fr),
    header: ("Technology", "Volatile?", "Access time", "2012 cost / GB", "Role and notes"),
    rows: (
      ([*SRAM*], [Yes], [Faster than DRAM (used for cache)], [More expensive, less dense], [Cache buffer between processor and DRAM; small and fast]),
      ([*DRAM*], [Yes], [~50 ns], [\$5–\$10], [Main memory: holds running programs and their data; random access]),
      ([*Flash*], [No], [5–50 μs], [\$0.75–\$1.00], [PMD secondary storage; slower/cheaper than DRAM, costlier per bit than disk; wears out after 100k–1M writes]),
      ([*Magnetic disk*], [No], [5–20 ms], [\$0.05–\$0.10], [Server secondary storage; rotating platters, mechanical delays]),
    ),
  )],
)

#example(title: "Frame-buffer size and transmission time (Exercise 1.4)")[
  A color display uses 8 bits for each primary color (red, green, blue) per pixel and has a resolution of 1280 × 1024.
  #let dummy = none
  * (a) Minimum frame-buffer size in bytes.* Each pixel needs $3 times 8 = 24$ bits $= 3$ bytes. Total $= 1280 times 1024 times 3 = 3,932,160$ bytes, i.e. about $3.75 "MiB"$ (dividing by $2^20$: $3,932,160 \/ 1,048,576 = 3.75$) or $3.93 "MB"$ in decimal units.
  * (b) Time to send one frame over a 100 Mbit/s link.* The frame is $3,932,160 times 8 = 31,457,280$ bits. At $100 times 10^6$ bit/s the minimum time is $31,457,280 \/ (100 times 10^6) approx 0.3146 "s"$, ignoring protocol overhead.
]

=== Networks

Networks interconnect whole computers. They provide *communication* (fast information exchange), *resource sharing* (several computers share expensive I/O devices), and *nonlocal access* (users need not be near the computer). Ethernet, the classic local area network (LAN), runs up to a kilometre and reaches 40 Gb/s in the textbook (early Ethernet offered 10 Mb/s shared by tens of computers). Wide area networks (WANs) span continents, form the Internet backbone, use optical fibre, and are leased from telecom companies. Wireless (IEEE 802.11) offers 1 to nearly 100 Mb/s; building radios in the same low-cost CMOS technology as memories and processors made wireless cheap enough to enable the PostPC era.

#source-note[Source: §1.4, pp. 16–24; frame-buffer example adapted from Exercise 1.4, p. 55.]

// =============================================================================
== 1.5 Technologies for Building Processors and Memory

Processors and memory improve at an incredible rate because designers adopt each new electronic technology as soon as it is practical. Table 4 reproduces the textbook's Figure 1.10: relative performance per unit cost of computer technologies over time — a factor of 250 billion from vacuum tubes (1951) to ultra large-scale integrated circuits (2013).

#figure(
  kind: "table",
  supplement: [Table],
  caption: [Relative performance per unit cost of computer technologies over time (textbook Figure 1.10).],
  [#data-table(
    columns: (0.7fr, 2.2fr, 1.4fr),
    header: ("Year", "Technology used in computers", "Relative performance / unit cost"),
    rows: (
      ([1951], [Vacuum tube], [1]),
      ([1965], [Transistor], [35]),
      ([1975], [Integrated circuit (IC)], [900]),
      ([1995], [Very large-scale integrated circuit (VLSI)], [2,400,000]),
      ([2013], [Ultra large-scale integrated circuit (ULSI)], [250,000,000,000]),
    ),
  )],
)

=== Transistors, integrated circuits, and Moore's Law

A *transistor* is an on/off switch controlled by an electric signal. An *integrated circuit* (IC), or chip, combines dozens to millions of transistors on one piece of silicon; as counts grew, *very large scale integration* (VLSI) and *ULSI* (2013 generation) were added to the vocabulary. A *silicon* ingot is refined from sand; pure silicon is a *semiconductor* (does not conduct well). Chemical processing turns tiny areas into conductors (copper or aluminium wires), insulators, or switches, so a modern chip is billions of combinations of conductors, insulators, and switches in one package.

Moore's Law predicts that IC resources double every 18–24 months. DRAM capacity grew even faster for two decades: the textbook's Figure 1.11 shows capacity per chip quadrupling almost every three years (about 60% per year) for 20 years — over 16,000× since 1977 — before slowing to doubling every two to three years.

=== How a chip is manufactured

The textbook's Figure 1.12 traces the flow: a silicon ingot (8–12 in in diameter, 12–24 in long) is sliced into wafers at most 0.1 in thick; 20–40 patterning steps build transistors, wires, and insulators (one transistor layer and 2–8 metal layers); the wafer is tested and mapped, *diced* into *dies* (chips), and only good dies are bonded into packages and tested again before shipping. A microscopic flaw — a *defect* — is practically unavoidable, so designers place many independent dies per wafer and discard only the unlucky ones. The *yield* is the percentage of good dies; in the textbook's example, 20 dies yield 17 good ones, $17\/20 = 85%$ (one more packaged part fails final test).

=== Die size, yield, and cost

Cost rises quickly with die size: yield falls as area grows, and fewer dies fit on a wafer. Shrinking a die with the next-generation process (32 nm was typical in 2012) improves both. The textbook's Figure 1.13 shows a 300 mm wafer of Intel Core i7 dies: at 100% yield it holds 280 dies of 20.7 × 10.5 mm; partial edge dies are kept because they make the masks simpler.

The textbook's elaboration gives three equations that make the cost structure quantitative:

#definition(title: "Cost, dies per wafer, and yield")[
  $ "Cost per die" = "Cost per wafer" \/ ("Dies per wafer" times "Yield") $
  $ "Dies per wafer" approx "Wafer area" \/ "Die area" $
  $ "Yield" = 1 \/ (1 + "Defects per area" times "Die area" \/ 2)^2 $
  The first is a definition. The second is an approximation because it ignores the wasted area at the round wafer's border. The third is empirical: defect density and die area together determine yield, with the exponent related to the number of critical processing steps. Because yield falls roughly with the square of the defect–area product, cost is *not* linear in die area.
]

Volume also lowers cost: masks are expensive, development cost is high and largely independent of volume, and a process can be tuned to a high-volume design for better yield. (High-volume parts are not automatically less work or smaller — common wrong answers.)

#example(title: "Yield, die area, and cost per good die")[
  * (a) Yield is nonlinear in die area.* With 0.04 defects/cm², a 2 cm² die has yield $1 \/ (1 + 0.04 times 2 \/ 2)^2 = 1 \/ 1.04^2 approx 92.5%$; doubling the area to 4 cm² gives $1 \/ (1 + 0.04 times 4 \/ 2)^2 = 1 \/ 1.08^2 approx 85.7%$. Area doubles, but both yield and dies per wafer fall.
  * (b) Cost per good die.* A 300 mm wafer costing \$5,000 with 280 dies at 85% yield has $280 times 0.85 = 238$ good dies, so cost per good die $= \$5,000 \/ 238 approx \$21.01$. If a shrink raises this to 400 dies at 92% yield, cost $= \$5,000 \/ (400 times 0.92) approx \$13.59$, about 35% cheaper.
]

#keypoint[
  Shrinking transistors helps performance (shorter wires, faster switches) *and* cost (more dies per wafer, higher yield). This dual payoff is why the semiconductor industry is driven so hard by Moore's Law.
]

#source-note[Source: §1.5, pp. 24–28.]
// =============================================================================
== 1.6 Performance

Assessing performance is harder than it looks: modern software is large and intricate, hardware uses many different improvement techniques, and vendors present measurements in the most flattering light. This section builds the vocabulary and the one equation that the rest of the course — and most of the numerical questions in the exams — relies on.

=== Response time versus throughput

The textbook's airplane analogy shows why "best performance" needs a definition: among the Figure 1.14 aircraft, the Concorde is fastest for one passenger (1350 mph), the Boeing 747 has the highest passenger throughput (470 passengers × speed = 286,700 passenger·mph), and the DC-8 has the longest range (8720 miles). Each is "best" under a different metric.

For computers there are two main metrics:

- *Response time* (also called *execution time*): the time between the start and completion of a task. An individual user cares about this; PCs and PMDs are optimized for it.
- *Throughput* (also called *bandwidth*): the total amount of work done per unit time (tasks per hour). A datacenter manager cares about this; servers are optimized for it.

A faster processor improves *both* response time and throughput. Adding more processors for separate tasks (for example, handling independent web searches) improves *only* throughput: no single task finishes sooner. The two are not independent in practice, though: if demand nearly saturates throughput, requests queue, and raising throughput also shortens waiting time (response time).

We can relate performance and execution time for a computer X as

$ "Performance"_X = 1 \/ "Execution time"_X $

For two computers X and Y, "X is $n$ times faster than Y" (equivalently "X is $n$ times as fast as Y") means

$ n = "Performance"_X \/ "Performance"_Y = "Execution time"_Y \/ "Execution time"_X $

For example, if A runs a program in 10 s and B in 15 s, then A is $15\/10 = 1.5$ times as fast as B (and B is 1.5 times slower than A). Because performance and execution time are reciprocals, "improving performance" means decreasing execution time; always be explicit about which direction you mean.

=== Measuring time: elapsed time, CPU time, and the clock

*Elapsed time* (wall-clock time, response time) is the total time to complete a task, including memory access, I/O, and OS overhead — everything. *System performance* is elapsed time on an unloaded system. *CPU execution time* (CPU time) is the time the CPU spends computing for this task, excluding I/O or other programs; it splits into *user CPU time* (the program) and *system CPU time* (OS work on its behalf), and *CPU performance* refers to user CPU time. A program with 100 s wall-clock time that spends 10 s waiting for disk has 100 s response time but only about 90 s of CPU time.

Almost all computers use a constant-rate clock. One *clock cycle* (clock period, $T$) — e.g., 250 ps $= 250 times 10^(-12) "s"$ — is the time for one complete cycle, and the *clock rate* (frequency, $f$) is its inverse — e.g., 4 GHz $= 4 times 10^9$ cycles per second. Thus

$ "CPU time" = "CPU clock cycles" times "Clock cycle time" = "CPU clock cycles" \/ "Clock rate" $

so a hardware designer can improve CPU time either by reducing the number of clock cycles a program needs or by shortening the clock cycle. The two often conflict: techniques that reduce cycle counts (deeper pipelines, more complex instructions) frequently lengthen the clock cycle, which is why performance must be evaluated as a product.

#example(title: "Improving performance by choosing a clock rate (textbook p. 34)")[
  Our favourite program runs in 10 s on computer A, which has a 2 GHz clock. We want to build computer B that runs the same program in 6 s. The designer can raise the clock rate substantially, but the resulting design needs *1.2 times as many clock cycles* as A for this program. What clock rate should B target?

  Find A's cycle count from $"CPU time" = "cycles" \/ "clock rate"$:
  $ "Cycles"_A = 10 "s" times 2 times 10^9 "cycles/s" = 20 times 10^9 "cycles". $
  B executes $1.2 times 20 times 10^9 = 24 times 10^9$ cycles and must finish in 6 s:
  $ "Clock rate"_B = (24 times 10^9 "cycles") \/ (6 "s") = 4 times 10^9 "Hz" = 4 "GHz". $
  B must run at *twice* A's clock rate. Notice that B executes 20% *more* cycles yet finishes 40% sooner — the clock gain outweighs the cycle-count penalty.
]

=== Instruction count, CPI, and the classic CPU performance equation

Execution time must also depend on how many instructions the program executes. The number of clock cycles is

$ "CPU clock cycles" = "Instructions for a program" times "Average clock cycles per instruction" $

The *clock cycles per instruction* (*CPI*) is the average number of clock cycles each instruction takes to execute. Instructions differ — multiplication takes longer than addition, floating-point operations longer than integer ones, accessing memory longer than accessing a register — so CPI is an average over the executed *instruction mix*. If instructions fall into classes with CPIs $"CPI"_i$ and counts $C_i$, then

$ "CPU clock cycles" = sum_i ("CPI"_i times C_i), quad "Average CPI" = ("CPU clock cycles") \/ "Instruction count" = sum_i "CPI"_i times C_i \/ I $

where $I = sum_i C_i$ is the *instruction count* (the number of instructions actually executed — the *dynamic* count; the *static* count is just how many instructions appear in the program text, and loops/branches make the two very different). CPI provides a useful way to compare two implementations of the *same* instruction set, because the instruction count of a given program is then the same, while CPI reflects the microarchitecture and memory system.

Substituting the cycle equation into the CPU-time equation gives the *classic CPU performance equation*:

$ "CPU time" = "Instruction count" times "CPI" times "Clock cycle time" = ("Instruction count" times "CPI") \/ "Clock rate" $

Each factor has its own units (Table 5) and is moved by different hardware and software components (Table 6). The Big Picture form of the equation is

$ "Seconds" \/ "Program" = "Instructions" \/ "Program" times "Clock cycles" \/ "Instruction" times "Seconds" \/ "Clock cycle" $

The units cancel to seconds per program. *Only the product — execution time — is a complete and reliable measure of performance.* A change that lowers instruction count may raise CPI or lower the clock rate, so optimising one factor alone can be misleading (this is the pitfall examined in §1.10).

#figure(
  kind: "table",
  supplement: [Table],
  caption: [Components of performance and their units (textbook Figure 1.15).],
  [#data-table(
    columns: (1.7fr, 2.4fr),
    header: ("Component of performance", "Units of measure"),
    rows: (
      ([CPU execution time for a program], [Seconds for the program]),
      ([Instruction count], [Instructions executed for the program]),
      ([Clock cycles per instruction (CPI)], [Average number of clock cycles per instruction]),
      ([Clock cycle time], [Seconds per clock cycle]),
    ),
  )],
)

#figure(
  kind: "table",
  supplement: [Table],
  caption: [What each hardware/software component affects in the performance equation (§1.6).],
  [#data-table(
    columns: (1.05fr, 1.25fr, 2.5fr),
    header: ("Component", "Affects", "How"),
    rows: (
      ([Algorithm], [Instruction count, possibly CPI], [Sets the number of source-level operations and hence instructions; using more divides or slower operations raises CPI.]),
      ([Programming language], [Instruction count, CPI], [Statements translate into processor instructions; language features matter (e.g., heavy data abstraction such as Java requires indirect calls that use higher-CPI instructions).]),
      ([Compiler], [Instruction count, CPI], [Determines the translation of source statements into instructions; can be complex and affect CPI in non-obvious ways.]),
      ([Instruction set architecture], [Instruction count, CPI, clock rate], [Affects the instructions needed for a function, the cycles each costs, and the feasible clock rate of the processor.]),
    ),
  )],
)

#example(title: "Using the performance equation (textbook pp. 35–36)")[
  Two implementations of the same ISA run the same program, so they execute the same number of instructions; call it $I$. Computer A has clock cycle time 250 ps and CPI 2.0; computer B has clock cycle time 500 ps and CPI 1.2. Which is faster, and by how much?
  $ "CPU time"_A = I times 2.0 times 250 "ps" = 500 I "ps" $
  $ "CPU time"_B = I times 1.2 times 500 "ps" = 600 I "ps" $
  $ "Performance"_A \/ "Performance"_B = "Execution time"_B \/ "Execution time"_A = 600 I "ps" \/ 500 I "ps" = 1.2 $
  Computer A is *1.2 times as fast as* B. B has the lower CPI (1.2 vs 2.0) but its clock is twice as slow, so A wins.
]

The factors are not equally easy to measure: CPU time is measured by running the program, clock cycle time comes from the documentation, and instruction count from profilers, simulators, or hardware counters (given clock rate and CPU time, only one of instruction count or CPI is needed). Instruction count depends on the *architecture* (and program/compiler) but not on implementation details, whereas CPI depends on the processor and memory system as well as the instruction mix. That is why CPI — and therefore MIPS — varies from program to program on the same computer.

Two elaborations: CPI can be below 1.0, since some processors execute multiple instructions per clock, so designers sometimes use *IPC* (instructions per clock; IPC 2 = CPI 0.5). And clock period is not always fixed: Intel's *Turbo mode* raises the Core i7 clock by about 10% until the chip gets too warm, so use the average clock rate in calculations.

=== Comparing code segments and compiler changes

#example(title: "Comparing two code sequences (textbook p. 37)")[
  A compiler writer is choosing between two code sequences for one high-level statement. The hardware has three instruction classes with CPI 1 (class A), 2 (class B), and 3 (class C).

  #data-table(
    columns: (1.1fr, 1fr, 1fr, 1fr),
    header: ("Code sequence", "Class A count", "Class B count", "Class C count"),
    rows: (("1", "2", "1", "2"), ("2", "4", "1", "1")),
  )

  Sequence 1 executes $2 + 1 + 2 = 5$ instructions; sequence 2 executes $4 + 1 + 1 = 6$. Cycle counts use $"cycles" = sum ("CPI"_i times C_i)$:
  $ "Cycles"_1 = (2 times 1) + (1 times 2) + (2 times 3) = 2 + 2 + 6 = 10, quad "CPI"_1 = 10 \/ 5 = 2.0 $
  $ "Cycles"_2 = (4 times 1) + (1 times 2) + (1 times 3) = 4 + 2 + 3 = 9, quad "CPI"_2 = 9 \/ 6 = 1.5 $
  *Sequence 2 is faster* (9 vs 10 cycles on the same clock) even though it executes one *extra* instruction, because its average CPI is lower. Never judge code by instruction count alone.
]

#example(title: "A new compiler: fewer instructions, higher CPI (textbook Check Yourself, p. 40)")[
  A Java application runs 15 s on a desktop processor. A new Java compiler requires only $0.6 times$ as many instructions as the old one, but increases CPI by $1.1 times$. How fast can we expect the application to run with the same processor?
  $ "CPU time"_"new" = "CPU time"_"old" times ("IC"_"new" \/ "IC"_"old") times ("CPI"_"new" \/ "CPI"_"old") = 15 times 0.6 times 1.1 = 9.9 "s". $
  The expected runtime is *9.9 s* (speedup $15\/9.9 approx 1.52 times$). The CPI increase multiplies time (it sits in the numerator); dividing by 1.1 (giving the tempting wrong answer 8.2 s) confuses a cost with a benefit.
]

#pitfall[
  "40% fewer instructions" does *not* mean "40% less time" unless clock rate *and CPI* stay unchanged. Removing instructions changes the instruction mix, so the average CPI usually changes too — the point of the Midterm 2026 puzzle below.
]

#exam-note[
  *Formula completion (Final 2013 Q3, 15 marks).* The paper supplies symbols with units: $E_c$ = execution time in cycles/program, $E_s$ = execution time in s/program, $P_s$ = performance rate in instructions/s, $"CT"$ = cycle time (s/cycle), $"CR"$ = clock rate (cycles/s), $I$ = instructions/program, $"CPI"$ = average cycles per instruction. The three blanks are:
  #data-table(
    columns: (1.6fr, 1.2fr, 1.9fr),
    header: ("Given line", "Answer", "Why (units)"),
    rows: (
      ([$E_s = "____" times "CPI" times "CT"$], [$E_s = I times "CPI" times "CT"$], [$(I\/"prog") times ("cyc"\/I) times ("s"\/"cyc") = "s"\/"prog"$]),
      ([$"____" = I times "CPI"$], [$E_c = I times "CPI"$], [$(I\/"prog") times ("cyc"\/I) = "cycles"\/"prog"$]),
      ([$P_s = "____" times "CR"$], [$P_s = (1\/"CPI") times "CR"$], [$(I\/"cyc") times ("cyc"\/"s") = "instr"\/"s"$; also $P_s = I\/E_s = 1\/("CPI" times "CT")$]),
    ),
  )
  Work by dimensional analysis: multiply the units of the candidates and keep only combinations that produce the unit on the left. Note $E_s = E_c times "CT" = E_c \/ "CR"$.
]

=== Exam-style processor comparison (Final 2017 Q3 = Exercise 1.5, p. 55)

#example(title: "Three processors P1, P2, P3 (Final 2017 Q3; textbook Exercise 1.5)")[
  P1 has clock rate 3 GHz and average CPI 1.5; P2 has 2.5 GHz and CPI 1.0; P3 has 4 GHz and CPI 2.2. All execute the same instruction set.

  * (a) Instructions per second* $= "clock rate" \/ "CPI"$ (this is the rate form of the performance equation, ignoring units of 1):
  #data-table(
    columns: (0.7fr, 1.1fr, 0.8fr, 1.3fr, 1.0fr),
    header: ("CPU", "Clock rate", "CPI", [$"Instr/s" = f \/ "CPI"$], "Rank"),
    rows: (
      ([P1], [3 GHz], [1.5], [$2.0 times 10^9$], [middle]),
      ([P2], [2.5 GHz], [1.0], [$2.5 times 10^9$], [*fastest*]),
      ([P3], [4 GHz], [2.2], [$1.818 times 10^9$], [*slowest*]),
    ),
  )
  P2 has the highest instruction rate and P3 the lowest, even though P3 has the highest clock rate: CPI matters.

  * (b) Each executes a program in 10 s.* Cycles $= "rate" times "time"$; instructions $= "cycles" \/ "CPI"$:
  #data-table(
    columns: (0.7fr, 1.5fr, 1.7fr),
    header: ("CPU", "Cycles in 10 s", "Instructions in 10 s"),
    rows: (
      ([P1], [$3 times 10^9 times 10 = 30 times 10^9$], [$30 times 10^9 \/ 1.5 = 20 times 10^9$]),
      ([P2], [$2.5 times 10^9 times 10 = 25 times 10^9$], [$25 times 10^9 \/ 1.0 = 25 times 10^9$]),
      ([P3], [$4 times 10^9 times 10 = 40 times 10^9$], [$40 times 10^9 \/ 2.2 approx 18.18 times 10^9$]),
    ),
  )

  * (c) Reduce execution time by 30% while CPI increases 20%.* New time $= 0.7 T$, new CPI $= 1.2 times "CPI"$, same instruction count, so
  $ "Clock rate"_"new" = (I times 1.2 times "CPI") \/ (0.7 T) = (1.2 \/ 0.7) times "Clock rate"_"old" = 12\/7 times "Clock rate"_"old". $
  Hence P1: $3 times 12\/7 = 5.14 "GHz"$; P2: $2.5 times 12\/7 = 4.29 "GHz"$; P3: $4 times 12\/7 = 6.86 "GHz"$. (Equivalently, divide the old time by 0.7 and multiply cycles by 1.2.)
]

#example(title: "Midterm 2026 Part 1, Q4 — the 20 s → 16.8 s puzzle")[
  *Question.* A program runs in 20 s. Rewriting or recompiling it reduces the number of machine instructions by 40%, yet on the same computer it now executes in 16.8 s. Explain how that happened.

  *Solution.* "Same computer" means the clock rate is essentially unchanged, so $"CPU time" prop "instruction count" times "CPI"$. The new instruction count is $0.6 I$; the runtime ratio is
  $ 16.8 \/ 20 = 0.84 = 0.6 times ("CPI"_"new" \/ "CPI"_"old") quad ==> quad ("CPI"_"new" \/ "CPI"_"old") = 0.84 \/ 0.6 = 1.4. $
  The average CPI increased by *40%*. If CPI had stayed constant, the time would have fallen to $20 times 0.6 = 12 "s"$ (speedup $1.67 times$); instead the code executes 40% fewer instructions, each taking 40% more cycles on average, so the net speedup is only $20\/16.8 approx 1.19 times$ (19% faster).
  *Why can CPI rise?* The rewrite selected fewer but slower instructions (for example, more memory accesses, complex addressing, or multi-cycle operations), or the new instruction mix hits the memory system / pipeline less favourably (more stall cycles per instruction). The lesson is exactly the classic equation: optimise the *product* $"IC" times "CPI"$, not instruction count alone.
]

#exam-note[
  Two related exam patterns: (1) *2017 Q3* is Exercise 1.5 almost verbatim — memorise $"instructions/s" = f\/"CPI"$ and that reducing time by 30% with +20% CPI multiplies the required clock rate by $1.2\/0.7$; (2) *Midterm 2026 Part 1 Q4* is the ratio trick: split the time ratio into the instruction-count ratio and the CPI ratio, then solve for the unknown. Whenever a question says "fewer instructions but not proportionally less time", suspect a CPI change.
]

=== Supplementary: Amdahl's law and parallel speedup

The textbook introduces the general form of *Amdahl's Law* in §1.10 (pp. 49–50) and defers the parallel-processor version to Chapter 6, but the professor's finals repeatedly ask for parallel speedup in Chapter 1 form (Final 2009 Q1, Final 2013 Q1–Q2). The box below extends §1.6 for that purpose.

#block(width: 100%, breakable: true, inset: (x: 12pt, y: 9pt), radius: 2pt, fill: g-warm, stroke: (left: 2.4pt + g-rust))[
  #lbl("Supplementary (beyond §1.6) · Amdahl's law and parallel speedup", color: g-rust)
  #v(0.2em)
  Suppose a fraction $f$ of a program's execution time can be improved by a factor $n$ (for parallel execution, $n = p$, the number of processors), while the remaining fraction $1 - f$ is unchanged (serial). With perfect speedup of the improved part,
  $ S = ("Execution time"_"old") \/ ("Execution time"_"new") = 1 \/ ((1 - f) + f \/ n) $
  $ "Execution time"_"new" = "Execution time"_"old" times ((1 - f) + f \/ n) $
  As $n -> infinity$ the improved part's time vanishes, so the *maximum possible speedup* is
  $ S_max = 1 \/ (1 - f). $
  Doubling processors beyond a point barely changes $S$: once $f\/p$ is tiny compared with $1 - f$, the serial fraction dominates. "Percent speedup" is $(S - 1) times 100%$; the corresponding reduction in execution time is $(1 - 1\/S) times 100%$, which can never exceed $f times 100%$. Always state both the speedup factor and its ceiling when a question says "justify".
]

#example(title: "Final 2009 Q1 — Blue Gene, 1024 processors, 40% parallel")[
  *Question.* A program takes 5 hours on a regular computer; 40% of the program code is parallelizable. What is the maximum percentage of speedup possible on an IBM Blue Gene with 1024 processors? Justify.

  Here $f = 0.4$ and $p = 1024$, so $1 - f = 0.6$ and
  $ S(1024) = 1 \/ (0.6 + 0.4 \/ 1024) = 1 \/ 0.6003906 approx 1.6656. $
  The program is about *1.67 times as fast* — a speedup of about *66.6%* — and its runtime falls from 5 h to $5 \/ 1.6656 approx 3.00$ hours. Equivalently, execution time is reduced by about 40%, because even with infinitely many processors the serial 60% of the work cannot go faster than $0.6 times 5 = 3$ hours. *Justification:* the ceiling is $1\/(1-f) = 1\/0.6 approx 1.667 times$; with 1024 processors the parallel part contributes only $0.4\/1024 approx 0.00039$ to the denominator, so the result is already within 0.07% of the ceiling. (If "percentage speedup" is read as percent time saved, report 40% = the parallel fraction; reporting the speedup factor 1.67× alongside it removes the ambiguity.)
]

#example(title: "Final 2013 Q1 (a–c) and Q2 — limits, extra processors, and a pricey FP unit")[
  *Q1.* A programmer parallelizes 40% of the code; the program runs on a Blue Gene with 2048 processors.
  #data-table(
    columns: (1.5fr, 1.5fr, 1.4fr, 1.4fr),
    header: ("Case", "Formula", "Speedup $S$", "Ceiling $1\/(1-f)$"),
    rows: (
      ([(a) $f = 0.4$, $p = 2048$], [$1 \/ (0.6 + 0.4\/2048)$], [$1.66612 times$], [$1.66667 times$]),
      ([(b) $f = 0.4$, $p = 4096$], [$1 \/ (0.6 + 0.4\/4096)$], [$1.66640 times$], [$1.66667 times$]),
      ([(c) $f = 0.6$, $p = 2048$], [$1 \/ (0.4 + 0.6\/2048)$], [$2.49817 times$], [$2.5 times$]),
    ),
  )
  (a) The limit of the speedup for $f = 0.4$ is $1\/0.6 = 1.667 times$; with 2048 processors the program is already at $1.6661 times$. (b) Adding a rack to reach 4096 processors changes the speedup only from $1.66612$ to $1.66640$ — a gain of about 0.02%, because the serial 60% dominates. (c) Returning to 2048 processors but parallelizing 60% raises the speedup to $2.498 times$, close to its $2.5 times$ ceiling: improving $f$ is far more valuable than adding processors.

  *Q2.* 90% of your computer work is floating-point arithmetic. A company offers to make floating-point operations 1000 times faster for a machine costing 100 times as much. Do you agree?
  $ S = 1 \/ ((1 - 0.9) + 0.9 \/ 1000) = 1 \/ (0.1 + 0.0009) = 1 \/ 0.1009 approx 9.91 times. $
  No. Even with *infinitely* fast floating point the ceiling is $1\/0.1 = 10 times$, and the actual speedup is below 10×, while the price rises 100×. The 10% non-floating-point work (I/O, integer code, OS) becomes the bottleneck; the price/performance ratio gets roughly ten times worse.
]

#exam-note[
  Amdahl questions reward *showing the formula with the serial term visible*. Write $S = 1\/((1-f) + f\/p)$ (or $T_"new" = T_"old"((1-f)+f\/p)$), substitute the numbers, simplify the denominator, and finish with the limit $1\/(1-f)$. The three classic traps are: writing $S = p$; using $f$ where $1-f$ belongs; and ignoring the price/cost part of 2013 Q2.
]

#source-note[Source: §1.6, pp. 28–40; relative-performance example p. 31; clock-rate example pp. 34–35; performance-equation example pp. 35–36; code-sequence example p. 37; compiler example p. 40; Exercise 1.5 p. 55; Amdahl material from §1.10, pp. 49–50.]
// =============================================================================
== 1.7 The Power Wall

For three decades, clock rate and power consumption of microprocessors grew rapidly together and then flattened out (textbook Figure 1.16 plots Intel x86 generations from the 80286 in 1982 to the Core i5 Ivy Bridge in 2012). They grew together because they are correlated, and they flattened because computer designers ran into the practical power limit for cooling commodity microprocessors. That limit — the *power wall* — is the reason the industry turned to multicore processors (§1.8).

=== Energy, power, and CMOS

Power is a rate: $1 "watt" = 1 "joule/second"$. In the PostPC era the critical resource is *energy*, because battery life can trump performance in a PMD; in warehouse-scale computers, powering and cooling 100,000 servers is a dominant cost. Just as seconds are a safer performance measure than MIPS (§1.10), joules are a better energy measure than watts.

The dominant integrated-circuit technology is *CMOS* (complementary metal-oxide semiconductor). Its primary energy cost is *dynamic energy*: energy consumed when transistors switch between 0 and 1. The energy depends on the capacitive load being driven and on the supply voltage:

#definition(title: "Dynamic energy and power in CMOS")[
  Energy of a logic pulse (0→1→0 or 1→0→1): $E = C V^2$. Energy of a single transition: $E_"transition" = 1\/2 C V^2$, where $C$ is the capacitive load (fanout and wire/transistor capacitance) and $V$ is the supply voltage.

  Power per transistor is energy per transition times the frequency of transitions:
  $ P = 1\/2 times C times V^2 times "Frequency switched" $
  where the switching frequency is a function of the clock rate.
]

The voltage is squared, so lowering voltage is a powerful lever: halving $V$ cuts dynamic energy to one quarter. This explains how clock rates could grow by a factor of 1000 while power grew by only about 30 over 25 years: each technology generation reduced voltage by roughly 15%, taking the supply from 5 V to 1 V in 20 years; power scales with $V^2$, and $(1\/5)^2 = 1\/25$, so $1000 times 1\/25 = 40$ — the right order of magnitude for the observed 30× power increase.

#example(title: "Relative power of a simpler, slower-clocked processor (textbook pp. 41–42)")[
  A new, simpler processor has 85% of the capacitive load of the older processor; adjustable voltage lets it reduce voltage by 15%, which also shrinks frequency by 15%. What happens to dynamic power?
  $ P_"new" \/ P_"old" = (0.85 C times (0.85 V)^2 times 0.85 f) \/ (C times V^2 times f) = 0.85 times 0.85^2 times 0.85 = 0.85^4 approx 0.522. $
  The new processor uses about *half* the power (52%) of the old one. All three factors multiply: capacitance, voltage squared, and frequency.
]

=== Leakage, cooling, and why the wall is hard

Lowering voltage further is difficult because transistors become *leaky* — like faucets that cannot be shut off completely. Static (leakage) energy flows even when a transistor is off; in server chips leakage is typically about 40% of power consumption, and adding more transistors increases leakage even if they never switch. Power is also hard to deliver (modern microprocessors use hundreds of pins just for power and ground, plus multiple metal layers for power distribution) and hard to remove as heat (server chips can burn more than 100 W; cooling chips to, say, 300 W is far too expensive for PCs, servers, and especially PMDs). Designers already add large cooling devices and turn off unused parts of the chip, but the cost of further cooling is the wall. The causal chain from here to §1.8 is short: rising clock rates and frequency-driven dynamic power meet a cooling limit, and the industry turns to multiple cores instead of a faster single core.

#source-note[Source: §1.7, pp. 40–42.]

// =============================================================================
== 1.8 The Sea Change: The Switch from Uniprocessors to Multiprocessors

The power limit forced a dramatic change in microprocessor design. The textbook's Figure 1.17 plots processor performance (SPECint, relative to a VAX-11/780) since 1978 and shows three eras:

- *Before the mid-1980s:* performance grew about *25% per year*, largely driven by technology (faster transistors).
- *Mid-1980s to 2002:* growth accelerated to about *52% per year* thanks to more advanced architectural and organisational ideas. By 2002 this compounded to performance roughly *seven times* higher than the 25% trend would have delivered.
- *Since 2002:* uniprocessor performance growth slowed sharply — the §1.8 text says from a factor of 1.5 per year to a factor of 1.2 per year, while the Figure 1.17 caption quotes about *22% per year* — because of the limits of power, the available instruction-level parallelism, and long memory latency.

Rather than continuing to push a single processor faster, as of 2006 all desktop and server companies ship microprocessors with *multiple processors per chip*. Companies call the processors *cores*, and such chips are *multicore microprocessors*; a "quadcore" has four cores. The benefit of multiple cores is often greater *throughput* rather than shorter response time for one program: a single thread still runs on one core at the (now flattened) clock rate.

For programmers this ends a long free ride: in the past, hardware, architecture, and compiler improvements doubled performance every ~18 months with no code changes; now significant response-time gains require rewriting programs for multiple processors — repeatedly, as core counts grow. Pipelining (Chapter 4) is *instruction-level parallelism* hidden behind an abstraction (the programmer sees sequential instructions); forcing programmers to see parallel hardware was long the "third rail" of architecture, yet the industry now depends on it. Explicit parallel programming is hard because:

- *It is performance programming.* The program must still be correct and useful, and now also fast; if you do not need performance, write a sequential program.
- *Load balancing.* Everyone must have roughly equal work at the same time; one straggler limits the benefit (eight reporters on one story — one slow reporter shrinks the speedup).
- *Communication and synchronisation overhead.* Reporters must coordinate, and some parts (the conclusion) wait for others; scheduling, coordinating, and waiting eat into the gain — the same serial-fraction logic as Amdahl's law, and worse with more cores.

#figure(
  kind: "table",
  supplement: [Table],
  caption: [Instruction-level parallelism versus multicore parallelism (textbook §1.8 and Lecture 02).],
  [#data-table(
    columns: (1.2fr, 1.55fr, 1.75fr),
    header: ("Aspect", "Instruction-level parallelism (ILP)", "Multicore / thread-level parallelism"),
    rows: (
      ([Who finds the parallelism], [Hardware and compiler], [Software: the programmer must expose it]),
      ([Visibility to programmer], [Mostly hidden (sequential model)], [Explicit: threads, parallel loops, shared data]),
      ([Typical mechanisms], [Pipelining, multiple issue, out-of-order execution, speculation (Ch. 4)], [Multiple cores, threads, OpenMP, synchronization (Ch. 6, §2.11)]),
      ([What it improves], [Single-program speed (throughput and latency)], [Throughput first; response time only if the program is parallelized]),
      ([Main limit], [Dependencies, diminishing returns, complexity/power], [Serial fraction (Amdahl), load balance, communication, cache coherence (§5.10)]),
    ),
  )],
)

The theme recurs throughout the book: synchronisation (§2.11), subword/data-level parallelism (§3.6), ILP (§4.10), cache coherence (§5.10), RAID (§5.11), multicore (Chapter 6), and GPUs (Appendix C). In the running matrix–vector example, OpenMP parallel loops add a further factor of 14.

#keypoint[
  Since 2006 the free lunch is over: clock rates are flat, so performance gains come from more cores. Software must expose parallelism, and the serial fraction plus coordination overhead bound the payoff.
]

#exam-note[
  Questions on locality and programming concepts (Final 2014 Q1, 2016 Q3, 2017 Q4) sit on this boundary between hardware and software. A strong answer picks a small program, names the idea from §1.2 (locality, parallelism, making the common case fast), and links it to the performance equation. A complete model answer is in Exam focus.
]

#source-note[Source: §1.8, pp. 43–46; ILP/multicore comparison also draws on Lecture 02.]

// =============================================================================
== 1.9 Real Stuff: Benchmarking the Intel Core i7

A *workload* is the set of programs a computer actually runs, with their relative frequencies. A user who runs the same programs every day could simply time them, but most buyers must rely on *benchmarks* — programs specifically chosen to measure performance and to predict how a candidate machine will handle the real workload. Benchmarks are essential to "make the common case fast": you cannot optimise the common case until you measure which case is common.

#definition(title: "Workload, benchmark, and SPECratio")[
  A *benchmark* is a program selected for comparing computer performance. SPEC (System Performance Evaluation Cooperative) is an industry-funded effort, started in 1989, that publishes standard benchmark suites; its fifth-generation suite, *SPEC CPU2006*, has 12 integer benchmarks (*CINT2006*) and 17 floating-point benchmarks (*CFP2006*). The *SPECratio* of a benchmark is
  $ "SPECratio" = "Reference time" \/ "Measured execution time" $
  so bigger numbers mean faster performance (it is the inverse of execution time). A suite's single summary number is the *geometric mean* of its SPECratios.
]

SPEC CPU2006 covers a C compiler, chess, quantum simulation, gene search, video compression, finite-element modelling, molecular dynamics, and fluid dynamics. The textbook's Figure 1.18 runs CINT2006 on a 2.66 GHz Core i7 920 (cycle time $1\/2.66 "GHz" = 0.376 "ns"$): execution time is instruction count × CPI × clock cycle time for each benchmark. CPI varies by *more than 5×* across programs on the same machine, and the geometric mean SPECratio over the 12 integer benchmarks is 25.7.

For $n$ programs with execution-time ratios $"ratio"_i$ relative to a reference computer, the geometric mean is $root(n, product_(i=1)^n "ratio"_i)$. It gives the same relative answer whichever computer is the reference — an arithmetic mean of normalised times would not — which is why SPEC uses it.

#example(title: "SPECratio and geometric mean")[
  Two benchmarks with reference times 1000 s and 500 s run in 250 s and 100 s. Their SPECratios are $1000\/250 = 4.0$ and $500\/100 = 5.0$, so the summary is $"GM" = sqrt(4.0 times 5.0) = sqrt(20) approx 4.47$. The ratio of total times ($1500\/350 approx 4.29$) and the arithmetic mean ($4.5$) are *not* the SPEC summary.
]

=== SPECpower: measuring energy efficiency

*SPECpower_ssj2008* measures a Java server workload (business operations per second, *ssj_ops*) at 0–100% load in 10% steps and reports average power at each level. The Figure 1.19 server is a dual-socket 2.66 GHz Xeon X5650 with 16 GB DRAM and a 100 GB SSD:

#figure(
  kind: "table",
  supplement: [Table],
  caption: [SPECpower_ssj2008 results on a dual-socket 2.66 GHz Xeon X5650 server (selected rows of textbook Figure 1.19).],
  [#data-table(
    columns: (1fr, 1.3fr, 1.2fr),
    header: ("Target load", "Performance (ssj_ops)", "Average power (W)"),
    rows: (
      ([100%], [865,618], [258]),
      ([50%], [436,757], [170]),
      ([10%], [86,784], [121]),
      ([0% (idle)], [0], [80]),
      ([*Overall sum*], [*4,787,166*], [*1,922*]),
    ),
  )],
)

The "overall ssj_ops per watt" metric is a ratio of sums, not an average of ratios:

$ "overall ssj_ops per watt" = (sum_(i=0)^(10) "ssj_ops"_i) \/ (sum_(i=0)^(10) "power"_i) = (4,787,166) \/ (1,922) approx 2490. $

#example(title: "Reading the SPECpower table")[
  Summing the ten active load levels gives $4,787,166$ ssj_ops; summing the eleven power readings (including 80 W idle) gives $1,922$ W, so the rating is $4,787,166 \/ 1,922 approx 2,490$ ssj_ops per watt, matching the textbook. The efficiency story: at 10% load the server delivers 10% of peak throughput ($86,784 \/ 865,618 = 10.0\%$) but draws $121\/258 approx 47\%$ of peak power — far from energy-proportional, the fallacy examined next.
]

#source-note[Source: §1.9, pp. 46–49; SPECpower formula and Figure 1.19 values, pp. 48–49.]

// =============================================================================
== 1.10 Fallacies and Pitfalls

A *fallacy* is a commonly held misconception, which the book answers with a counterexample. A *pitfall* is an easily made mistake, often a principle that is true only in a limited context and then over-generalised. The four items below are the chapter's warnings; all four reappear in exam questions in some form.

=== Pitfall: expecting proportional improvement from improving one aspect

The trap: assuming that speeding up one part of a computer by a factor $n$ speeds up the whole program by a factor $n$. The opportunity for improvement is limited by how much time the improved feature actually consumes. The textbook states the general rule as *Amdahl's Law*:

#definition(title: "Amdahl's Law (textbook §1.10)")[
  A rule stating that the performance enhancement possible with a given improvement is limited by the amount that the improved feature is used. It is a quantitative version of the law of diminishing returns. For an improvement of factor $n$ applied to a fraction $f$ of execution time:
  $ "Execution time"_"after" = ("Execution time"_"affected") \/ ("Amount of improvement") + "Execution time"_"unaffected" $
]

*Textbook example (pp. 49–50).* A program runs in 100 s, with multiply operations responsible for 80 s. How much must multiply be sped up to make the program five times faster, i.e. run in 20 s? Substituting:

$ 20 = 80 \/ n + (100 - 80) = 80 \/ n + 20 quad ==> quad 80 \/ n = 0. $

No finite $n$ works: even with infinitely fast multiplication, the remaining 20 s of non-multiply work is a floor, so the best possible speedup is $100\/20 = 5 times$ and only in the limit. Measured against finite improvements:

#data-table(
  columns: (1fr, 1.1fr, 1.2fr, 1.3fr),
  header: ("Multiply speedup $n$", "Time (s)", "Speedup $100 \/ T$", "Note"),
  rows: (
    ([1 (unchanged)], [100], [1.00×], [baseline]),
    ([2×], [60], [1.67×], [40 s saved]),
    ([4×], [40], [2.50×], [60 s saved]),
    ([10×], [28], [3.57×], [72 s saved]),
    ([∞], [20], [5.00×], [absolute ceiling]),
  ),
)

The same algebra is the supplementary parallel-speedup formula in §1.6 (with $n = p$ processors). Amdahl's Law also underpins the argument for practical limits on the number of parallel processors (Chapter 6).

=== Fallacy: computers at low utilisation use little power

Server workloads vary, but power does not fall proportionally. In Google's warehouse-scale computers, utilisation is between 10% and 50% most of the time and reaches 100% less than 1% of the time; yet even the best-configured computer in the 2012 SPECpower results still used 33% of its peak power at 10% of the load, and field systems are worse (the Xeon server in Table 9 drew 47% of peak power at 10% load). Static leakage (§1.7) is a large part of the reason. Luiz Barroso and Urs Hölzle argue that hardware should be redesigned for *energy-proportional computing* — for example, using 10% of peak power at 10% workload — which would cut datacenter electricity bills and CO₂ emissions.

=== Fallacy: performance and energy efficiency are unrelated goals

Because energy is power integrated over time, optimisations that finish faster usually save energy overall even if the optimised portion draws a little more power while active: the rest of the computer keeps consuming energy for the whole run, so reducing runtime reduces total energy. In many cases, then, designing for performance and designing for energy point in the same direction.

=== Pitfall: using a subset of the performance equation as a metric

Using only clock rate, only instruction count, or only CPI is dangerous; using two of the three is better but still easily misused. The textbook's main example is *MIPS* (million instructions per second):

$ "MIPS" = "Instruction count" \/ ("Execution time" times 10^6) = "Clock rate" \/ ("CPI" times 10^6). $

MIPS is easy to understand and faster computers usually have larger MIPS, but it has three fatal problems as a comparison metric: (1) it ignores what the instructions *do*, so it cannot compare computers with different instruction sets; (2) it varies between programs on the same computer — CPI varied by a factor of 5 in SPEC CPU2006, so MIPS does too; and (3) MIPS can move *opposite* to performance when a program executes more instructions that are each faster. MFLOPS has the same problems.

#example(title: "Higher MIPS but slower (textbook Check Yourself, p. 51)")[
  Two computers run the same program workload data: A executes 10 billion instructions at 4 GHz with CPI 1.0; B executes 8 billion instructions at 4 GHz with CPI 1.1.
  #data-table(
    columns: (0.8fr, 1.3fr, 1.3fr, 1.4fr),
    header: ("Computer", [$"MIPS" = f \/ ("CPI" times 10^6)$], [$"CPU time" = ("IC" times "CPI") \/ f$], "Result"),
    rows: (
      ([A], [$4 times 10^9 \/ (1.0 times 10^6) = 4000$], [$10 times 10^9 times 1.0 \/ (4 times 10^9) = 2.5 "s"$], [higher MIPS, slower]),
      ([B], [$4 times 10^9 \/ (1.1 times 10^6) approx 3636$], [$8 times 10^9 times 1.1 \/ (4 times 10^9) = 2.2 "s"$], [lower MIPS, faster]),
    ),
  )
  (a) Computer A has the higher MIPS rating (4000 vs 3636). (b) Computer B is faster: 2.2 s versus 2.5 s, a speedup of $2.5\/2.2 approx 1.14 times$. B executes fewer instructions, which more than compensates for its higher CPI.
]

#figure(
  kind: "table",
  supplement: [Table],
  caption: [Chapter 1 fallacies and pitfalls at a glance.],
  [#data-table(
    columns: (1.35fr, 1.5fr, 1.65fr),
    header: ("Claim (wrong)", "Why it is wrong", "Correct tool / rule"),
    rows: (
      ([Improving one aspect gives proportional overall speedup], [Unaffected work sets a floor on execution time], [Amdahl's law: $T_"new" = T_"aff"\/n + T_"unaff"$; ceiling $1\/f$ (or $1\/(1-f)$ for parallelism)]),
      ([Low-utilisation computers use little power], [Static leakage and baseline power stay high: 33–47% of peak at 10% load], [Measure energy/load curves (SPECpower); design for energy-proportional computing]),
      ([Performance and energy efficiency are unrelated], [Energy = power × time; shorter runtime saves energy on the rest of the system], [Optimise time; both usually improve together]),
      ([MIPS / MFLOPS / clock rate alone measure performance], [Ignores instruction capabilities, varies by program, can invert performance], [Use execution time (the product $"IC" times "CPI" times T$)]),
    ),
  )],
)

#keypoint[
  When a question asks "is this a good performance metric?", answer with the three tests: does it account for all three factors of the CPU-time equation, does it stay consistent across programs and instruction sets, and does it move in the same direction as execution time?
]

#source-note[Source: §1.10, pp. 49–52.]

// =============================================================================
== 1.11 Concluding Remarks

Chapter 1 closes with five durable messages.

*Abstraction is fundamental, but stay fluent across layers.* Both hardware and software are built in hierarchical layers, each lower layer hiding details from the layer above. The most important interface is the instruction set architecture: holding it constant lets many implementations of different cost and performance run identical software. The drawback is that a fixed interface may preclude innovations that require changing the interface.

*Time is the only unimpeachable measure of performance.* The reliable method is to use the execution time of real programs, connected to the factors by

$ "Seconds" \/ "Program" = "Instructions" \/ "Program" times "Clock cycles" \/ "Instruction" times "Seconds" \/ "Clock cycle" $

The factors individually do not determine performance; only their product, execution time, does. Every alternative metric proposed over the years has proved flawed either from the start or when stretched beyond a limited context.

*Silicon and Moore's Law drive the technology, but ideas drive price/performance.* Two of the key ideas are exploiting *parallelism* (now typically via multiple processors) and exploiting *locality* of accesses to a *memory hierarchy* (typically via caches).

*Energy efficiency has replaced die area as the most critical resource.* Conserving power while raising performance forced hardware to switch to multicore microprocessors, which in turn forces software to switch to parallel programming. Parallelism is now required for performance, not optional.

*Design is a balance among metrics.* Cost and performance matter, but so do energy, dependability, cost of ownership, and scalability; the best designs strike the right balance for a particular market.

=== Road map for the rest of the book

The five classic components of §1.4 are the framework for the remaining chapters: *datapath* (Chapters 3, 4, 6, Appendix C), *control* (Chapters 4, 6, Appendix C), *memory* (Chapter 5), *input* (Chapters 5, 6), and *output* (Chapters 5, 6). Chapter 2 covers instruction sets — the interface between compiler and computer — with Appendix A as an ISA reference; Chapter 3 covers arithmetic; Chapter 4 covers processors and implicit parallelism; Chapter 5 covers the memory hierarchy and locality; Chapter 6 covers explicit multicore parallelism; Appendix B covers logic design and Appendix C GPUs.

Section 1.12, *Historical Perspective and Further Reading*, is mostly online in this edition (p. 54) and gives the human story behind the ideas plus pointers for further reading. Section 1.13, *Exercises* (beginning p. 54), contains the end-of-chapter problems; Exercises 1.4, 1.5, 1.10–1.13 are especially useful practice for the Chapter 1 numerical exam questions, and Exercise 1.5 is the source of Final 2017 Q3.

#keypoint[
  Chapter 1 in one sentence: execution time is the only reliable metric; it is the product of instruction count, CPI, and clock cycle time; and since the power wall, the only way to keep improving it is through parallelism, the memory hierarchy (locality), and energy efficiency.
]

#source-note[Source: §1.11, pp. 52–54; §1.12–§1.13, p. 54; Exercise 1.5, p. 55.]

// =============================================================================
== Exam focus

CAO finals are open-book, two hours, and usually combine essay-style "explain/justify" questions with numerical ones. Chapter 1 material appears in four recurring patterns, often as the first question of the paper. Table 11 maps every historical Chapter 1 question to the place in this guide where it is worked out; the model answer and answer checklist below show how to present the solutions.

#figure(
  kind: "table",
  supplement: [Table],
  caption: [Historical exam questions that test Chapter 1 material, with answer outlines.],
  [#data-table(
    columns: (1.05fr, 1.55fr, 1.05fr, 1.55fr),
    header: ("Exam question", "What is asked", "Where", "Key answer / numbers"),
    rows: (
      ([*Final 2009 Q1* (10)], [5 h program, 40% parallel, Blue Gene with 1024 processors: maximum percentage of speedup; justify], [§1.6 supp., §1.10], [$S = 1\/0.60039 approx 1.666 times$: about 66.6% speedup; runtime $approx 3.00 "h"$; ceiling $1\/0.6 = 1.667$ (40% time saved = parallel fraction)]),
      ([*Final 2013 Q1* (15)], [Parallel speedup with 40% parallel: (a) 2048 procs limit; (b) 4096 procs; (c) 2048 procs and 60% parallel], [§1.6 supp.], [(a) $1.6661 times$, ceiling $1.6667 times$; (b) $1.6664 times$ (only +0.02%); (c) $2.498 times$, ceiling $2.5 times$]),
      ([*Final 2013 Q2* (10)], [90% of work is FP; FP made 1000× faster for 100× price — agree?], [§1.6 supp., §1.10], [No: $S = 1\/(0.1 + 0.9\/1000) = 9.91 times$ max (ceiling 10×) for 100× the price]),
      ([*Final 2013 Q3* (15)], [Complete formulas using $E_c, E_s, P_s, "CT", "CR", I, "CPI"$ with units], [§1.6 exam note, Tables 6–7], [$E_s = I times "CPI" times "CT"$; $E_c = I times "CPI"$; $P_s = (1\/"CPI") times "CR"$]),
      ([*Final 2017 Q3* (24)], [P1 (3 GHz, CPI 1.5), P2 (2.5 GHz, CPI 1.0), P3 (4 GHz, CPI 2.2): (a) fastest/slowest instr/s; (b) cycles and instructions in 10 s; (c) clock for −30% time with +20% CPI], [§1.6 worked example; Exercise 1.5], [(a) P2 fastest $2.5 times 10^9$, P3 slowest $1.818 times 10^9$ instr/s; (b) cycles 30 / 25 / 40 billion; instructions 20 / 25 / 18.18 billion; (c) $5.14$, $4.29$, $6.86 "GHz"$ ($times 12\/7$)]),
      ([*Midterm 2026 Part 1 Q4* (4)], [20 s → 16.8 s after reducing machine instructions by 40%; explain], [§1.6 worked example, pitfall], [$0.84 = 0.6 times ("CPI"_"new"\/"CPI"_"old")$ ⇒ CPI up 40%; net speedup $20\/16.8 = 1.19 times$, not $1.67 times$]),
      ([*Final 2014 Q1* (15)], [(a) HLL program demonstrating exploitation of locality; (b) language used, types of locality, how exploited], [§1.2 idea 7, §1.4 Fig. 3, model answer below], [C; row-major vs column-major traversal; spatial locality (consecutive array elements in same cache block) and temporal locality (reused variable/array); fewer misses → lower CPI]),
      ([*Final 2016 Q3* (20)], [C/C++ program demonstrating locality (10), translate to MIPS (5), machine code with fields (5)], [Model answer + Ch. 2], [Use the row/column sum program below; translate loops to MIPS, then encode fields per Chapter 2]),
      ([*Final 2017 Q4* (8)], [Two versions of a small C/C++ program using course concepts to enhance programming; explain concepts and effects], [§1.2, §1.8, model answer below], [Row-major vs column-major (locality), loop unrolling (fewer loop instructions / ILP), pointer vs index; name which of IC, CPI, clock changes]),
      ([*Final 2009 Q6* (5)], [How much time does it take to run the given code on your own computer?], [§1.6], [Estimate $T = "IC" times "CPI" \/ f$ using your machine's published clock; state assumptions; show units (open book allows checking your machine)]),
    ),
  )],
)

=== Model answer: locality program (Final 2014 Q1, 2016 Q3, 2017 Q4)

Chapter 1 introduces the *hierarchy of memories* (§1.2, §1.4 Figure 3) and closes by naming *locality of accesses* as one of the two key ideas behind modern performance. The formal vocabulary — *temporal locality* (recently accessed data is likely to be accessed again soon) and *spatial locality* (data near recently accessed addresses is likely to be accessed soon) — is developed in Chapter 5, but the exam asks you to demonstrate it in C already. The following two-version program is the cleanest template.

#code-block("#define N 1024\ndouble a[N][N];\n\n/* Version 1: row-by-row traversal -- good spatial locality */\ndouble sum_rows(void) {\n    double s = 0.0;\n    for (int i = 0; i < N; i++)\n        for (int j = 0; j < N; j++)\n            s += a[i][j];        /* a[i][j], a[i][j+1], ... are adjacent in memory */\n    return s;\n}\n\n/* Version 2: column-by-column traversal -- poor spatial locality */\ndouble sum_cols(void) {\n    double s = 0.0;\n    for (int j = 0; j < N; j++)\n        for (int i = 0; i < N; i++)\n            s += a[i][j];        /* stride between iterations = N * sizeof(double) bytes */\n    return s;\n}", lang: "c")

#code-block("/* Temporal locality: a 2 KB array reused over 100,000 passes stays cached */\ndouble hot[256];\nfor (int pass = 0; pass < 100000; pass++)\n    for (int i = 0; i < 256; i++)\n        hot[i] += 1.0;", lang: "c")

*How to write the explanation (2014 Q1b, 2016 Q3, 2017 Q4).*

- *Language:* C (or C++). State it explicitly.
- *Spatial locality:* C stores a 2-D array in row-major order, so in `sum_rows` the accesses `a[i][j]`, `a[i][j+1]`, ... are consecutive addresses. A memory block (cache line, Chapter 5) fetched for one element already contains the next several elements, so subsequent iterations hit in cache. In `sum_cols` consecutive accesses are $N times 8 = 8192$ bytes apart; every access is likely to fetch a new block and the other words of the block are not used before eviction — poor spatial locality and many more cache misses (even though the total instruction count is essentially identical).
- *Temporal locality:* the accumulator `s`, the loop indices `i` and `j`, and the loop code itself are accessed every iteration, so they are reused while hot in cache/registers. The `hot[]` example makes it explicit: the same small array (about 2 KB) is touched 100,000 times, so after the first pass it is served from cache instead of main memory.
- *Effect on performance:* connect back to the performance equation. Both versions execute about the same number of instructions and run at the same clock, so the speed difference comes from *CPI*: cache misses make the processor stall waiting for main memory (tens of nanoseconds versus a fraction of a nanosecond per cycle), raising average cycles per instruction. Better locality ⇒ fewer misses ⇒ lower CPI ⇒ smaller execution time. Versions with more instructions can even be faster if their locality is better.

For *2016 Q3*, after writing the program you must translate it to MIPS R2000 assembly and then to machine code with fields — the Chapter 2 translation ladder from §1.3 (Figure 1): load the base address, use `sll`/`add` for the index offset, `lw`/`add.d` (or integer loads if using `int`) inside the loop, increment counters, branch, and then encode each instruction's opcode/registers/immediate fields. For *2017 Q4*, the two versions above already satisfy "two versions of a small program"; mention the concept (locality), what changes (cache misses and CPI), and optionally add a second pair such as indexed vs pointer traversal (2017 Q2) or unrolled vs rolled loops (fewer loop-overhead instructions and more instruction-level parallelism).

=== How to answer Chapter 1 numerical questions

+ *Write the symbolic formula first* — with units: $"CPU time" = ("IC" times "CPI") \/ f$; $S(p) = 1\/((1-f) + f\/p)$; $T_"new" = T_"aff"\/n + T_"unaff"$; $P = 1\/2 C V^2 f$.
+ *List the knowns with units and convert*: GHz $= 10^9$ cycles/s, ps $= 10^(-12)$ s, MB vs MiB, percentages to fractions ($40% = 0.4$).
+ *Substitute and carry units through the cancellation* so the answer's unit (seconds, cycles, instructions, watts) is visibly correct.
+ *State the interpretation asked for*: speedup factor ($T_"old"\/T_"new"$) vs percent speedup ($(S-1) times 100%$) vs percent time saved ($(1 - 1\/S) times 100%$); fastest CPU vs highest MIPS; agree/disagree questions need a cost argument too.
+ *Sanity-check with limits and counterfactuals*: $p -> infinity$ gives $1\/(1-f)$; unchanged CPI would give $0.6 times 20 = 12 "s"$ in the Midterm 2026 puzzle; if $f = 0$ no speedup is possible.
+ *For "justify" questions*, name the bottleneck: serial fraction, power/cooling limit, leakage, instruction-level parallelism, memory latency, or cost. One or two sentences of mechanism plus the number is enough for full marks.

#keypoint[
  Formula sheet for Chapter 1:
  #data-table(
    columns: (1fr, 1fr),
    header: ("Performance, time, speedup", "Amdahl, power, yield, benchmarks"),
    rows: (
      ([$"Performance" = 1\/"Execution time", quad "Speedup" = T_"old" \/ T_"new"$], [$S = 1 \/ ((1 - f) + f \/ n), quad S_max = 1 \/ (1 - f)$]),
      ([$"CPU time" = "IC" times "CPI" times T_"cycle" = ("IC" times "CPI") \/ f$], [$P_"dynamic" = 1\/2 C V^2 f$]),
      ([$"CPI" = (sum_i "CPI"_i C_i) \/ I$], [$"Yield" = 1 \/ (1 + D A \/ 2)^2$]),
      ([$"MIPS" = f \/ ("CPI" times 10^6)$], [$"Cost"\/"die" = ("Cost"\/"wafer") \/ ("Dies"\/"wafer" times "Yield")$]),
      ([$"SPECratio" = "Reference time" \/ "Measured time"$], [$"GM" = root(n, product "ratio"_i)$]),
      ([$"overall ssj_ops"\/"W" = (sum "ssj_ops"_i) \/ (sum "power"_i)$], [Units: $1 "W" = 1 "J\/s"$; $1 "GHz" = 10^9 "cycles\/s"$]),
    ),
  )
]

The pattern across 2009, 2013, 2017 and Midterm 2026 is consistent: the professor rewards candidates who (1) know the performance equation in all its forms, (2) understand that a serial or unaffected fraction bounds any speedup, and (3) can explain *why* a number changed rather than only computing it. The remaining chapters supply the microarchitectural detail (stalls, hazards, caches) that makes those explanations concrete — but the formulas and the reasoning style all start here in Chapter 1.
