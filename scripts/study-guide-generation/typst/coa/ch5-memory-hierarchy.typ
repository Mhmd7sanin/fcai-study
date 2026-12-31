#import "../lib/guide.typ": *

#show: guide-doc.with(
  chapter-label: "Chapter 5",
  title: "Large and Fast: Exploiting Memory Hierarchy",
  range: "Sections 5.1–5.5",
  description: "Why fast memory is small and large memory is slow — and how locality, caches, associativity, multilevel hierarchies, and error-correcting codes create the illusion of a large, fast memory.",
  lectures: "No lectures — textbook-only chapter (self-study)",
  exam-matters: "This chapter appears in two recurring forms. (1) A calculation: find the real size of a direct-mapped cache from its data capacity, block size, and address width — Final 2014 Q5 (64-bit, 1 MB data) and Final 2016 Q2 (64-bit and 32-bit, 2 MB data). Both are fully worked in §5.3 and distilled into a recipe in the Exam focus. (2) A programming question: write and explain a C/C++ program that demonstrates locality — Final 2014 Q1, Final 2016 Q3 (which also asks for R2000 assembly and machine code), and Final 2017 Q4. Both are open-book questions: clear method earns the marks.",
)

// ---- Local drawing helpers built only from the shared template palette ----

#let dbox(w, name, tech, lat, fill: white) = align(center)[
  #block(width: w, inset: (x: 5pt, y: 3.6pt), radius: 2pt, stroke: 0.7pt + g-accent, fill: fill)[
    #text(font: "DejaVu Sans", size: 8pt, weight: "bold", fill: g-accent)[#name]#h(0.4em)#text(font: "DejaVu Sans", size: 7.4pt, fill: g-ink)[#tech]#h(0.4em)#text(font: "DejaVu Sans", size: 7pt, fill: g-muted)[#lat]
  ]
]

#let flow-box(body, fill: white, stroke-color: g-accent) = block(
  width: 100%,
  inset: (x: 7pt, y: 4.5pt),
  radius: 2pt,
  stroke: 0.7pt + stroke-color,
  fill: fill,
)[#align(center)[#body]]

#let darrow = align(center)[#text(font: "DejaVu Sans", size: 11pt, fill: g-muted)[↓]]

// ============================================================================
== 5.1 Introduction

Programmers have always wanted *unlimited amounts of fast memory*. The wish cannot be granted directly: the fastest memory technologies are expensive per bit and therefore small, while the technologies that give large capacity are slow. The *memory hierarchy* bridges the gap. It exploits two properties of programs — *locality* and the fact that data can be copied between adjacent levels in blocks — to make a small amount of fast memory behave like a large amount of fast memory.

#source-note[Scope: §5.1–5.5 only (CS331 syllabus). Virtual machines (§5.6), virtual memory (§5.7), the detailed cache-controller/coherence material of §5.8–5.10, and RAID (§5.11) are outside the syllabus and are not covered here. Source for this section: §5.1, pp. 374–378.]

=== The library-desk analogy

Think of writing a term paper in a library. You sit at a desk holding the books most relevant to your topic. Most of the time you read from the desk; occasionally you walk to the shelves, fetch a book that is not on the desk, and perhaps return one you no longer need. The desk is small, yet it gives you almost the speed of having every book on the desk with the capacity of the whole library.

Programs behave the same way: at any instant a program works on a small, changing *working set* of code and data. The desk plays the role of the *cache*, the shelves play the role of main memory or the next level down, and a *book* is a *block* of data moved between levels.

#definition(title: "Principle of locality")[
  Programs access a relatively small portion of their address space at any instant of time. There are two forms: *temporal locality* (locality in time) — if a data location is referenced, it will tend to be referenced again soon; and *spatial locality* (locality in space) — if a data location is referenced, locations with nearby addresses will tend to be referenced soon.
]

#data-table(
  columns: (0.62fr, 1.5fr, 1.5fr),
  header: ("Type", "Definition", "Where it comes from in real programs"),
  rows: (
    ("Temporal locality", "If an item is referenced, it tends to be referenced again soon.", [Loops; repeated use of the same variable; re-reading a block that was just loaded.]),
    ("Spatial locality", "If an item is referenced, items with nearby addresses tend to be referenced soon.", [Sequential instruction fetch; walking an array or record; using the other words of the same block.]),
  ),
)

#example(title: "Reading locality off a C loop")[
  ```c
  int sum = 0;
  for (int i = 0; i < 1000; i++)
      sum += a[i];          /* a is int a[1000] */
  ```
  - `sum` and `i` show *temporal locality*: they are read and written on every iteration, so the same addresses are referenced again and again.
  - The loop instructions show *both* kinds: the same few instructions are fetched repeatedly (temporal), and they occupy consecutive addresses (spatial).
  - `a[i]` shows *spatial locality*: `a[0]`, `a[1]`, `a[2]` are four bytes apart, so one cache block brings in several neighboring elements that the next iterations will use. Each individual `a[i]` is used once, so there is little temporal locality in `a` itself.
]

=== The memory hierarchy

#definition(title: "Memory hierarchy")[
  A structure that uses multiple levels of memories. As the distance from the processor increases, the size of the memories and the access time both increase, while the cost per bit decreases. The faster memories are more expensive per bit and therefore smaller.
]

Data is copied between only *two adjacent levels at a time*, so we can focus on a pair: an *upper* level closer to the processor (smaller, faster, more expensive) and a *lower* level farther away (larger, slower, cheaper). Figure 1 shows the textbook's picture: the levels are the processor and its caches (SRAM), main memory (DRAM), flash memory, and magnetic disk. Real machines usually split the cache portion into L1, L2, and L3 on chip, but the principle is unchanged.

#diagram(caption: [The memory hierarchy as a pyramid. Moving down from the processor, each level is larger, slower, and cheaper per bit; the four technologies are SRAM caches, DRAM main memory, flash, and magnetic disk. (Diagram based on textbook Figures 5.1 and 5.3.)])[
  #grid(
    columns: (15%, 1fr, 15%),
    column-gutter: 4pt,
    row-gutter: 3.5pt,
    align: (left + horizon, center + horizon, right + horizon),
    [],
    dbox(32%, "CPU", "registers", "≈ 0.3 ns"),
    [],
    [\ #text(size: 7pt, fill: g-muted)[closer to CPU]],
    dbox(44%, "Cache (L1, L2)", "SRAM", "0.5–2.5 ns · \$500–1000/GiB", fill: g-accent-soft),
    [\ #text(size: 7pt, fill: g-muted)[faster · smaller · costlier per bit]],
    [],
    dbox(60%, "Main memory", "DRAM", "50–70 ns · \$10–20/GiB", fill: g-green-soft),
    [],
    [],
    dbox(80%, "Flash / SSD", "flash", "5–50 µs · \$0.75–1.00/GiB", fill: g-warm),
    [],
    [\ #text(size: 7pt, fill: g-muted)[farther from CPU]],
    dbox(98%, "Magnetic disk", "disk", "5–20 ms · \$0.05–0.10/GiB"),
    [\ #text(size: 7pt, fill: g-muted)[slower · larger · cheaper per bit]],
  )
  #v(2pt)
  #align(center)[#text(size: 7.2pt, fill: g-muted)[Box width suggests relative capacity. Access times and costs are the textbook's 2012 values from §5.2.]]
]

The goal of the hierarchy (Figure 1) is to present the user with *as much memory as is available in the cheapest technology* at *the speed offered by the fastest memory*. Data is hierarchical too: a level closer to the processor is generally a subset of any level farther away, and all data resides at the lowest level.

=== Hits, misses, and the two-level vocabulary

For a pair of levels, the unit of information that is either present or not present is a *block* (or *line*). If the requested data appears in a block in the upper level, the access is a *hit*; otherwise it is a *miss*, and the lower level is accessed to retrieve the containing block.

#data-table(
  columns: (0.75fr, 2.3fr, 0.75fr),
  header: ("Term", "Meaning", "Formula"),
  rows: (
    ("Block (line)", "Minimum unit of information that can be either present or not present in a cache; moved as a unit between adjacent levels.", "—"),
    ("Hit / miss", "The requested data is / is not found in a block in the upper level. On a miss the block is fetched from the lower level.", "—"),
    ([Hit rate], "Fraction of memory accesses found in the upper level (also called hit ratio).", [hits / accesses]),
    ([Miss rate], "Fraction of memory accesses not found in the upper level.", [1 − hit rate]),
    ([Hit time], [Time to access the upper level, *including* the time needed to determine whether the access is a hit or a miss.], "—"),
    ([Miss penalty], "Time to replace a block in the upper level with the corresponding block from the lower level, plus the time to deliver it to the processor (access, transfer, insert, pass on).", "—"),
  ),
)

The hit time is much smaller than the lower-level access time because the upper level is smaller and built from faster memory parts. Because performance is the main reason for building a hierarchy, both the *hit rate* and the *cost of hits and misses* matter.

#keypoint[
  Programs exhibit both temporal and spatial locality. The hierarchy exploits *temporal locality* by keeping recently accessed data closer to the processor, and *spatial locality* by moving *blocks of multiple contiguous words* to upper levels. Caching is an act of *prediction*: if the hit rate is high enough, the hierarchy has an effective access time close to that of the fastest level and a size equal to that of the largest level.
]

#pitfall[
  A cache changes *time*, never *correctness*. On a read, the value returned must not depend on which blocks happen to be in the cache: a hit and a miss for the same address return the same value; only the number of cycles differs. Likewise, the capacity of the hierarchy is the capacity of the *largest* level, not the sum of all levels, because upper levels hold subsets of lower ones.
]

