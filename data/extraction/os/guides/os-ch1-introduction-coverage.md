# Chapter 1 — Introduction: coverage notes

Companion to `data/study-guides/os/pdfs/os-ch1-introduction.pdf` (20 A4 pages at last compile; source `scripts/study-guide-generation/typst/os/os-ch1-introduction.typ`, 903 lines). Guide ID: `os-ch1-introduction`.

Heading order: `== 1.1 What Operating Systems Do` → `== 1.2 Computer-System Organization` → `== 1.3 Computer-System Architecture` → `== 1.4 Operating-System Structure` → `== 1.5 Operating-System Operations` → `== 1.6 Process Management` → `== 1.7 Memory Management` → `== 1.8 Storage Management` → `== 1.9 Protection and Security` → `== 1.10 Kernel Data Structures (coverage-exempt)` → `== 1.11 Computing Environments` → `== 1.12 Open-Source Operating Systems` → `== Exam focus`.

Sources used: Silberschatz *Operating System Concepts* 9e §1.1–1.12 (printed pp. 3–47; extracted text `.../os_work/src/book.txt`), Lecture 01 — Chapter 1 Introduction (58-slide deck, `.../os_work/src/lectures/Chapter 1 - Introduction (1).txt`), Lab 1 — Intro to OS & Linux Commands (`.../os_work/src/labs/Lab 1 - Intro to OS & Linux Commands (1).txt`), and the OS past-exam transcriptions (`.../os_work/src/exams/`: Midterm 2019, 2019b, 2021, 2022, 2026; Final 2023, 2024). Template: `scripts/study-guide-generation/typst/lib/os.typ` (`os-guide-doc`, palette, `obox`, `opill`, `harr`, `varr`, `membar`, `gantt`, `tier`/local helpers) plus `lib/guide.typ` (`definition`, `keypoint`, `example`, `exam-note`, `pitfall`, `source-note`, `diagram`, `data-table`, `field-row`).

## Section-by-section coverage

### 1.1 What Operating Systems Do
- Four components (hardware, OS, application programs, users); OS as intermediary between user and hardware; convenience and efficient-use goals.
- **Figure 1**: layered computer-system view — users → application programs → operating system (system programs + kernel band) → hardware, with system-call and privileged-instruction arrows.
- Definition box: operating system; user view vs system view (resource allocator, control program); context table **Table 1**: single-user PC, shared mainframe/minicomputer, networked workstation, mobile device, embedded computer.
- Kernel = the one program running at all times; system programs vs application programs; middleware (iOS/Android); US DoJ v. Microsoft boundary anecdote.
- Bootstrap stored in ROM/EEPROM (firmware) loads the kernel; `init`; distinction between firmware bootstrap and kernel.
- Lab 1 link: intermediary function, user interfaces (GUI/CLI/batch), running GNU/Linux in VirtualBox/VMware or WSL.
- Keypoint (kernel/system programs/applications/bootstrap); exam note (Midterm 2022 Q2 kernel/bootstrap; Midterm 2026 Q1 and Final 2023 boot order; 2019/2026 common-device-driver misconception); source note §1.1 pp. 3–7, §1.2.1 pp. 7–8, Lecture 01, Lab 1 p. 1.

### 1.2 Computer-System Organization
- **Figure 2**: modern computer — CPU, memory controller + main memory, common bus, disk/USB/graphics controllers with local buffers; device-specific driver per controller; parallel execution and memory-cycle contention.
- Interrupts: hardware vs software (trap/exception/system call); interrupt vector in low memory; vectored interrupt vs polling; saving PC/state and resuming.
- **Figure 3**: interrupt timeline (CPU user process / ISR vs device idle / transfer).
- Worked example: interrupt-handling steps for a disk read (seven numbered steps from device signal to resume).
- Storage structure: main memory (DRAM, volatile, directly accessible), secondary magnetic disk (tracks/sectors, controller), SSD (nonvolatile, faster than magnetic).
- **Figure 4**: disk address fields (track/cylinder, head/surface, sector) and controller translation.
- **Figure 5**: storage hierarchy table-pyramid — registers, cache, main memory, solid-state disk, magnetic disk, optical/tape with access time, bandwidth, cost, capacity, volatility columns; SSD as first nonvolatile level.
- Worked example: hierarchy numbers (64 GB vs 16 MB = 4096×; 5 ms vs 0.5 ns = 10⁷×; 10-bit timer = 1024 steps).
- I/O structure: synchronous vs asynchronous I/O; device-status table; **Figure 6**: sync/async gantt comparison; DMA (one interrupt per block, block transfer direct to memory); switch architecture note.
- Worked example: per-byte interrupts vs DMA for a 4 KB block (4096 interrupts × 1 µs = 4.096 ms vs 40.96 µs transfer at 100 MB/s).
- Definition box (interrupt/trap/system call); exam note (interrupt-driven T/F, async completion, device-status table, per-byte vs per-block); source note §1.2 pp. 7–13, Figures 1.2–1.5, 1.11, Lecture 01 slides 11–24.