#exam-note[
  *Locality is a programming question.* Final 2014 Q1, 2016 Q3, and 2017 Q4 all ask for a C/C++ program that demonstrates locality (2016 Q3 also asks for R2000 assembly and machine code). Name *temporal* and *spatial* locality, tie them to array layout and loop reuse, and adapt the model answer in the *Exam focus*.
]

// ============================================================================
== 5.2 Memory Technologies

Four primary technologies build the hierarchy: *SRAM* for caches, *DRAM* for main memory, *flash* for nonvolatile secondary storage in personal mobile devices (and solid-state drives), and *magnetic disk* for the largest, slowest level in servers and desktops.

#data-table(
  columns: (0.62fr, 0.88fr, 0.76fr, 1.6fr, 0.95fr),
  header: ("Technology", "Typical access time", "Cost per GiB (2012)", "How it stores a bit / key properties", "Role in hierarchy"),
  rows: (
    ("SRAM", "0.5–2.5 ns", "\$500–\$1,000", "6–8 transistors per bit; no refresh; static while powered; fast but low density.", "Caches (L1–L3), integrated on the processor chip today."),
    ("DRAM", "50–70 ns", "\$10–\$20", [1 transistor + capacitor per bit; charge leaks, so it must be refreshed; dense and cheap per bit; row buffer, banks, SDRAM/DDR.], "Main memory."),
    ("Flash", "5,000–50,000 ns (5–50 µs)", "\$0.75–\$1.00", [EEPROM type, nonvolatile; writes wear out bits, so a controller performs *wear leveling*.], "Secondary memory in personal mobile devices; SSDs between DRAM and disk."),
    ("Magnetic disk", "5,000,000–20,000,000 ns (5–20 ms)", "\$0.05–\$0.10", "Mechanical: rotating platters, tracks, sectors, movable heads; nonvolatile; no write wear-out; cheapest per bit.", "Largest, slowest level in servers and desktops."),
  ),
)

#source-note[Source: §5.2, pp. 378–383. Access times and prices are the textbook's typical 2012 values; the trends matter more than the exact figures.]

=== SRAM technology

SRAM (static random-access memory) is an integrated circuit memory array, usually with a single access port for reads or writes. It has a *fixed access time* to any datum (though read and write times may differ). SRAM does *not* need refresh, so its access time is very close to the cycle time. Each bit typically uses *six to eight transistors* to prevent the stored value from being disturbed when read, and it needs only minimal power in standby. All cache levels are now integrated onto the processor chip.

=== DRAM technology

In DRAM (dynamic random-access memory), each bit is stored as a *charge on a capacitor* accessed through a *single transistor*. Because it uses only one transistor per bit, DRAM is much denser and cheaper per bit than SRAM — but the capacitor leaks, so the charge cannot be kept indefinitely and must be *periodically refreshed* by reading the row and writing it back. The charge lasts several milliseconds, and DRAM uses a two-level decoding structure so that an entire *row* (which shares a word line) can be refreshed with one read cycle followed immediately by a write cycle.

- *Row buffer.* DRAM buffers rows for repeated access. The buffer acts like a small SRAM: by changing the column address, bits within the buffered row can be read until the next row access, improving access time.
- *SDRAM and DDR.* Synchronous DRAM adds a clock and lets a *burst* transfer successive bits without repeating addresses. *Double Data Rate (DDR)* SDRAM transfers on both clock edges, doubling bandwidth; a DDR4-3200 part does 3200 million transfers per second, i.e. a 1600 MHz clock.
- *Banks and interleaving.* DRAMs are organized in *banks* (typically four for DDR3), each with its own row buffer; accesses rotate among the banks (one access time for four times the bandwidth), called *address interleaving*.
- *DIMMs and ranks.* Server memory is sold on *dual inline memory modules (DIMMs)* with 4–16 DRAMs, normally 8 bytes wide. A DDR4-3200 DIMM transfers at $8 times 3200 = 25,600$ MB/s and is labelled *PC25600*. A *memory rank* is the subset of chips sharing common address lines.

=== Flash memory

Flash memory is a type of electrically erasable programmable read-only memory (*EEPROM*). It is *nonvolatile* (retains data without power) and its reads are cheaper than its writes. Unlike disks and DRAM, writes can *wear out* flash bits, so most flash products include a controller that spreads writes across less-used blocks — *wear leveling*. The controller can also map out defective cells and improve yield. Flash fills the gap between DRAM and disk: about 1000 times slower than DRAM, far faster than disk, cheaper per bit than DRAM, and rugged enough for mobile devices.

=== Disk memory

#definition(title: "Magnetic disk geometry")[
  A magnetic hard disk consists of *platters* rotating on a spindle at 5400 to 15,000 RPM. Each surface is covered with magnetic material and accessed by a movable arm carrying a *read/write head*. Each surface is divided into concentric *tracks* (tens of thousands per surface), and each track into *sectors* of 512 to 4096 bytes — a sector is the smallest amount of information read or written on a disk. All tracks under the heads at a given arm position form a *cylinder*.
]

Accessing a disk is a three-stage mechanical process:

+ *Seek:* move the head to the proper track. The *seek time* is advertised as an average of 3 ms to 13 ms, but the actual average may be only 25%–33% of that because successive references to the same file (disk locality) and operating-system scheduling reduce effective seek distances.
+ *Rotational latency* (rotational delay): wait for the desired sector to rotate under the head. The average is half a rotation — 5.6 ms at 5400 RPM, 2.0 ms at 15,000 RPM.
+ *Transfer time:* move the bits of the block. It depends on sector size, rotation speed, and recording density; transfer rates in 2012 were 100–200 MB/s. Most disk controllers also have a built-in cache that holds sectors as they pass by (up to 750 MB/s in 2012).

#example(title: "Access time of a 4 KiB block on a 7200 RPM disk")[
  Suppose a 7200 RPM disk has an average seek time of 9 ms and transfers at 150 MB/s. For one 4 KiB (4096-byte) block:
  - Average rotational latency: $0.5 times (60 / 7200) "s" = 4.167$ ms.
  - Transfer time: $4096 "B" / (150 times 10^6 "B/s") = 27.3$ µs $approx 0.027$ ms.
  - Total $= 9 + 4.167 + 0.027 approx 13.19$ ms.

  Compared with DRAM (50–70 ns) and SRAM (0.5–2.5 ns), a disk access is millions of times slower — which is why disk sits at the bottom of the hierarchy and why locality matters so much.
]

// ============================================================================
== 5.3 The Basics of Caches

#source-note[Source: §5.3, pp. 383–398. The Intrinsity FastMATH example is on pp. 395–397.]

In the library analogy, the desk was a cache — "a safe place to store things" you need to examine. *Cache* was the name chosen for the memory-hierarchy level between processor and main memory in the first commercial computer to have this extra level. Today every general-purpose computer includes caches, and the term refers to any storage managed to take advantage of locality. We begin with the simplest cache — one-word blocks, direct mapped — and then add multiword blocks, misses, and writes.

=== Direct-mapped caches

With one-word blocks, assign each memory word to a cache location using its block address:

$ "cache line" = ("Block address") mod ("Number of blocks in the cache"). $

This is a *direct-mapped* cache: each memory location maps to exactly one location in the cache. If the number of blocks is a power of 2, the modulo is simply the low-order $log_2 ("number of blocks")$ bits of the block address. For example, an 8-block cache uses the three lowest bits of the block address, so addresses 1, 9, 17, and 25 (all ending in 001₂) map to cache line 1.

#definition(title: "Tag and valid bit")[
  *Tag:* a field stored in each cache line holding the upper address bits needed to identify whether the block in that line is the requested one. The index bits are omitted from the tag because they are redundant: any address mapped to line $i$ has an index equal to $i$. The full block address is the concatenation *tag : index*.
  *Valid bit:* one bit per line indicating whether the line contains valid data. At power-on the cache holds garbage; if the valid bit is not set, there can be no hit regardless of the tag.
]

#example(title: "Tracing nine references through an 8-block direct-mapped cache")[
  The cache has 8 one-word lines (3 index bits) and starts empty (all V = 0). Each 5-bit reference splits into a 2-bit tag and a 3-bit index. The textbook sequence is 22, 26, 22, 26, 16, 3, 16, 18, 16.

  #data-table(
    columns: (0.5fr, 0.55fr, 0.45fr, 0.4fr, 0.52fr, 2.08fr),
    header: ("Ref", "Binary", "Index", "Tag", "Result", "What happens in the cache"),
    rows: (
      ("22", "10110", "110", "10", "miss", "line 110 empty → load block 22, tag 10, V = 1"),
      ("26", "11010", "010", "11", "miss", "line 010 empty → load block 26, tag 11, V = 1"),
      ("22", "10110", "110", "10", "hit", "line 110's tag 10 matches"),
      ("26", "11010", "010", "11", "hit", "line 010's tag 11 matches"),
      ("16", "10000", "000", "10", "miss", "line 000 empty → load block 16, tag 10, V = 1"),
      ("3", "00011", "011", "00", "miss", "line 011 empty → load block 3, tag 00, V = 1"),
      ("16", "10000", "000", "10", "hit", "line 000's tag 10 matches"),
      ("18", "10010", "010", "10", "miss", "line 010 holds tag 11 → replace block 26 with 18"),
      ("16", "10000", "000", "10", "hit", "line 000's tag 10 matches"),
    ),
  )

  Result: 5 misses, 4 hits → hit rate $4\/9 approx 44.4%$, miss rate $5\/9 approx 55.6%$ (dominated by compulsory first-reference misses). The last miss shows the mapping conflict: addresses 18 and 26 both want line 010, so bringing 18 in evicts 26. In a direct-mapped cache there is only one place for a new block and hence only one replacement choice. Recently referenced blocks replace less recently referenced ones — the cache exploits temporal locality.
]