### 1.3 Computer-System Architecture
- **Figure 7**: multi-panel architecture summary — single processor, asymmetric MP (boss–worker), symmetric SMP (peers, shared memory), multicore dual-core chip, clustered system (nodes + shared SAN storage, hot-standby vs symmetric clustering, DLM).
- Single-processor systems and why special-purpose processors do not make a multiprocessor.
- Multiprocessor advantages: increased throughput (speed-up < N), economy of scale, increased reliability (graceful degradation, fault tolerance, HP NonStop lockstep example).
- ASMP vs SMP; UMA vs NUMA; multicore (on-chip communication, lower power; multicore ⊆ multiprocessor); blade servers; clusters (loosely coupled, high availability, asymmetric vs symmetric, HPC/parallelization, Beowulf).
- **Table 2**: processor architectures at a glance (distinguishing property + exam phrase).
- Worked example: four 100 ms jobs on one CPU (10 jobs/s) vs four CPUs with 10 ms overhead (≈36.36 jobs/s, speed-up ≈3.64×); 10→9 processors gives 10/9 ≈ 11% slowdown (graceful degradation).
- Exam note (Midterm 2019 Q3 essay template — two types + three advantages; Midterm 2021 Q2 multiprocessor vs multicore; Midterm 2022 types T/F; final scheduling/coherence items); source note §1.3 pp. 12–18, Figures 1.6–1.8, Lecture 01 slides 25–29.

### 1.4 Operating-System Structure
- Multiprogramming: job pool on disk, subset in memory, switch on I/O wait, CPU scheduling, batch origin, maximise CPU utilisation.
- Time sharing/multitasking: frequent switching, interactive response time < 1 s; process = program in memory executing; required functions (scheduling, memory, swapping, virtual memory, file system, protection, synchronisation/communication, deadlock).
- **Figure 8**: gantt comparison — memory bars, multiprogramming CPU vs job I/O wait, time-sharing slices with timer-interrupt lane.
- Definition box: multiprogramming vs time sharing/multitasking.
- Exam note (Midterm 2021 Q2 distinction; Final 2023 environment/MCQ; Final 2024 objective + degree of multiprogramming; Midterm 2019 ready-queue trap); source note §1.4 pp. 19–21, Figure 1.9, Lecture 01 slides 30–32.

### 1.5 Operating-System Operations
- Interrupt-driven OS; traps/exceptions from errors and system calls.
- Dual-mode operation: user mode (bit 1) vs kernel/supervisor/privileged mode (bit 0); switch on trap/interrupt; return path; privileged instructions.
- **Figure 9**: dual-mode operation flow — user mode → trap/system call → kernel mode → return; privileged-instruction trap panel; system-call path (`read(fd, buf, n)` via interrupt vector, parameter passing).
- Keypoint: privileged instruction list (mode switch, I/O control, timer, interrupt management).
- MS-DOS on Intel 8088 as no-mode-bit example.
- Timer: fixed (1/60 s) vs variable (fixed clock + counter); timer instructions privileged; time-sharing quantum link.
- Worked example: variable timer (10-bit counter, 1 ms clock → 1–1024 ms; 7 min = 420 ticks at 1 s).
- Pitfall: user program cannot switch itself to kernel mode; mode-bit convention.
- Exam note (Midterm 2022/2019 privileged mode-switch T/F; Midterm 2026 user-mode privileged instruction T/F; interrupt-driven true; trap completion; timer); source note §1.5 pp. 21–24, Lecture 01 slides 33–34.

### 1.6 Process Management
- Program vs process (passive vs active); process components (program counter, stack, data, heap, resources); single-threaded vs multithreaded PC count.
- Process-management responsibility list: create/delete user and system processes, scheduling, suspend/resume, synchronisation, communication, deadlock handling; `fork`/`exit`/`abort` pointer.
- **Figure 10**: program → process → resources pipeline plus OS process-management jobs band.
- Keypoint: single PC vs one PC per thread (Midterm 2022 trap); source note §1.6 pp. 24–25, Lecture 01 slides 35–37.

### 1.7 Memory Management
- Main memory as array of words/bytes; instructions and data must be in memory to execute; several programs resident for utilisation/response.
- Three memory-management activities (track, decide move in/out, allocate/reclaim); hardware base/limit enforcement; time-sharing isolation.
- Pitfall: virtual memory does not allow execution while stored completely outside memory (Midterm 2022); source note §1.7 pp. 25–26, Lecture 01 slide 38.

### 1.8 Storage Management
- File as logical storage unit; file-system management responsibilities (create/delete files and directories, primitives, mapping onto secondary storage, backup).
- Mass-storage management (free-space, allocation, disk scheduling); tertiary storage (optical, tape; WORM vs rewriteable).
- Caching: faster-storage copy, hit/miss, smaller than cached storage, replacement policy.
- **Figure 11**: caching migration disk → main memory → cache → register with write-back/consistency note.
- Worked example: average access time with illustrative hit ratios (L1 1 ns, L2 5 ns, memory 80 ns, SSD 25,000 ns, disk 5,000,000 ns; 0.9/0.8/0.99/0.95 → 58.1 ns; disk contributes ≈50 ns from 1-in-100,000 accesses).
- Pitfall: caching vs buffering/spooling; volatility boundary at SSD; source note §1.8 pp. 26–30, Figures 1.11–1.12, Lecture 01 slides 39–43.

### 1.9 Protection and Security
- Protection (internal access control mechanism) vs security (defence against internal/external attacks: DoS, worms, viruses, identity theft, theft of service).
- User IDs (Windows SID), group IDs, privilege escalation, UNIX setuid/effective UID.
- Worked example: protection refusal vs security attack scenario (file permission check vs exploit/DoS).
- Source note §1.9 pp. 30–31, Lecture 01 slide 44.

### 1.10 Kernel Data Structures (coverage-exempt)
- Short brown-out explicitly marked coverage-exempt; one uncaptioned `data-table` covering list (singly/doubly/circular), stack (LIFO), queue (FIFO), tree (BST/balanced O(log n)), hash map (collisions, O(1) expected), bitmap (`001011101` example).
- Source note §1.10 pp. 31–35.

### 1.11 Computing Environments
- **Figure 12**: eight-panel summary diagram — traditional, mobile, distributed, client–server, P2P, virtualisation, cloud, real-time embedded, each with pill tags.
- Detail bullets: traditional (portals, thin clients, firewalls); mobile (iOS/Android, GPS/accelerometer/gyroscope, 802.11/cellular); distributed (network vs distributed OS, PAN/LAN/MAN/WAN); client–server (compute vs file server); P2P (Napster central index, Gnutella broadcast, Skype hybrid); virtualisation (VMM, native guest vs emulation vs interpretation); cloud (public/private/hybrid, SaaS/PaaS/IaaS, EC2, load balancers/firewalls); real-time embedded (hard real-time vs time-sharing vs batch).
- Keypoint: batch vs time-sharing vs real-time three-way comparison.
- Exam note (Midterm 2019 real-time "space constraints" false; Midterm 2022 P2P/virtualisation; finals classification and hard real-time definitions); source note §1.11 pp. 35–43, Lecture 01 slides 45–56.