#pitfall[
  In a direct-mapped cache the *index selects the line*, not the tag. When decoding an address, the tag is only the bits *above* the index and offset; never compare the index bits (or the full address) against the stored tag.
]

=== The three address fields: tag, index, offset

A referenced address is divided into a *tag field*, compared with the tag stored in the cache; a *cache index*, selecting the line (or set); and a *block offset*, selecting the word (and byte) inside the block. Since MIPS words are aligned to multiples of four bytes, the least-significant two bits of a byte address select the byte within a word, and the next bits select the word within a multiword block.

For a direct-mapped cache with 32-bit addresses, $2^n$ blocks ($n$ index bits), and block size $2^m$ words ($2^(m+2)$ bytes), the offset uses $m$ word bits plus 2 byte bits, so

$ "tag bits" = 32 - (n + m + 2), quad "total cache bits" = 2^n times (2^m times 32 + "tag" + 1). $

Naming convention: a cache's quoted size counts only *data* bits. The textbook's Figure 5.10 cache has 1024 one-word blocks (4 KiB of data), a 10-bit index, and a 20-bit tag; it is called a 4 KiB cache, not a "52 Kibit cache".

#example(title: "Decoding an address in a 32 KiB direct-mapped cache")[
  *Configuration:* 32 KiB of data, 32-byte blocks (8 words), 32-bit addresses, direct mapped.
  - Blocks: $32 "KiB" \/ 32 "B" = 1024 = 2^10$ → *index* = 10 bits.
  - Block offset: $log_2 32 = 5$ bits (3 bits for the word in the block + 2 bits for the byte in the word).
  - Tag: $32 - 10 - 5 = 17$ bits.
  - Real size: $1024 times (8 times 32 + 17 + 1) = 1024 times 274 = 280,576$ bits $= 35,072$ B $= 34.25$ KiB (about 1.07× the data).

  *Address split (Figure 2).* The example address `0xAD1EAF6C` splits into:
  $ underbrace(10101101000111101, 17 "bits") underbrace(0101111011, 10 "bits") underbrace(011 00, 5 "bits") $
  - *Tag:* `10101101000111101₂` = `0x15A3D`.
  - *Index:* `0101111011₂` = 379 → line 379 is selected.
  - *Offset:* `011 00₂` → word 3 in the block, byte 0 in the word.
  - *Interpretation:* if line 379 has V = 1 and stored tag `0x15A3D`, it is a hit and word 3 is returned. Otherwise it is a miss and the block covering byte addresses `0xAD1EAF60`–`0xAD1EAF7F` is fetched into line 379.
]

#diagram(caption: [Address fields for a 32-bit direct-mapped cache with 32 KiB of data and 8-word (32-byte) blocks: 17-bit tag, 10-bit index, 3-bit word offset, and 2-bit byte offset. The example address `0xAD1EAF6C` is split underneath into its tag, index, word, and byte fields.])[
  #set par(justify: false)
  #field-row((("31–15", "tag", 17), ("14–5", "index", 10), ("4–2", "word", 3), ("1–0", "byte", 2)))
  #v(4pt)
  #align(center)[
    #text(font: "DejaVu Sans Mono", size: 8.6pt)[
      #text(fill: g-rust, weight: "bold")[10101101000111101] #text(fill: g-muted)[|] #text(fill: g-accent, weight: "bold")[0101111011] #text(fill: g-muted)[|] #text(fill: g-green, weight: "bold")[011] #text(fill: g-muted)[|] #text(fill: g-ink)[00]
    ]
  ]
  #v(2pt)
  #align(center)[#text(size: 7.8pt)[#text(fill: g-rust)[tag 17 bits = `0x15A3D`] · #text(fill: g-accent)[index 10 bits = 379] · #text(fill: g-green)[word 3] · byte 0]]
  #v(1pt)
  #align(center)[#text(size: 7.4pt, fill: g-muted)[The offset is 5 bits in total: 3 bits select one of 8 words and 2 bits select a byte within a 4-byte word.]]
]

=== Real size versus data size: the exam calculation

The most heavily examined number in this chapter is the *real size* of a cache — data plus tag plus valid bits, and sometimes a dirty bit — when only the *data* capacity is given. We first do the textbook's small example, then the two past-paper questions.

*Textbook warm-up (p. 390).* How many total bits are required for a direct-mapped cache with 16 KiB of data and 4-word blocks, assuming 32-bit addresses? 16 KiB is 4096 words; with 4-word (16-byte) blocks there are 1024 blocks, so the index is 10 bits and the offset is 4 bits (2 word bits + 2 byte bits). Tag $= 32 - 10 - 4 = 18$ bits. Each block has $4 times 32 = 128$ data bits plus 18 tag bits plus 1 valid bit $= 147$ bits. Total $= 1024 times 147 = 150,528$ bits $= 147$ Kibibits $= 18.4$ KiB — about 1.15 times the 16 KiB of data.

#example(title: "Final 2014 Q5 — real size of a 1 MB direct-mapped cache, 64-bit addresses")[
  *Question.* A 64-bit address system uses a direct-mapped cache capable of storing 1 MB of data. If the block size is 4 words, what is the real size of the cache?

  *Solution.* Cache sizes are powers of two in this context, so 1 MB $= 2^20 = 1,048,576$ bytes. A MIPS word is 4 bytes, so a 4-word block is 16 bytes.
  - Block offset: $log_2 16 = 4$ bits (2 bits for the word within the block, 2 bits for the byte within a word).
  - Number of blocks: $C / B = 2^20 / 2^4 = 2^16 = 65,536$ blocks. Direct mapped → one line per block, so there are 65,536 lines.
  - Index bits: $log_2 65,536 = 16$.
  - Tag bits: $A - "index" - "offset" = 64 - 16 - 4 = 44$.
  - Data bits per line: $16 "B" times 8 = 128$ bits (which is $4 times 32$).
  - Bits per line: $128 "data" + 44 "tag" + 1 "valid" = 173$ bits.
  - Total bits:
    $ 65,536 times 173 = 11,337,728 "bits" = 1,417,216 "B" = 1,384 "KiB" = 1.3516 "MiB". $
  - As a ratio: $11,337,728 / 8,388,608 = 1.3516$ — about 35% overhead over the 1 MiB of data.

  *If the cache is write-back,* add one dirty bit per line: $65,536 times 174 = 11,403,264$ bits $= 1,425,408$ B $= 1,392$ KiB $= 1.3594$ MiB. The question does not specify the write policy, so state the valid-bit answer and note the write-back variant.
]

#example(title: "Final 2016 Q2 — real size of a 2 MB direct-mapped cache, 64-bit versus 32-bit")[
  *Question.* A computer has 2 MB of cache memory (data). What is the actual cache size for a 64-bit system using a direct-mapped cache with 4-word blocks? What if the same cache is on a 32-bit addressing system?

  *Shared quantities.* 2 MB $= 2^21 = 2,097,152$ bytes. A 4-word block is 16 bytes → block offset $log_2 16 = 4$ bits. Number of lines $= 2^21 / 2^4 = 2^17 = 131,072$ → index $= 17$ bits. Data bits per line $= 128$.

  *64-bit system.* Tag $= 64 - 17 - 4 = 43$ bits. Bits per line $= 128 + 43 + 1 = 172$.
  $ "total" = 131,072 times 172 = 22,544,384 "bits" = 2,818,048 "B" = 2,752 "KiB" = 2.6875 "MiB" quad (1.34375 times "data"). $

  *32-bit system.* Only the tag changes: Tag $= 32 - 17 - 4 = 11$ bits. Bits per line $= 128 + 11 + 1 = 140$.
  $ "total" = 131,072 times 140 = 18,350,080 "bits" = 2,293,760 "B" = 2,240 "KiB" = 2.1875 "MiB" quad (1.09375 times "data"). $

  *Write-back variant.* Add one dirty bit per line: 64-bit → $131,072 times 173 = 22,675,456$ bits $= 2,768$ KiB $= 2.7031$ MiB; 32-bit → $131,072 times 141 = 18,481,152$ bits $= 2,256$ KiB $= 2.2031$ MiB.
]

#exam-note[
  *Real-size questions (Final 2014 Q5, Final 2016 Q2).* The line count comes from *data capacity ÷ block size*, never from the capacity in bytes directly. Between the 64-bit and 32-bit parts of 2016 Q2 only the tag changes (43 versus 11 bits). The recipe and step-by-step summary table are in the *Exam focus*.
]

=== The lookup flow

Figure 3 traces a direct-mapped lookup. The index selects exactly one line; that line supplies its valid bit, its stored tag, and its data block. One comparator checks the stored tag against the address tag while the valid bit confirms the line is usable. On a hit, the block offset selects the requested word from the data block (a multiplexor). On a miss — no tag match or V = 0 — the processor stalls, the block is fetched from the next level, the line is filled (data, tag, V = 1), and the access restarts.

#diagram(caption: [Direct-mapped cache lookup. The index selects exactly one line; one comparator checks its stored tag against the address tag while the valid bit confirms the line is usable. A hit returns the selected word; a miss stalls the processor while the block is fetched and the line is filled.])[
  #set par(justify: false)
  #flow-box[#text(font: "DejaVu Sans", size: 7.9pt)[*Address* (32 bits): #text(font: "DejaVu Sans Mono")[tag | index | offset]]]
  #v(1pt)
  #darrow
  #v(1pt)
  #flow-box(fill: g-accent-soft)[#text(font: "DejaVu Sans", size: 7.9pt)[*Index* selects exactly one cache line: #text(font: "DejaVu Sans Mono")[V | tag | data block]]]
  #v(1pt)
  #darrow
  #v(1pt)
  #flow-box(fill: g-accent-soft)[#text(font: "DejaVu Sans", size: 7.9pt)[*Compare* the address tag with the line's stored tag — *and* check #text(font: "DejaVu Sans Mono")[V = 1]]]
  #v(3pt)
  #grid(
    columns: (1fr, 1fr),
    column-gutter: 10pt,
    block(width: 100%, inset: (x: 7pt, y: 5pt), radius: 2pt, stroke: 0.7pt + g-green, fill: g-green-soft)[
      #align(center)[#text(font: "DejaVu Sans", size: 7.6pt, weight: "bold", fill: g-green)[HIT — tag matches and V = 1]]
      #v(2pt)
      #text(size: 8pt)[Use the *offset* to pick the word inside the block (multiplexor) and return it to the processor. The lookup takes the cache's *hit time*.]
    ],
    block(width: 100%, inset: (x: 7pt, y: 5pt), radius: 2pt, stroke: 0.7pt + g-rust, fill: g-warm)[
      #align(center)[#text(font: "DejaVu Sans", size: 7.6pt, weight: "bold", fill: g-rust)[MISS — no match, or V = 0]]
      #v(2pt)
      #text(size: 8pt)[*Stall* the processor; fetch the whole block from the next level; write data, write tag, set V = 1; *restart* the access, which now hits.]
    ],
  )
]

=== Multiword blocks and spatial locality

To exploit spatial locality a block must hold more than one word. With $2^m$ words ($2^(m+2)$ bytes) per block, the block address is the byte address divided by the block size, and the cache line is ("block address") mod ("number of blocks"). For example, with 16-byte blocks, byte address 1200 is in block $1200 div 16 = 75$; in a 64-block cache it maps to block $75 mod 64 = 11$ and covers bytes 1200–1215.

Larger blocks lower the miss rate (the textbook's Figure 5.11) and amortize each tag over more data — the "real size" table below shows how much tag storage bigger blocks save. But two forces work against very large blocks: the *miss penalty grows* because transfer time for the rest of the block grows with block size (while the latency to the first word is roughly fixed), and if a block becomes a large fraction of the cache, few blocks fit and they compete for space, so a block can be evicted before many of its words are used. If miss penalty grows faster than miss rate falls, performance drops. Remedies are higher memory bandwidth (wider memories, interleaving, bursts) and hiding transfer time with *early restart* (resume as soon as the requested word arrives) or *critical word first* (transfer the requested word first).

#data-table(
  columns: (0.8fr, 0.55fr, 0.5fr, 0.5fr, 0.42fr, 0.6fr, 1.45fr),
  header: ("Block size", "Blocks", "Index", "Offset", "Tag", "Bits/block", "Real size (32-bit address, 32 KiB data)"),
  rows: (
    ("4 B (1 word)", "8192", "13", "2", "17", "50", "409,600 bits = 50 KiB (1.56×)"),
    ("16 B (4 words)", "2048", "11", "4", "17", "146", "299,008 bits = 36.5 KiB (1.14×)"),
    ("32 B (8 words)", "1024", "10", "5", "17", "274", "280,576 bits = 34.25 KiB (1.07×)"),
    ("64 B (16 words)", "512", "9", "6", "17", "530", "271,360 bits = 33.125 KiB (1.035×)"),
  ),
)

The tag stays 17 bits in every row, while the number of lines — and so the tag storage — falls sharply as blocks grow. Bits per block $= 8 times "block bytes" + "tag" + 1$.

=== Handling cache misses

A hit lets the processor continue as if nothing happened. A miss creates a *pipeline stall*, not an interrupt: no register state is saved; the processor freezes while the cache controller fetches the block and refills the line. For an *instruction* miss the program counter has already been incremented, so the missing instruction is at $("PC" - 4)$. The steps are:

+ Send the original PC value (current PC − 4) to memory.
+ Read main memory and wait for the access to complete.
+ Write the cache entry: data from memory, upper address bits into the tag field, valid bit set to 1.
+ Restart instruction execution at the first step; the refetch now hits.

A data miss is handled the same way: stall, fetch the block, fill the line, and restart the load or store. Out-of-order processors can execute independent instructions during a miss, but this chapter assumes an in-order processor that stalls.

=== Handling writes: write-through and write-back

If a store writes only into the cache, the cache and memory become *inconsistent*. Two policies prevent this:

#definition(title: "Write-through")[
  Every write updates both the cache and the next lower level, so memory always holds the current value. On a write miss the block is usually fetched first and then overwritten (*write allocate*); the alternative (*no write allocate*) updates only memory and does not put the block in cache, which is useful when software writes entire blocks.
]

#definition(title: "Write-back")[
  A write updates only the block in the cache. The modified block is written back to the lower level only when it is replaced, and a per-line *dirty bit* records that the block differs from memory. Write-back has less memory traffic but is more complex.
]

With write-through, every store goes to main memory, which can take at least 100 cycles. If 10% of instructions are stores and base CPI is 1.0, spending 100 extra cycles per store gives $1.0 + 100 times 10% = 11$ — more than a 10× slowdown. A *write buffer* fixes this: the processor writes to the cache and the buffer and continues; the buffer drains to memory in the background, stalling the processor only when full. If writes are generated faster than memory can accept them, no buffer helps.

Write-back absorbs repeated writes to one block and writes it back only on replacement. The cost is complexity: a store must check the tag before overwriting (otherwise a dirty block could be destroyed), so stores take two cycles or use a *store buffer*; and replacing a dirty block requires a write-back. A *write-back buffer* can hold the evicted dirty block while the requested block is fetched, halving the penalty for replacing a dirty block.

#data-table(
  columns: (0.72fr, 1.55fr, 1.55fr),
  header: ("Aspect", "Write-through", "Write-back"),
  rows: (
    ("When memory is updated", "On every store (cache and memory both written).", "Only when a modified (dirty) block is replaced."),
    ("Memory traffic", "High: every store crosses the memory interface.", "Low: repeated writes to a block are absorbed by the cache."),
    ("Extra state per line", "Valid bit only.", "Valid bit + dirty bit."),
    ("Write path", "Simple: can complete in one cycle with a write buffer.", "Must check hit before overwriting: two cycles or a store buffer."),
    ("Buffer roles", "Write buffer holds outgoing writes.", "Store buffer pipelines writes; write-back buffer holds the evicted dirty block during a refill."),
  ),
)

=== A real example: the Intrinsity FastMATH processor

The Intrinsity FastMATH is an embedded MIPS processor with a 12-stage pipeline that requests an instruction word and a data word on every clock, so it uses separate *split* instruction and data caches, each 16 KiB = 4096 words with 16-word (64-byte) blocks. Each cache therefore has $16 "KiB" \/ 64 "B" = 256$ blocks: 8 index bits (13–6), a 4-bit block offset (5–2), a 2-bit byte offset (1–0), and an 18-bit tag (31–14). Writes can use either write-through or write-back, selected by the operating system per application, with a one-entry write buffer. On SPEC CPU2000 the 16 KiB instruction cache misses about 0.4% of the time and the data cache about 11.4%, for a combined effective miss rate of 3.2%. A single unified 32 KiB cache would miss only slightly less (3.18% versus 3.24%), but the split design doubles cache bandwidth and is worth far more than that small miss-rate saving — *miss rate alone is not the whole story*.

// ============================================================================
== 5.4 Measuring and Improving Cache Performance

#source-note[Source: §5.4, pp. 398–418.]

This section measures how caches affect CPU time, then explores two levers: *associativity* to reduce miss rate, and *multilevel caches* to reduce miss penalty. A final subsection shows how software (blocking) improves locality.

=== CPU time and memory-stall cycles

CPU time is the sum of cycles spent executing and cycles spent waiting for memory:

$ "CPU time" = ("CPU execution clock cycles" + "Memory-stall clock cycles") times "Clock cycle time". $

Cache hits are assumed to be part of normal execution cycles; memory-stall cycles come primarily from misses. Read stalls are

$ "Read-stall cycles" = ("Reads" / "Program") times "Read miss rate" times "Read miss penalty". $

Write-through writes stall on write misses (fetching the block before writing) and on *write-buffer stalls* (buffer full):

$ "Write-stall cycles" = ("Writes" / "Program") times "Write miss rate" times "Write miss penalty" + "Write buffer stalls". $

Write-buffer stalls depend on how clustered writes are, so they have no simple formula; with a buffer of four or more words and memory that accepts writes at roughly twice the average write rate, they are negligible. Assuming equal read and write miss penalties and ignoring buffer stalls lets us combine reads and writes:

$ "Memory-stall cycles" = ("Memory accesses" / "Program") times "Miss rate" times "Miss penalty" = ("Instructions" / "Program") times ("Misses" / "Instruction") times "Miss penalty". $