### 1.12 Open-Source Operating Systems
- Open-source vs proprietary (Windows; Mac OS X proprietary with BSD-derived Darwin core).
- FSF/Richard Stallman 1983, GNU project, 1985 GNU Manifesto, GPL/copyleft terms.
- Linux: Linus Torvalds 1991 kernel + GNU tools; distributions (Red Hat, SUSE, Fedora, Debian, Slackware, Ubuntu).
- BSD: 1978 Berkeley UNIX derivative, 4.4BSD-lite 1994, descendants FreeBSD/NetBSD/OpenBSD/DragonFly BSD.
- Running: VMware/VirtualBox/QEMU, WSL (Lab 1), containers/cloud images.
- Keypoint (Linux, GPL, BSD, Mac OS X); source note §1.12 pp. 43–47, Lecture 01 slide 57, Lab 1 p. 2.

### Exam focus
- **Table 3**: 17-row one-line definitions table (OS, kernel, bootstrap, interrupt, trap/exception, system call, device driver, DMA, multiprogramming, time sharing, degree of multiprogramming, process, caching, symmetric/asymmetric MP, real-time system, protection vs security).
- **Table 4**: 18-row T/F trap table (statement pattern, verdict, reason), paraphrased from Midterms 2019, 2019b, 2022, 2026 and Finals 2023–2024.
- Essay skeletons: (1) multiprocessor types + three advantages; (2) multiprocessor vs multicore; (3) multiprogramming vs multitasking; (4) OS operations; (5) interrupt-handling steps; (6) caching.
- Three exam-note boxes mapping papers to topics (Midterm 2019, 2019b, 2021, 2022, 2026; Final 2023, 2024) with explicit note that Final 2025 is not treated as a published source.
- Pitfall: one-wrong-word T/F checklist; source note covering all facts and paraphrased patterns (no verbatim question text).

## Diagrams (12 original Typst figures, all captioned)
1. **Figure 1** (§1.1) — layered computer-system view: users → applications → OS (system programs + kernel) → hardware.
2. **Figure 2** (§1.2) — modern computer system: CPU, memory controller/main memory, bus, device controllers and drivers.
3. **Figure 3** (§1.2) — interrupt timeline (CPU process/ISR vs device idle/transfer).
4. **Figure 4** (§1.2.2) — disk address fields (track/cylinder, head/surface, sector).
5. **Figure 5** (§1.2.2) — storage hierarchy table-pyramid with speed, cost, capacity, volatility columns (textbook 2012 values).
6. **Figure 6** (§1.2.3) — synchronous vs asynchronous I/O gantt comparison.
7. **Figure 7** (§1.3) — single processor, ASMP, SMP, multicore, clustered system panels.
8. **Figure 8** (§1.4) — multiprogramming vs time-sharing timeline with timer-interrupt lane.
9. **Figure 9** (§1.5) — dual-mode operation flow (user mode → trap/system call → kernel mode → return) plus privileged-instruction trap and system-call path.
10. **Figure 10** (§1.6) — program → process → resources pipeline with OS process-management jobs.
11. **Figure 11** (§1.8) — caching data migration disk → main memory → cache → register with write-back note.
12. **Figure 12** (§1.11) — computing environments summary (traditional, mobile, distributed, client–server, P2P, virtualisation, cloud, real-time embedded).

## Captioned tables (4) plus 1 uncaptioned
1. **Table 1** (§1.1) — the user view across computing contexts.
2. **Table 2** (§1.3) — processor architectures at a glance.
3. **Table 3** (Exam focus) — one-line definitions.
4. **Table 4** (Exam focus) — T/F trap patterns and reasoning.
- Uncaptioned `data-table` (§1.10) — kernel data structures summary.

## Worked examples (7 `#example` boxes)
1. Interrupt handling: tracing one disk read from request to resume — §1.2.
2. Reading the hierarchy numbers (64 GB vs 16 MB, disk vs register, 10-bit timer) — §1.2.2.
3. Per-byte interrupts vs DMA for a 4 KB block — §1.2.3.
4. Why N processors give less than N× throughput and what one failure costs — §1.3.
5. Programming a variable timer (10-bit/1 ms; 7 min = 420 ticks) — §1.5.
6. Average access time across the hierarchy with illustrative hit ratios (58.1 ns) — §1.8.
7. Protection vs security in one scenario — §1.9.