#example(title: "Calculating cache performance (textbook Example, pp. 400–401)")[
  *Given.* Instruction-cache miss rate 2%, data-cache miss rate 4%, base CPI 2 assuming no memory stalls, miss penalty 100 cycles for all misses, and loads/stores = 36% of instructions.

  *Instruction stalls per instruction:* one fetch per instruction → $1 times 2% times 100 = 2.00$ cycles.
  *Data stalls per instruction:* only the 36% of instructions that access data can miss → $36% times 4% times 100 = 1.44$ cycles.
  *Total CPI with stalls:* $2 + 2.00 + 1.44 = 5.44$.
  *Speedup of a perfect cache:* $5.44 / 2 = 2.72$ — the processor would run 2.72 times faster with no cache misses.

  *Now improve the processor.* If a better pipeline cuts the base CPI from 2 to 1 (same clock and memory), then $"CPI"_"stall" = 1 + 3.44 = 4.44$. The perfect cache would now be $4.44$ times faster, and stalls rose from $3.44/5.44 = 63%$ of execution time to $3.44/4.44 = 77%$. This is Amdahl's law: speeding up the processor while leaving memory unchanged makes memory the bottleneck.
]

#pitfall[
  These equations ignore *hit time*. Making a cache larger or more associative can increase the hit time (longer access, possibly an extra pipeline stage), and that cost applies to *every* access. That is why designers compare designs with *AMAT*, not miss rate alone.
]

=== Average memory access time (AMAT)

#definition(title: "Average memory access time")[
  The average time to access memory, accounting for both hits and misses:
  $ "AMAT" = "Time for a hit" + "Miss rate" times "Miss penalty". $
  It captures the cost of both hits and misses in one number and is the standard tool for comparing cache organizations.
]

#example(title: "Calculating AMAT (textbook Example, p. 402)")[
  A processor has a 1 ns clock, a miss penalty of 20 clock cycles, a miss rate of 0.05 (5% of accesses), and a cache access time (including hit detection) of 1 clock cycle. Read and write miss penalties are equal and other write stalls are ignored.
  $ "AMAT" = "Time for a hit" + "Miss rate" times "Miss penalty" = 1 + 0.05 times 20 = 2 "clock cycles" = 2 "ns". $
  Every access pays 1 cycle for the hit time, plus $0.05 times 20 = 1$ cycle of amortized miss penalty.
]

#example(title: "AMAT with two cache levels — local versus global miss rate")[
  L1 has a hit time of 1 ns and a miss rate of 5%. L2 has a hit time of 5 ns and a *local* miss rate of 20% (it misses on 20% of accesses that reach it). Main memory costs 100 ns.

  $ "AMAT" = 1 + 0.05 times (5 + 0.20 times 100) = 1 + 0.05 times 25 = 2.25 "ns". $
  With L1 alone it would be $1 + 0.05 times 100 = 6$ ns, so L2 makes memory about $6 / 2.25 approx 2.67$ times faster as seen by the processor.

  *Common error.* The 20% local miss rate applies only to the 5% of accesses that miss in L1; the *global* miss rate is $0.05 times 0.20 = 0.01$ (1% of all references). Putting 1% inside the inner parentheses gives $1 + 0.05 times (5 + 0.01 times 100) = 1.30$ ns, which is wrong: the outer 5% must multiply the entire L2 experience.
]

=== Reducing miss rate by associativity

#definition(title: "Placement schemes")[
  *Direct mapped:* a block can go in exactly one location in the cache. \
  *Fully associative:* a block can go in any location; finding a block requires searching all entries in parallel with a comparator per entry, which is practical only for small caches. \
  *Set associative:* each block maps to a unique *set* determined by the index, and may be placed in any of the $n$ *ways* of that set (an $n$-way set-associative cache). A direct-mapped cache is 1-way set associative; a fully associative cache with $m$ blocks is $m$-way with a single set.
]

In a set-associative cache the set is $("block number") mod ("number of sets")$, where $("number of sets") = ("number of blocks") \/ n$. All tags of the selected set are compared *in parallel* — a sequential search would make hits too slow. Table below compares the three placements for a fixed total cache size and address width $A$.

#data-table(
  columns: (0.72fr, 1.1fr, 1.35fr, 1.3fr),
  header: ("Property", "Direct mapped", "n-way set associative", "Fully associative"),
  rows: (
    ("Placement", "Exactly one line per block.", "One set; any of the n ways inside it.", "Any line in the whole cache."),
    ("Sets / index", "blocks sets; index = log2(blocks) bits", "blocks / n sets; index = log2(sets) bits", "1 set; no index field"),
    ("Tag width", "A − index − offset", "A − index − offset (1 bit wider per doubling of n)", "A − offset"),
    ("Tag comparisons", "1 comparator", "n comparators in parallel", "One per block, all in parallel"),
    ("Miss rate", "Highest (conflict misses)", "Between the two; 1 → 2 ways gives most of the gain", "Lowest"),
    ("Hardware / hit time", "Cheapest and fastest", "More comparators and an n-to-1 mux; slower", "Too expensive for large caches"),
    ("Replacement choice", "None — the mapped line is replaced", "Choose one of n ways (usually LRU)", "Choose any block (usually LRU)"),
  ),
)

#keypoint[
  Hold the total cache size constant and double the associativity: the number of sets halves, so the index loses 1 bit and each tag gains 1 bit, while the number of parallel comparators doubles. With no index (fully associative), the entire address above the block offset is compared against every block's tag.
]

Figure 4 shows a 2-way set-associative cache with four sets and eight blocks. The index selects a set; both ways' tags are compared simultaneously; a hit in either way selects that way's data through a 2-to-1 multiplexor (the block offset then selects a word inside that block).

#diagram(caption: [A 2-way set-associative cache with 4 sets and 8 blocks in total. Block address 12 (1100₂) maps to set 12 mod 4 = 0 (tag 11₂, index 00₂) and may sit in either way of that set. The index selects a set, both ways' tags are compared in parallel, and a 2-to-1 multiplexor selects the matching way's data.])[
  #set par(justify: false)
  #align(center)[
    #box(stroke: 0.6pt + g-accent, radius: 1.5pt, inset: (x: 6pt, y: 3.5pt), fill: g-accent-soft)[
      #text(font: "DejaVu Sans", size: 7.4pt, fill: g-muted)[block address 12 = 1100₂ →]#h(0.5em)#text(font: "DejaVu Sans Mono", size: 8.6pt)[#text(fill: g-rust, weight: "bold")[11] #text(fill: g-muted)[|] #text(fill: g-accent, weight: "bold")[00]]
    ]
  ]
  #v(2pt)
  #align(center)[#text(font: "DejaVu Sans", size: 7.4pt, fill: g-muted)[tag = 11 · index = 00 → index selects set 00]]
  #v(3pt)
  #table(
    columns: (auto, 1fr, 1fr),
    stroke: 0.5pt + g-rule,
    inset: (x: 5pt, y: 3.6pt),
    align: center + horizon,
    fill: (_, row) => if row == 1 { g-accent-soft } else { white },
    table.header(
      [#text(font: "DejaVu Sans", size: 7.2pt, weight: "bold", fill: g-accent)[Set]],
      [#text(font: "DejaVu Sans", size: 7.2pt, weight: "bold", fill: g-accent)[Way 0: V | Tag | Data]],
      [#text(font: "DejaVu Sans", size: 7.2pt, weight: "bold", fill: g-accent)[Way 1: V | Tag | Data]],
    ),
    text(font: "DejaVu Sans Mono", size: 8.2pt)[00],
    text(font: "DejaVu Sans Mono", size: 8.2pt)[1 | 11 | block 12],
    text(font: "DejaVu Sans Mono", size: 8.2pt)[1 | 10 | block 8],
    text(font: "DejaVu Sans Mono", size: 8.2pt)[01],
    text(font: "DejaVu Sans Mono", size: 8.2pt)[0 | — | —],
    text(font: "DejaVu Sans Mono", size: 8.2pt)[0 | — | —],
    text(font: "DejaVu Sans Mono", size: 8.2pt)[10],
    text(font: "DejaVu Sans Mono", size: 8.2pt)[0 | — | —],
    text(font: "DejaVu Sans Mono", size: 8.2pt)[0 | — | —],
    text(font: "DejaVu Sans Mono", size: 8.2pt)[11],
    text(font: "DejaVu Sans Mono", size: 8.2pt)[0 | — | —],
    text(font: "DejaVu Sans Mono", size: 8.2pt)[0 | — | —],
  )
  #v(4pt)
  #grid(
    columns: (1fr, 1fr),
    column-gutter: 8pt,
    block(width: 100%, inset: (x: 6pt, y: 4pt), radius: 2pt, stroke: 0.6pt + g-green, fill: g-green-soft)[
      #align(center)[#text(size: 7.6pt)[*Way 0:* tag 11 matches block 12 → drives data]]
    ],
    block(width: 100%, inset: (x: 6pt, y: 4pt), radius: 2pt, stroke: 0.6pt + g-rule, fill: white)[
      #align(center)[#text(size: 7.6pt)[*Way 1:* tag 10 does not match → ignored]]
    ],
  )
  #v(3pt)
  #align(center)[#text(size: 7.8pt)[hit = (Way 0 tag match AND V#sub[0]) OR (Way 1 tag match AND V#sub[1]) — a 2-to-1 multiplexor forwards the matching way's data.]]
]