## Other template components
- **Definitions (3):** operating system (§1.1); interrupt/trap/system call (§1.2); multiprogramming vs time sharing (§1.4).
- **Keypoints (5):** kernel/system programs/applications/bootstrap (§1.1); privileged instructions (§1.5); thread PC count (§1.6); batch/time-sharing/real-time comparison (§1.11); Linux/GPL/BSD/Mac OS X (§1.12).
- **Pitfalls (4):** user program cannot switch itself to kernel mode (§1.5); virtual memory does not execute from outside memory (§1.7); caching vs buffering/spooling and SSD volatility boundary (§1.8); one-wrong-word T/F checklist (Exam focus).
- **Exam notes (9):** §1.1, §1.2, §1.3, §1.4, §1.5, §1.11, plus three paper-map boxes in Exam focus.
- **Source notes (13):** one at the end of every section 1.1–1.12 and one for Exam focus; each cites textbook printed pages (and figure numbers where used), Lecture 01 slide range, and Lab 1 where relevant.
- Local Typst helpers: `dbox`/`dcap`/`panel`/`tc`/`tier` for diagram panels and the hierarchy table; boxed layout helpers use the OS palette (`o-blue`, `o-green`, `o-warm`, `o-rust`).

## Verification
- Compiled with Typst 0.15.1, zero errors; `pdfinfo` reports 20 A4 pages (595.276 × 841.89 pts).
- Rendered with `pdftoppm -r 80 -png` and visually inspected cover (p. 1), contents (p. 2), §1.1 (p. 4), storage hierarchy and sync/async I/O (p. 7), architecture diagram (p. 9), multiprogramming/time-sharing diagram (p. 11), §1.5–1.6 (p. 13), §1.12/Exam focus start (p. 18), and Exam focus end (p. 20): diagrams, tables, callouts and equations render cleanly with no clipping.
- No shared-template files, `lib/*.typ`, `subjects/os/**`, indexes or other guides were modified; no commit or push performed.
- Worked-example numbers were checked with a Python script: cache EAT 58.1 ns and component split (50 / 4.75 / 1.584 / 0.4 / 0.9 ns, disk probability 1e-5); 4-CPU throughput 36.36 jobs/s vs 10 jobs/s (≈3.64×); 10/9 ≈ 1.111; 2¹⁰ = 1024; 64 GB / 16 MB = 4096; 5 ms / 0.5 ns = 10⁷; 4096 × 1 µs = 4.096 ms.

## Weak spots / caveats
- **Length vs suggested target:** 903 Typst lines against the ~350–600-line guideline, but 20 A4 pages sits inside the 12–22-page requirement. The extra length is mostly in diagram markup (12 figures) and the Exam focus tables.
- **Slide-number convention:** source notes cite Lecture 01 slide positions in the 58-slide PDF deck (e.g. "slides 11–24" for §1.2, "slides 45–56" for §1.11); the deck's own footer labels run 1.x and the extracted lecture text was no longer present in temp storage at final verification time, so slide ranges were not re-checked against footers.
- **Figure/table numbering in prose:** prose refers to diagrams by descriptive names (e.g. "Figure 2" in the §1.5 timer paragraph, "the box above") rather than every caption number; the 12 figure captions and 4 table captions are auto-numbered and verified in the PDF.
- **Illustrative numbers:** the hit ratios in the §1.8 cache example and the 4 KB DMA numbers in §1.2.3 are explicitly labelled illustrative; they are not textbook worked examples. Hierarchy speeds/bandwidths/sizes in Figure 5 are the textbook's 2012 values (Figure 1.11).
- **§1.10 short by design:** the section is coverage-exempt and reduced to one table with a brown-out note, as required.
- **Lab 1 scope:** only the OS definition/user-interface and Linux VM/WSL points are woven into §1.1 and §1.12; the Lab 1 Linux command table (clear, ls, grep, pipes, etc.) is a lab-sheet skill and is not reproduced as a guide table.
- **Exam alignment:** exam references are paraphrased patterns and paper names only (Midterm 2019, 2019b, 2021, 2022, 2026; Final 2023, 2024). Final 2025 is deliberately not cited as a published source. Midterm 2019 Q1's privileged-mode-switch item is noted as marked true by its answer key, consistent with the book's rule that switching *to kernel mode* is privileged.
- **Source availability:** the extracted textbook/lecture/Lab 1 files under `.../os_work/src/` were removed from temp storage before the final coverage write-up; section facts and page ranges come from the guide source notes verified during drafting, not from files present at final compile time.