#example(title: "Misses and associativity (textbook Example, pp. 405–406)")[
  Three caches each hold four one-word blocks, with the sequence of block addresses 0, 8, 0, 6, 8. One is direct mapped (4 lines), one 2-way set associative (2 sets × 2 ways), one fully associative (1 set × 4 ways). Set-associative and fully associative caches replace the least recently used (LRU) block in the set.

  #data-table(
    columns: (0.5fr, 0.8fr, 0.9fr, 0.85fr, 0.95fr, 0.95fr),
    header: ("Block ref", "DM line (mod 4)", "DM result", "2-way set (mod 2)", "2-way result", "Fully assoc. result"),
    rows: (
      ("0", "0", "miss", "0", "miss", "miss"),
      ("8", "0", "miss (evicts 0)", "0", "miss", "miss"),
      ("0", "0", "miss (evicts 8)", "0", "hit", "hit"),
      ("6", "2", "miss", "0", "miss (evicts 8)", "miss"),
      ("8", "0", "miss (evicts 0)", "0", "miss (evicts 0)", "hit"),
      ("Total", "—", "5 misses", "—", "4 misses", "3 misses"),
    ),
  )

  All three blocks collide on line 0 in the direct-mapped cache, so it misses every time. The 2-way cache holds two of them at once and saves one miss; the fully associative cache holds all three distinct blocks and reaches the minimum of three compulsory misses. With eight blocks instead of four, the 2-way cache would also hold all three and tie. *Cache size and associativity are not independent.*
]

Real caches show diminishing returns from associativity. For a 64 KiB data cache with 16-word blocks on SPEC CPU2000, the miss rate falls from 10.3% (1-way) to 8.6% (2-way) to 8.3% (4-way) to 8.1% (8-way): most of the benefit comes from the first doubling, while comparator count, multiplexor delay, and tag storage keep growing. The right amount of associativity balances the cost of a miss against the time and hardware cost of associativity.

=== Choosing which block to replace

When an associative cache misses, we choose a victim block in the selected set (or anywhere, if fully associative). The most common rule is *least recently used (LRU)*: replace the block unused for the longest time. For a 2-way cache, LRU needs just one bit per set, updated to point at whichever way was not just used. Exact LRU becomes more expensive as associativity grows; §5.8 discusses approximations and alternatives. A direct-mapped cache has no choice at all.

=== Multilevel caches

Most microprocessors add a second level of cache between the primary (L1) cache and main memory. L2 is normally on the same chip and is consulted whenever L1 misses. If L2 contains the data, the L1 miss penalty is the L2 access time, far less than a DRAM access; if L2 also misses, main memory is accessed and a larger penalty is paid. (Many systems add an L3 as well.) The textbook's term *multilevel cache* means a hierarchy with multiple cache levels, not just one cache and main memory.

#definition(title: "Local miss rate versus global miss rate")[
  The *local miss rate* of a cache level is the number of misses in that level divided by the number of accesses that reach that level. The *global miss rate* of a multilevel cache is the fraction of all references that miss in *all* levels. Because the primary cache filters accesses, the local miss rate of a secondary cache is much higher than its global miss rate; the global miss rate determines how often main memory is accessed.
]

#example(title: "Performance of multilevel caches (textbook Example, pp. 410–411)")[
  Base CPI 1.0 (all references hit L1); clock 4 GHz (0.25 ns per cycle); main memory access 100 ns including all miss handling; L1 miss rate 2% per instruction.

  *One cache level.* Miss penalty $= 100 "ns" / 0.25 "ns/cycle" = 400$ cycles, so $"CPI" = 1.0 + 2% times 400 = 9.0$ (this is the same kind of calculation as the AMAT example above, with CPI in place of time).

  *Two cache levels.* Add L2 with a 5 ns access time (for either hit or miss) that reduces the global miss rate to main memory to 0.5%: L2 access $= 5 / 0.25 = 20$ cycles, so
  $ "CPI" = 1 + (2% times 20) + (0.5% times 400) = 1 + 0.4 + 2.0 = 3.4. $
  Here $0.4$ cycle is the L1-miss stall (every L1 miss pays the 20-cycle L2 access) and $2.0$ cycles are the L2 misses that reach main memory. The processor is faster by $9.0 / 3.4 approx 2.65$ (the textbook rounds to 2.6 times).

  *Equivalent accounting.* References that miss L1 but hit L2: $(2% - 0.5%) times 20 = 0.3$ cycles. References that miss both: $0.5% times (20 + 400) = 2.1$ cycles. Total $= 1 + 0.3 + 2.1 = 3.4$. The *local* miss rate of L2 is $0.5% / 2% = 25%$ — alarming-looking, but irrelevant by itself to main-memory traffic.
]

The two levels are designed for different goals: *L1 focuses on hit time* (smaller, often smaller blocks, lower associativity), because its access is on the critical path; *L2 focuses on miss rate* (much larger — often ten or more times L1 — with larger blocks and higher associativity) because its access time is hidden behind L1 misses. Secondary-cache access is typically under 10 cycles versus over 100 for main memory.

#keypoint[
  *Check yourself (textbook §5.4).* Which is generally true for multiple cache levels? (1) First-level caches are more concerned about hit time, second-level caches about miss rate. (2) First-level caches are more concerned about miss rate, second-level caches about hit time. *Answer: 1.* This is the central design split of multilevel caching.
]

=== Program performance and cache blocking

The hierarchy can overturn instruction-count analysis. Radix sort executes fewer instructions per item than quicksort for large arrays, yet its time per item diverges as the data grows because it has many more cache misses per item; memory-aware radix sorts were invented to restore its advantage. Standard algorithm analysis often ignores the memory hierarchy, and that is a mistake. The basic rule of cache optimization is: *use all the data in a block repeatedly before it is replaced.*

When a program walks several arrays in different orders — matrices stored row by row but also used column by column — neither row-major nor column-major storage avoids misses, because both rows and columns are used in every iteration. *Blocking* solves this by operating on submatrices of size `BLOCKSIZE` so that the working set fits in the cache: load a block, use every element of it repeatedly, then move on. In matrix multiply (DGEMM), the unblocked inner loop reads all of an N×N matrix B, re-reads a row of A repeatedly, and writes a row of C; the textbook's 32×32 matrices (three matrices of $32 times 32 times 8 "B" = 8$ KiB each, 24 KiB total) fit in a 32 KiB L1 data cache, while much larger matrices do not. Blocking arranges the loops to call a `do_block` routine on BLOCKSIZE-by-BLOCKSIZE submatrices.

#example(title: "Counting memory words with and without blocking")[
  In the worst case (looking only at capacity misses), the unblocked code accesses $2N^3 + N^2$ memory words for $N^3$ operations, while the blocked version accesses $(2N^3) \/ "BLOCKSIZE" + N^2$ — an improvement of about a factor of BLOCKSIZE.

  For $N = 960$ and `BLOCKSIZE = 32`:
  - Unblocked: 2 × 960#super[3] + 960#super[2] = 1,769,472,000 + 921,600 = 1,770,393,600 words.
  - Blocked: 2 × 960#super[3] ÷ 32 + 960#super[2] = 55,296,000 + 921,600 = 56,217,600 words.
  - Ratio: 1,770,393,600 ÷ 56,217,600 ≈ 31.5, close to the predicted factor of 32.

  The textbook's measurements show unblocked DGEMM being halved for the largest matrix, while the blocked version is less than 10% slower even at 960×960 — 900 times larger than the 32×32 matrices that fit in cache. Blocking exploits spatial locality (consecutive accesses to A) and temporal locality (reuse of B's blocks across rows). A small block held in registers can also reduce loads and stores.
]

#keypoint[
  Three levers improve cache performance: reduce the miss rate (associativity, blocking, better locality), reduce the miss penalty (multilevel caches), and protect the hit time (do not let the cache grow so large or complex that every access slows down). Autotuning libraries parameterize block sizes and search for the best setting at runtime for a particular machine's hierarchy.
]

// ============================================================================
== 5.5 Dependable Memory Hierarchy

#source-note[Source: §5.5, pp. 418–423.]

Everything so far assumed that memory *does not forget*. Fast but undependable memory is unattractive; the one great idea for dependability (Chapter 1) is *redundancy*. This section defines the vocabulary of failure and then shows how parity and Hamming codes protect memory.

=== Defining failure, reliability, and availability

Relative to a specification of proper service, a system alternates between *service accomplishment* (service delivered as specified) and *service interruption* (delivered service differs). Transitions from accomplishment to interruption are *failures*; transitions back are *restorations*. Failures can be *permanent* or *intermittent*; intermittent failures are harder to diagnose because the system oscillates between states.

#definition(title: "Reliability versus availability")[
  *Reliability* measures continuous service accomplishment — the time to failure from a reference point. Its key measure is *mean time to failure (MTTF)*. The *annual failure rate (AFR)* is the percentage of devices expected to fail in a year for a given MTTF; when MTTF is very large it can mislead, while AFR gives better intuition. \
  *Availability* measures service accomplishment with respect to the alternation between accomplishment and interruption:
  $ "Availability" = "MTTF" / ("MTTF" + "MTTR"), $
  where *MTTR* is the mean time to repair. *Mean time between failures (MTBF)* is $"MTTF" + "MTTR"$ (though MTTF is often the more appropriate term).
]

Reliability and availability are quantifiable measures, not synonyms. Shrinking MTTR improves availability as much as increasing MTTF does; fault detection, diagnosis, and repair tools all help.

#example(title: "MTTF versus AFR of disks (textbook Example, pp. 418–419)")[
  A disk quoted at a 1,000,000-hour MTTF lasts $1,000,000 / (365 times 24) = 1,000,000 / 8760 approx 114$ years on paper. A warehouse-scale service with 50,000 servers and 2 disks per server has 100,000 disks. Its annual failure rate is
  $ "AFR" = 8760 / 10^6 = 0.876%, $
  so $100,000 times 0.876% = 876$ disk failures per year are expected — more than 2 per day. Large-scale systems must be designed for constant component failure.
]

#data-table(
  columns: (0.8fr, 0.9fr, 1.3fr),
  header: ("Nines of availability", "Availability", "Repair time per year"),
  rows: (
    ("One nine", "90%", "36.5 days"),
    ("Two nines", "99%", "3.65 days"),
    ("Three nines", "99.9%", "526 minutes"),
    ("Four nines", "99.99%", "52.6 minutes"),
    ("Five nines", "99.999%", "5.26 minutes"),
  ),
)

A *fault* is a failure of a component; a component fault need not cause system failure. Three ways to improve MTTF are *fault avoidance* (prevent faults by construction), *fault tolerance* (use redundancy so the service complies despite faults), and *fault forecasting* (predict faults so a component can be replaced before it fails).

=== Parity and error detection

#definition(title: "Hamming distance")[
  The minimum number of bits that differ between any two valid bit patterns. For example, the distance between 011011 and 001111 is 2 (they differ in the second and fourth bits). A code with distance 2 *detects* any single-bit error, because flipping one bit turns a valid codeword into an invalid pattern; a code with distance 3 can *correct* a single-bit error because the corrupted word is closer to the original than to any other codeword.
]

The simplest code is a *parity code*. Count the 1s in a word: the word has odd parity if the count is odd, even parity otherwise. A parity bit is stored alongside the data so that the $(N+1)$-bit word always has even parity. On a read, the parity of data plus parity bit is checked.

#example(title: "Parity of the byte 31 (textbook Example, p. 420)")[
  $31_10 = 00011111_2$ has five 1s (odd), so store a 1 as the parity bit: `000111111`. If the most significant bit is inverted in memory, the read returns `100111111` (seven 1s, odd) → *error detected*. If the *two* most significant bits are inverted, the read returns `110111111` (eight 1s, even) → *no error signalled*. A single parity bit detects any odd number of bit errors and misses any even number; since two-bit errors are far more likely than three-bit errors, parity in practice only claims single-error detection.
]

=== Hamming single-error-correcting (SEC) code

Parity detects but cannot locate the bad bit. Hamming's error-correcting code adds several parity bits, each covering a different overlapping group of positions, so the *pattern* of failed checks identifies the flipped bit. The code has minimum distance 3 and is called a *single error correcting (SEC)* code. The construction is:

+ Number bit positions starting from 1 on the left.
+ Mark every position that is a power of 2 (1, 2, 4, 8, 16, …) as a *parity bit*.
+ All other positions hold *data bits* (3, 5, 6, 7, 9, 10, 11, 12, 13, 14, 15, …).
+ Parity bit $p_"j"$ at position $2^j$ checks all positions whose index has bit $j$ set: p1 checks 1, 3, 5, 7, 9, 11, …; p2 checks 2, 3, 6, 7, 10, 11, …; p4 checks 4–7, 12–15, …; p8 checks 8–15, 24–31, ….
+ Set each parity bit so that its group has *even parity*.

On a read, recompute the parity of every check group. Write the failed checks as a binary number $(c_8 c_4 c_2 c_1)$ — the *syndrome*. If it is 0000 there is no single-bit error; otherwise the syndrome is the binary index of the bit that flipped. Invert that bit to correct the data. For eight data bits the code has four parity bits and a 12-bit codeword (Figure 5).

#example(title: "Hamming SEC encoding and correction (textbook Example, p. 422)")[
  *Encode the data byte `10011010₂`.* Place the data bits in positions 3, 5, 6, 7, 9, 10, 11, 12 and leave the parity positions blank: `_ _ 1 _ 0 0 1 _ 1 0 1 0`.
  - p1 checks 1, 3, 5, 7, 9, 11: data bits 1, 0, 1, 1, 1 → four 1s (even) → p1 = 0.
  - p2 checks 2, 3, 6, 7, 10, 11: data 1, 0, 1, 0, 1 → three 1s (odd) → p2 = 1.
  - p4 checks 4, 5, 6, 7, 12: data 0, 0, 1, 0 → one 1 (odd) → p4 = 1.
  - p8 checks 8, 9, 10, 11, 12: data 1, 0, 1, 0 → two 1s (even) → p8 = 0.
  - Codeword: `011100101010` (drawn in Figure 5).

  *Flip bit 10 (d6: 0 → 1).* The word reads `011100101110`. Recompute the groups:
  - p1 (1, 3, 5, 7, 9, 11): 0, 1, 0, 1, 1, 1 → four 1s, even → passes (c1 = 0).
  - p2 (2, 3, 6, 7, 10, 11): 1, 1, 0, 1, 1, 1 → five 1s, odd → fails (c2 = 1).
  - p4 (4, 5, 6, 7, 12): 1, 0, 0, 1, 0 → two 1s, even → passes (c4 = 0).
  - p8 (8, 9, 10, 11, 12): 0, 1, 1, 1, 0 → three 1s, odd → fails (c8 = 1).
  - Syndrome $c_8 c_4 c_2 c_1 = 1010_2 = 10$ → bit 10 is wrong. Flip bit 10 back: `011100101010`.
]

#diagram(caption: [The 12-bit Hamming SEC codeword for the data byte 10011010₂. Positions 1, 2, 4, and 8 hold parity bits; the other positions hold the eight data bits. Each parity bit makes its own check group even, and the encoded word is 011100101010₂.])[
  #set par(justify: false)
  #let hcell(pos, name, val, parity: false) = block(
    width: 100%,
    inset: (y: 3.2pt),
    radius: 1.5pt,
    stroke: 0.6pt + g-accent,
    fill: if parity { g-accent-soft } else { white },
  )[
    #align(center)[
      #text(font: "DejaVu Sans", size: 6.6pt, fill: g-muted)[#pos] \
      #text(font: "DejaVu Sans", size: 7.6pt, weight: "bold", fill: g-accent)[#name] \
      #text(font: "DejaVu Sans Mono", size: 9.2pt, weight: "bold")[#val]
    ]
  ]
  #grid(
    columns: (1fr,) * 12,
    column-gutter: 2.4pt,
    hcell(1, [p1], [0], parity: true),
    hcell(2, [p2], [1], parity: true),
    hcell(3, [d1], [1]),
    hcell(4, [p4], [1], parity: true),
    hcell(5, [d2], [0]),
    hcell(6, [d3], [0]),
    hcell(7, [d4], [1]),
    hcell(8, [p8], [0], parity: true),
    hcell(9, [d5], [1]),
    hcell(10, [d6], [0]),
    hcell(11, [d7], [1]),
    hcell(12, [d8], [0]),
  )
  #v(3pt)
  #align(center)[#text(size: 7.4pt, fill: g-muted)[shaded positions are parity bits; unshaded positions are data bits]]
  #v(3pt)
  #grid(
    columns: (1fr, 1fr),
    column-gutter: 12pt,
    [
      #text(size: 7.8pt)[*Check groups (even parity):*] \
      #text(size: 7.8pt)[p1 checks 1, 3, 5, 7, 9, 11] \
      #text(size: 7.8pt)[p2 checks 2, 3, 6, 7, 10, 11] \
      #text(size: 7.8pt)[p4 checks 4, 5, 6, 7, 12] \
      #text(size: 7.8pt)[p8 checks 8, 9, 10, 11, 12]
    ],
    [
      #text(size: 7.8pt)[*If bit 10 flips (0 → 1):*] \
      #text(size: 7.8pt)[p1 group has four 1s → even → c1 = 0] \
      #text(size: 7.8pt)[p2 group has five 1s → odd → c2 = 1] \
      #text(size: 7.8pt)[p4 group has two 1s → even → c4 = 0] \
      #text(size: 7.8pt)[p8 group has three 1s → odd → c8 = 1] \
      #text(size: 7.8pt)[syndrome 1010₂ = 10 → flip bit 10 back]
    ],
  )
]

How many parity bits are needed? With $p$ parity bits and $d$ data bits, the check bits must point to any of the $p + d$ positions plus one value for "no error":

$ 2^p >= p + d + 1, quad "so" quad p >= log_2 (p + d + 1). $

For $d = 8$, $p = 4$ (16 ≥ 13); for 16 data bits $p = 5$; for 32 data bits $p = 6$; for 64 data bits $p = 7$.

=== SEC/DED: single error correcting, double error detecting

A double-bit error can make Hamming SEC "correct" the wrong bit, producing garbage. Adding *one more bit* — an *overall parity bit* computed over the whole word — raises the minimum distance to 4 and lets the code detect double errors as well. For a 4-bit data word the 7-bit Hamming code becomes an 8-bit word with p1 p2 d1 p3 d2 d3 d4 followed by the overall parity p4. Let H denote the result of the Hamming check groups and p4 the overall parity:

#data-table(
  columns: (0.75fr, 0.75fr, 1.6fr),
  header: ("Hamming checks H", "Overall parity p4", "Interpretation and action"),
  rows: (
    ("Even", "Even", "No error occurred — use the data."),
    ("Odd", "Odd", "A single, correctable error occurred — use the syndrome H to locate and flip the bit."),
    ("Even", "Odd", "A single error occurred in the overall parity bit p4 itself — correct p4; the data is intact."),
    ("Odd", "Even", "Two errors occurred — detected but not correctable; flag the fault."),
  ),
)

*SEC/DED* is common in server memory: eight bytes (64 bits) of data need one more byte of check bits, which is why many DIMMs are 72 bits wide. (Elaboration: IBM's *Chipkill* — Intel's *SDDC* — distributes data and ECC across chips so that the failure of a whole memory chip can be reconstructed. For a 10,000-processor cluster with 4 GiB each over three years, IBM calculated about 90,000 unrecoverable errors with parity only — one every 17 minutes — about 3,500 with SEC/DED — one every 7.5 hours — and only 6 with Chipkill — one every 2 months.)

#keypoint[
  *Redundancy turns unreliable memory into dependable memory.* A parity bit detects odd numbers of errors; Hamming SEC corrects one bit; SEC/DED corrects one bit and detects two; Chipkill extends redundancy to whole chips. The same two-level idea runs through all of them: add check bits, recompute them on every read, and use the pattern of failed checks to locate or flag the error.
]

#pagebreak()

// ============================================================================
== Exam focus

This chapter has *no lectures*; the professor's questions come from the textbook's §5.1–5.5. This table maps every past question on the chapter to the relevant part of this guide.

#data-table(
  columns: (0.55fr, 0.45fr, 0.5fr, 1.6fr, 1.1fr),
  header: ("Exam", "Question", "Marks", "What is asked", "Where / how to answer"),
  rows: (
    ("Final 2014", "Q5", "5", "A 64-bit address system uses a direct-mapped cache storing 1 MB of data, with 4-word blocks. Find the real size of the cache.", "§5.3 worked example; real-size recipe and table below."),
    ("Final 2016", "Q2", "20 (10 + 10)", "A computer has 2 MB of cache memory: the actual cache size for a 64-bit system, direct-mapped with 4-word blocks? And on a 32-bit addressing system?", "§5.3 worked example; only the tag changes (43 vs 11 bits)."),
    ("Final 2014", "Q1", "15 (10 + 5)", "(a) Write a high-level-language program demonstrating the effect of exploiting locality on performance. (b) Which language, which type(s) of locality, and how?", "Locality model answer below; §5.1 definitions, §5.4 blocking."),
    ("Final 2016", "Q3", "20 (10 + 5 + 5)", "Write and explain a C/C++ program demonstrating locality; translate it to R2000 assembly and to machine code, separating every instruction's fields.", "Same C program; R2000 loop and machine-code reminder below."),
    ("Final 2017", "Q4", "8", "Write 2 versions of a small C/C++ program that use course concepts to enhance performance; explain the concepts and how they affect the program.", "Use the two traversal versions (or blocked vs unblocked); spatial and temporal locality."),
  ),
)

=== The real-size recipe

The two steps that are most often botched: derive the line count from *data capacity divided by block size*, and use the *address width* (64 or 32) only when computing the tag. Cache sizes are powers of two, so 1 MB = $2^20$ bytes and 2 MB = $2^21$ bytes; a MIPS word is 4 bytes, so a 4-word block is 16 bytes.

+ Block size in bytes: $B = "words per block" times 4$ (4-word block → 16 B).
+ Offset bits: $log_2 B$ (16 B → 4 bits: 2 word bits + 2 byte bits).
+ Number of blocks: $C / B$. Direct mapped → sets = blocks.
+ Index bits: $log_2 ("blocks")$.
+ Tag bits: $A - "index" - "offset"$.
+ Bits per line: $8B + "tag" + 1$ valid bit (add 1 dirty bit if write-back).
+ Total bits: $"blocks" times "bits per line"$; convert to bytes (÷ 8), KiB (÷ 8192) or MiB (÷ 8,388,608), and give the ratio to the data.

#data-table(
  columns: (1.2fr, 1fr, 1fr, 1fr),
  header: ("Quantity", "Final 2014 Q5 (1 MB, 64-bit)", "Final 2016 Q2 (2 MB, 64-bit)", "Final 2016 Q2 (2 MB, 32-bit)"),
  rows: (
    ("Data C / block B", "1 MiB / 16 B", "2 MiB / 16 B", "2 MiB / 16 B"),
    ("Blocks = index range", "65,536 (index 16)", "131,072 (index 17)", "131,072 (index 17)"),
    ("Offset bits", "4", "4", "4"),
    ("Tag bits", "64 − 16 − 4 = 44", "64 − 17 − 4 = 43", "32 − 17 − 4 = 11"),
    ("Bits per line", "128 + 44 + 1 = 173", "128 + 43 + 1 = 172", "128 + 11 + 1 = 140"),
    ("Total bits", "11,337,728", "22,544,384", "18,350,080"),
    ("Real size", "1,384 KiB = 1.3516 MiB", "2,752 KiB = 2.6875 MiB", "2,240 KiB = 2.1875 MiB"),
    ("Write-back variant (+1 dirty bit)", "11,403,264 bits = 1,392 KiB = 1.3594 MiB", "22,675,456 bits = 2,768 KiB = 2.7031 MiB", "18,481,152 bits = 2,256 KiB = 2.2031 MiB"),
  ),
)

#pitfall[
  *Five classic mistakes.* (1) Omitting the valid bit — 173 bits per line, not 172. (2) Computing the index from the data size in bytes instead of the number of blocks: 1 MB / 16 B = 65,536 blocks → index 16, not 20. (3) Using a 32-bit tag on a 64-bit system — the tag is 44 bits (2014 Q5) or 43 bits (2016 Q2, 64-bit). (4) Using a 2-bit offset for a 4-word block — 4 words × 4 bytes = 16 bytes → 4 offset bits. (5) Reporting bits when bytes are asked for (or vice versa) and forgetting to state the ratio. If the cache is write-back, add the dirty bit and say so. Show every step: these are 5- to 20-mark questions and an open book rewards a clean method.
]

#exam-note[
  *Answer skeleton for the real-size question.* For a direct-mapped cache storing $C$ bytes with $B$-byte blocks under an $A$-bit address: $"blocks" = C/B$; $"index" = log_2 (C/B)$; $"offset" = log_2 B$; $"tag" = A - "index" - "offset"$; $"bits per line" = 8B + "tag" + 1$; $"total" = (C/B) times "bits per line"$. For 2016 Q2, write the 64-bit half first (index 17, tag 43, 172 bits/line, 22,544,384 bits = 2.6875 MiB), then the 32-bit half (index 17, tag 11, 140 bits/line, 18,350,080 bits = 2.1875 MiB), and point out that only the tag changes.
]

=== The locality program (Final 2014 Q1, 2016 Q3, 2017 Q4)

A reusable model answer is a C program that sums a two-dimensional array twice, once in row order and once in column order. Both versions read the same elements; only the memory-access order differs.

```c
#define N 1024
int a[N][N];                    /* 4 MiB */
long sum_rows(void) {           /* Version 1: row-major order */
    long s = 0;
    for (int i = 0; i < N; i++)
        for (int j = 0; j < N; j++)
            s += a[i][j];       /* row order: good spatial locality */
    return s;
}
long sum_cols(void) {           /* Version 2: column-major order */
    long s = 0;
    for (int j = 0; j < N; j++)
        for (int i = 0; i < N; i++)
            s += a[i][j];       /* stride = 1024 x 4 B = 4096 B */
    return s;
}
```

*Explanation to write in the exam.* The language is C (or C++); arrays are stored in *row-major order*, with consecutive elements of a row at consecutive addresses.

- *Temporal locality:* `s`, `i`, and `j` are referenced on every iteration and stay in registers or the closest cache level; the loop instructions are fetched repeatedly, so the instruction cache keeps them resident.
- *Spatial locality:* Version 1 reads `a[i][0]`, `a[i][1]`, … as consecutive 4-byte words, so one 64-byte block brings in 16 `int` elements used by the next 15 iterations (about one miss per 16 accesses). Version 2 jumps 4096 bytes between `a[i][j]` and `a[i+1][j]`: almost every access misses, and on a 32 KiB, 8-way, 64-byte-block cache (64 sets) those addresses map to the *same set*, so the column walk thrashes even though the array is only 4 MiB. A linked-list traversal is even worse — its nodes are scattered in memory.
- *Effect on performance:* the row version executes far fewer memory-stall cycles and runs many times faster for the same number of iterations and loads; the same idea underlies *blocking* (§5.4).

If R2000 assembly is requested (2016 Q3), translate the inner loop of the row version. With `$8 = &a[0]`, `$9 = N`, `$10 = sum`, `$11 = j`:

```
        li    $10, 0          # sum = 0
        li    $11, 0          # j = 0
loop:   sll   $12, $11, 2     # j * 4  (byte offset)
        addu  $12, $8, $12    # &a[j]
        lw    $13, 0($12)     # a[j]
        addu  $10, $10, $13   # sum += a[j]
        addiu $11, $11, 1     # j++
        slt   $14, $11, $9    # j < N ?
        bne   $14, $0, loop   # repeat
```

*Machine-code fields (Chapter 2 reminder).* Split every instruction into fields and convert each field to binary/decimal. `lw $13, 0($12)` is I-format: opcode `100011` (35), rs = 12 (`01100`), rt = 13 (`01101`), immediate = 0 (`0000 0000 0000 0000`) → `100011 01100 01101 0000000000000000` = `0x8D8D0000`. `addu $10, $10, $13` is R-format: opcode `000000`, rs = 10 (`01010`), rt = 13 (`01101`), rd = 10 (`01010`), shamt `00000`, funct `100001` (33) → `000000 01010 01101 01010 00000 100001` = `0x014D5021`. The column version differs only by adding 4096 to the pointer each iteration instead of 4 — the source of its poor spatial locality.
