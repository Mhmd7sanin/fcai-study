# Chapter 2 — Operating-System Structures: coverage notes

Companion to `data/study-guides/os/pdfs/os-ch2-os-structures.pdf` (22 A4 pages at last compile; source `scripts/study-guide-generation/typst/os/os-ch2-os-structures.typ`, 1068 lines). Guide ID: `os-ch2-os-structures`.

Heading order: `== 2.1 Operating-System Services` → `== 2.2 User and Operating-System Interface` → `== 2.3 System Calls` → `== 2.4 Types of System Calls` → `== 2.5 System Programs` → `== 2.6 Operating-System Design and Implementation` → `== 2.7 Operating-System Structure` → `== 2.10 System Boot` → `== Exam focus`.

Sources used: Silberschatz *Operating System Concepts* 9e §2.1–2.7 and §2.10 (printed pp. 55–86 and 92–93; extracted text `C:/Users/LOQ/AppData/Local/Temp/opencode/os_work/src/book.txt`), Lecture 02 — Chapter 2 OS Structures (`.../src/lectures/Chapter 2 - OS Structures (1).txt`; deck slides 2.2–2.54), and the OS past-exam transcriptions (`C:/Users/LOQ/AppData/Local/Temp/opencode/os_work/src/exams/`: Midterm 2019 and answers, Midterm 2019b and answers, Midterm 2021 and answers, Midterm 2022 and answers, Final 2023 OCR, Final 2024 OCR). Template: `scripts/study-guide-generation/typst/lib/os.typ` (`os-guide-doc`, palette, `obox`, `opill`, `harr`, `varr`) plus `lib/guide.typ` (`definition`, `keypoint`, `example`, `exam-note`, `pitfall`, `source-note`, `diagram`, `data-table`, `code-block`, `stage`, `arrow`) and local helpers `bstep` / `down` for the boot sequence.

## Section-by-section coverage

### 2.1 Operating-System Services
- Two-class split with book wording: services *helpful to the user* vs services for *efficient operation of the system itself* (sharing resources among users and jobs).
- **Figure 1**: OS services map (after textbook Figure 2.1) — users → three user interfaces (GUI, batch, command line) → system calls bar → six blue user-oriented service cards (user interface, program execution, I/O operations, file-system manipulation, communications, error detection) and three warm system-oriented cards (resource allocation, accounting, protection and security) → OS → hardware.
- Prose bullets for all nine services with the textbook's detail: UI types; program termination normal/abnormal; why user programs cannot control I/O devices directly; file create/delete/search/list plus permission management; communications by shared memory vs message passing; error sources in CPU/memory, I/O devices, and user programs; resource allocation for CPU cycles/memory/storage vs request-and-release for I/O devices; accounting for billing or statistics; protection (controlled access, no interference) vs security (outsiders, authentication, network adapters).
- Definition box "Operating-system service"; worked example "Classifying day-to-day requests" (compiling/writing a file, CPU slice decision and accounting, illegal memory access).
- Keypoint: exact 6 + 3 split and the "program execution + resource allocation" trap. Pitfall: do not move resource allocation into the user list or error detection into the system list.
- Exam note: T/F and classification items (Midterm 2019 Q1, Final 2023 Q1). Source note §2.1, pp. 55–58; Lecture 02 slides 4–7.

### 2.2 User and Operating-System Interface
- The two fundamental interfaces (CLI / command interpreter / shell, GUI) plus the batch interface (commands and directives collected in files).
- Command interpreter: may be in the kernel or (Windows, UNIX) a special program started at logon; shells (Bourne, C, Bourne-Again, Korn); main function is to get and execute the next user-specified command.
- Worked example "Two ways a shell can implement `rm file.txt`": code built into the interpreter vs the command naming an external program found, loaded, and run (`rm` on UNIX), with the consequence that new commands need no shell change.
- GUI: window-and-menu system, desktop metaphor, icons, folders, menus; history (Xerox PARC early 1970s, Xerox Alto 1973, Apple Macintosh 1980s, Windows 1.0, Mac OS X Aqua, UNIX CDE/X-Windows/KDE/GNOME); touchscreen interfaces (gestures, simulated keyboard).
- **Figure 2**: CLI vs GUI interaction — side-by-side flows from "user types a command" → command interpreter → split into "built into the shell" / "system program" → system calls, and "user acts on the desktop" → desktop event loop → application or system program → system calls; band beneath with `stage` boxes System-call interface → Kernel → Hardware, caption stating both paths end at the same system calls.
- Choosing an interface: CLI efficiency and fast access, shell scripts for repetitive tasks, GUI intuitive/user-friendly, Windows vs Mac OS X vs UNIX/Linux defaults; user interface is far removed from system structure.
- Keypoint: interface design is not a direct function of the OS structure. Pitfall: interpreter not necessarily in the kernel; GUI vs CLI trade-off (do not claim GUI faster/more powerful).
- Exam note: Final 2024 Q1 main function of the command interpreter; Final 2023 Q2 GUI advantage = more intuitive and user-friendly; shells and batch as fill-ins. Source note §2.2, pp. 58–62; Lecture 02 slides 8–12.

### 2.3 System Calls
- Definition of system call: programming interface to OS services; routines written in C/C++ (assembly for hardware-level tasks); traps the processor into kernel mode.
- Worked file-copy sequence: full `#code-block` C program (`open` input, `open`/create output with `O_WRONLY | O_CREAT`, `read`/`write` loop, `close`, return) plus the prose ordering from textbook Figure 2.5 and the failure cases.
- Definition box "API and system-call interface": Windows API (Win32), POSIX API, Java API; `libc` as the C run-time support on UNIX/Linux; system-call numbers and dispatch table.
- Worked example `printf("Greetings")` → C library → `write()`; Windows `CreateProcess()` → `NTCreateProcess()`.
- Why APIs are preferred over direct system calls: portability, simplicity, correspondence. Standard `read()` signature `ssize_t read(int fd, void *buf, size_t count)` and its return values (bytes read, 0 EOF, −1 error).
- **Figure 3**: system-call flow (after Figures 2.6, 2.7, 2.17) — left request column: user program → API/system-call wrapper (call number, arguments, `trap`/`syscall`) → dashed user/kernel boundary → system-call interface dispatch table → OS kernel routine → hardware; right return column: status/return values back through the interface and a status arrow to the user; two-column grid with varr arrows and captions on each arrow.
- Pitfall: API function ≠ system call; dispatch mechanism ≠ API; hardware has two modes (user, kernel), not three.
- Three parameter-passing methods, each with prose and its own diagram:
  - **Figure 4** (registers): R1 call number, R2–R4 parameters, arrow to kernel reading registers; limited by register count.
  - **Figure 5** (block/table in memory): register X holds address of a 4-row parameter table, arrow to kernel following X; Linux and Solaris.
  - **Figure 6** (stack): program pushes param 3, 2, 1, orientation note, arrow to stack diagram and kernel popping; no limit on number or length of parameters.
- Unnumbered comparison `data-table` (Method / where parameters live / how the kernel gets them / limit).
- Worked example "Passing parameters for `read()`": how `fd`, `buf`, `count` would be passed by each of the three methods. Exam note with the full answer template for the three-methods essay (appears in Midterm 2019 Q2, Midterm 2019b Q3, Midterm 2021 Q3, Final 2023 Q4). Source note §2.3, pp. 62–66 (Figures 2.5–2.7, 2.17); Lecture 02 slides 13–19.

### 2.4 Types of System Calls
- **Table 1** (captioned `figure(kind: "table")`): six system-call types — what the calls do, Linux/UNIX examples, Windows examples — after textbook Figure 2.8 and the Windows/UNIX table: process control (`fork`, `exec`, `exit`, `wait` / `CreateProcess`, `ExitProcess`, `WaitForSingleObject`), file management (`open`, `read`, `write`, `close` / `CreateFile`, `ReadFile`, `WriteFile`, `CloseHandle`), device management (`ioctl`, `read`, `write` / `SetConsoleMode`, `ReadConsole`, `WriteConsole`), information maintenance (`getpid`, `alarm`, `sleep` / `GetCurrentProcessID`, `SetTimer`, `Sleep`), communications (`pipe`, `shm_open`, `mmap` / `CreatePipe`, `CreateFileMapping`, `MapViewOfFile`), protection (`chmod`, `umask`, `chown` / `SetFileSecurity`, `InitializeSecurityDescriptor`).
- Process control prose: normal/abnormal end, memory dump and debugger, transfer to command interpreter, error level; load/execute, create/terminate, attributes, wait/signal, allocate/free memory, locks.
- `fork`/`exec` `#code-block`: UNIX-style shell spawning `ls -l` (`fork`, child `execlp`, `_exit(127)`, parent `waitpid`); single-tasking MS-DOS (overwrites interpreter, reloads from disk) vs multitasking FreeBSD/UNIX (fork, exec, wait, exit with status code).
- File management bullets: create/delete/open/close/read/write/reposition/get-set attributes; directories; move/copy as extra calls or system programs.
- Device management bullets: request/release, read/write/reposition, attributes, attach/detach; unmanaged access hazard; UNIX merges files and devices (special file names).
- Information maintenance bullets: time/date, system data, process/file/device attributes; debugging via dump, single step, time profile.
- Communications bullets: message-passing model (connection open/close/accept, daemon wait, read/write message, mailbox, host/process IDs, good for small amounts and intercomputer) vs shared-memory model (create/attach, direct read/write, speed vs protection/synchronisation).
- Worked example "Matching a task to a system-call category" (six tasks mapped to categories and calls).
- Protection bullets: mechanism to control access; permission calls; allow/deny user; relevance beyond multiuser systems. Keypoint: memorise six categories in order with one real call each. Pitfall: system call vs system program; `read`/`write` intentionally appear under both file and device management.
- Exam note: Final 2023 Q2 `fork`/`exit`; matching and T/F on communication models vs device calls. Source note §2.4, pp. 66–73 (Figures 2.8–2.10 and Windows/UNIX table); Lecture 02 slides 20–25.

### 2.5 System Programs
- Definition: system programs / system utilities provide a convenient environment for program development and execution; some are user interfaces to system calls, others far more complex; hierarchy hardware → OS → system programs → application programs; user's view of the OS is defined by system and application programs, not system calls.
- **Table 2**: eight categories — file management, status information (including registry), file modification, programming-language support, program loading and execution, communications, background services (daemons/services/subsystems, launched at boot, user context), application programs (not part of the OS) — with what each provides.
- **Figure 7**: where system programs sit — vertical stack Application programs → System programs → System-call interface and library → OS kernel → Hardware, with a right-hand column giving the user view, programmer view, and kernel view (OS does not distinguish user from system programs).
- Worked example "The UNIX `cp` command: a system program over system calls": shell locates `cp`; `cp` parses arguments, `open`, loop `read`/`write`, closes, exits with status; compared with a shell built-in.
- Pitfall: system programs are user-mode, not system calls and not kernel code; daemons run in user context; applications are not part of the OS. Exam note: how to answer the "purpose of system programs" half of Final 2023 Q4. Source note §2.5, pp. 74–75; Lecture 02 slides 28–31.

### 2.6 Operating-System Design and Implementation
- Design goals split into user goals (convenient, easy to learn, reliable, safe, fast) and system goals (easy to design/implement/maintain, flexible, reliable, error-free, efficient); influenced by hardware and system type (VxWorks vs MVS); creative software-engineering task.
- **Figure 8**: design goals and the policy/mechanism split — two columns of goal boxes (blue user goals, warm system goals), then Policy (WHAT: time-slice length, I/O priority, scheduling table) "implemented by" Mechanism (HOW: timer interrupt and kernel switch code, general priority mechanism).
- Mechanisms and policies prose: definitions (mechanism = how, policy = what); timer example; priority example; flexibility when policies change by redefining parameters; microkernel extreme and Solaris loadable scheduling tables (time-sharing, batch, real-time, fair share); Windows opposite extreme (mechanism and policy together in the system), Mac OS X similar.
- Worked example "Mechanism versus policy in one sentence each" (timer, scheduling, Solaris).
- Implementation: assembly → Algol/PL/1 → C/C++ today; kernel lowest levels in assembly, main body in C, system programs in C/C++/Perl/Python/shell; portability payoff (MS-DOS assembly for 8088 vs Linux C on x86/SPARC/PowerPC); drawbacks (speed, storage) now minor; bottleneck routines can be replaced in assembly.
- Pitfall: policy = what, mechanism = how; separation is for maximum flexibility when policy changes. Exam note: Midterm 2019b Q4 (2 marks), Midterm 2021 Q1 "policy" definition, Final 2024 Q1 primary benefit. Source note §2.6, pp. 75–78; Lecture 02 slides 32–34.

### 2.7 Operating-System Structure
- Opening framing: (the textbook's) five structures — simple, layered, microkernel, modules, hybrid.
- Simple structure: MS-DOS written for most functionality in least space, not modular, poorly separated interfaces, applications can access I/O routines directly; Intel 8088 no dual mode/no hardware protection. **Figure 9**: MS-DOS four-layer stack (application program, resident system program, MS-DOS device drivers, ROM BIOS device drivers) with a side note "no clean layering".
- Traditional UNIX: system programs above the system-call interface and a monolithic kernel below; performance advantage (little overhead), maintenance difficulty; traces remain in UNIX/Linux/Windows. **Figure 10**: UNIX stack (users; shells and commands / compilers and interpreters; system libraries; dashed system-call interface; kernel box with signals, file system, CPU scheduling, swapping/block I/O, page replacement, demand paging, character I/O, terminal drivers, virtual memory; kernel interface to hardware; controller row) with a monolithic-kernel side note.
- Layered approach: Layer 0 = hardware, highest layer N = user interface; each layer is an abstract object (data structures + operations), layer M invokes only lower layers; information hiding; **Figure 11**: Layer N → N−1 → 2 → 1 → 0 stack with left-side "calls only to lower layers / each layer adds overhead" annotation and caption explaining the backing-store driver placement example.
- Layered advantages (simplicity of construction and debugging, verification layer by layer, information hiding) and disadvantages (difficulty defining layers, backing-store driver vs CPU scheduler dilemma, inefficiency from traversing layers and parameter modification at each layer; trend to fewer layers with more functionality).
- Worked example "Why debugging a layered system is easier" (layer 2 fault must be in layer 2).
- Microkernels: Mach at CMU mid-1980s; remove non-essential components to user space; minimal process/memory management plus communication facility; **Figure 12**: user-mode dashed box with application program, file system, device driver, IPC server; "messages" band; kernel-mode box with microkernel (minimal memory management, CPU scheduling, message passing); hardware bar. Benefits (easier to extend, easier to port, more reliable and secure) and performance detriment (message passing/mode switches); Windows NT history (first release layered microkernel, poor performance; NT 4.0 moved layers into kernel; XP more monolithic); examples Mach, Tru64 UNIX, Mac OS X/Darwin partly Mach, QNX Neutrino.
- Modules (loadable kernel modules): kernel core services + modules linked at boot or run time; no kernel recompile; resembles layered via protected interfaces but any module can call any other; resembles microkernel core but no message passing; **Figure 13**: Solaris organisation — core kernel box (with system-call interface note) surrounded by seven module boxes (scheduling classes, file systems, loadable system calls, STREAMS modules, executable formats, miscellaneous, device and bus drivers) and a note that any module can call any other; Linux uses LKMs for device drivers and file systems.
- Hybrid systems bullets: Linux/Solaris monolithic + modular; Windows largely monolithic + user-mode subsystems/personalities + dynamically loadable modules; Mac OS X layered (Aqua, application environments and services such as Cocoa/Java/QuickTime/BSD, kernel environment with Mach microkernel, BSD UNIX, I/O kit, kernel extensions); iOS built on Mac OS X with added features; Android uses modified Linux kernel + libraries + Dalvik VM.
- **Table 3** (captioned): comparison of five structures — core idea, strength, weakness, examples.
- Keypoint: one-line summary per structure. Pitfall: layered vs microkernel; kernel modules can be loaded into a running OS; MS-DOS is simple, not layered.
- Exam note: microkernels use message passing (Midterm 2021 Q1); layered topmost layer N = user interface, layer 0 = hardware (Final 2024 Q1); kernel-modules-can’t-be-loaded statement is the false option (Final 2023 Q2); hybrid all of Mac OS/Linux/Windows (Final 2024 Q1); kernel loaded first and stays in memory (Final 2023 Q2); essay advice for structure advantages/disadvantages.
- One-line out-of-syllabus note at the end: §2.8 Debugging and §2.9 Generation are excluded and not covered (no heading, no coverage section).
- Source note §2.7, pp. 78–86 (Figures 2.11–2.16); Lecture 02 slides 35–48.

### 2.10 System Boot
- Definition box "Booting and the bootstrap program": booting = starting the computer by loading the kernel; bootstrap program/loader locates kernel, loads it, starts it; PC two-step process firmware bootstrap → boot block → kernel.
- Reset event: CPU loads instruction register with a fixed predefined memory location; bootstrap stored in ROM because RAM state unknown, ROM needs no initialisation and is virus-resistant; ROM = firmware between hardware and software.
- Bootstrap tasks: diagnostics (power-on self-test), initialise CPU registers, device controllers, main memory; continue on pass.
- Two OS locations: in ROM/firmware (small systems, phones, tablets, consoles; EPROM read-only except explicit command; drawbacks: slower than RAM, expensive, small); on disk (Windows, Mac OS X, UNIX: firmware bootstrap runs diagnostics, reads block zero — boot block — executes it, it knows disk address/length of fuller bootstrap; GRUB example with kernel menu; disk-bound parts and OS changeable by writing disk; boot disk/system disk = disk with boot partition). Only when the full bootstrap loads the kernel and starts it is the system "running".
- **Figure 14**: six-stage boot sequence with numbered `bstep` rows and down arrows, colour-banded by mode: (1) power-on/reset (ROM), (2) BIOS/UEFI POST (firmware diagnostics), (3) bootloader/MBR (firmware → boot disk; reads fixed boot block, executes full bootloader e.g. GRUB), (4) kernel load (disk → RAM, jumps to entry point), (5) init/systemd as PID 1 (mounts file systems, starts services/daemons), (6) login/shell or GUI (user mode). Caption ties steps 1–4 to the textbook two-step bootstrap and notes BIOS/UEFI, MBR, GRUB, init/systemd as standard concrete realisations.
- Worked example "Tracing the first seconds after pressing the power button" — walks all six stages in prose.
- Pitfall: system boot ≠ system generation (SYSGEN); bootstrap is not the kernel and does not run in user mode; MBR read at fixed location while kernel found via file system by the full bootstrap loader.
- Exam note: Midterm 2022 Q2 EPROM bootstrap on power-up/reboot; Final 2023 Q2 system boot loads the OS; Final 2023 Q1 kernel loaded first and stays in memory. Source note §2.10, pp. 92–93; Lecture 02 slide 54.

### Exam focus
- Intro: Chapter 2 appears as midterm 3-mark essays (three parameter-passing methods in 2019, 2019b, 2021; mechanism vs policy in 2019b) plus T/F and MCQ items; Final 2023 Q4 = 6-mark essay combining purposes of system calls, system programs, and the three parameter-passing methods; Final 2023 and Final 2024 objective sections test the rest.
- **Table 4** "Historical exam map — objective items": 16 rows across Midterm 2019 Q1, Midterm 2021 Q1 (three items), Midterm 2022 Q2, Final 2023 Q1 (two), Final 2023 Q2 (four), Final 2024 Q1 (four) — what is tested and the answer with reason.
- **Table 5** "Historical exam map — written questions": Midterm 2019 Q2 (3), Midterm 2019b Q3 (3), Midterm 2019b Q4 (2), Midterm 2021 Q3 (3), Final 2023 Q4 (6), Final 2024 Q1 (30-mark MCQ section) — what is asked and where the model answer lives.
- Worked example "Final 2023 Q4 style — full model answer": numbered model answer for purpose of system calls (≈2 marks), purpose of system programs (≈2 marks), three parameter-passing methods (≈2 marks).
- Exam note: "How to answer the three-methods question" — exactly three numbered points (name, where parameters live, how kernel gets them) + closing sentence on no limit for block and stack; add sketches if allowed.
- Exam note: "How to answer purpose of system calls vs purpose of system programs" — two separated paragraphs + linking sentence, with the content checklist for each side and suggestion to use a comparison table.
- **Table 6**: System call vs System program comparison — What it is, Where it runs, Who invokes it, Examples, Relationship.
- **Table 7** "Rapid-check statements": 12 T/F statements with why, phrased in the style of the objective sections (paraphrased, not quoted verbatim).
- Keypoint "Numbers to have ready": 6 + 3 services · 3 common APIs · 3 parameter methods · 6 system-call categories · 7 system-program categories · 2 modes · 5 OS structures.
- Pitfall "three traps that cost the most marks": misclassifying resource allocation; calling modules "layered" or saying modules cannot load at run time; confusing booting with system generation (plus `fork`/`exec`/`exit`).
- Source note: exam map compiled from Midterm 2019, Midterm 2019b, Midterm 2021, Midterm 2022, Final 2023, Final 2024; statements paraphrased rather than quoted verbatim.

## Diagrams (all original Typst, captioned via `#diagram`, 14 total)
1. **Figure 1** (§2.1) — operating-system services map: users → three UIs → system calls → six user-oriented service cards + three system-oriented service cards → OS → hardware.
2. **Figure 2** (§2.2) — CLI vs GUI interaction: shell path (command → interpreter → built-in / system program → system calls) beside desktop path (pointer/touch → event loop → application → system calls), with a bottom stage strip System-call interface → Kernel → Hardware.
3. **Figure 3** (§2.3) — system-call flow with user/kernel mode boundary: user program → API/wrapper → dashed mode band → dispatch table → kernel routine → hardware, with return-path column and arrow labels.
4. **Figure 4** (§2.3) — parameter passing by registers: R1 call number, R2–R4 parameters → kernel reads registers.
5. **Figure 5** (§2.3) — parameter passing by block/table: register X holds table address, memory table param 1…N → kernel follows X.
6. **Figure 6** (§2.3) — parameter passing by stack: program pushes param 3/2/1, stack diagram → OS pops.
7. **Figure 7** (§2.5) — system programs layer stack (applications → system programs → system-call interface → kernel → hardware) with user/programmer/kernel view column.
8. **Figure 8** (§2.6) — design goals (user vs system) and Policy (what) implemented by Mechanism (how).
9. **Figure 9** (§2.7.1) — MS-DOS simple structure: application program / resident system program / MS-DOS device drivers / ROM BIOS device drivers.
10. **Figure 10** (§2.7.1) — traditional UNIX monolithic kernel: user/system-program layers, system-call interface, one kernel level of functional pills, hardware interface, controllers.
11. **Figure 11** (§2.7.2) — layered OS: Layer N (user interface) → N−1 → 2 → 1 → Layer 0 (hardware), with "calls only to lower layers / each layer adds overhead" annotation.
12. **Figure 12** (§2.7.3) — microkernel: user-mode servers (application, file system, device driver, IPC), messages band, kernel-mode microkernel (memory management, CPU scheduling, message passing), hardware.
13. **Figure 13** (§2.7.4) — loadable kernel modules, Solaris organisation: core kernel box with seven module boxes (scheduling classes, file systems, loadable system calls, STREAMS modules, executable formats, miscellaneous, device and bus drivers) and "any module can call any other" note.
14. **Figure 14** (§2.10) — boot sequence: six numbered stages Power-on → POST → Bootloader/MBR → Kernel load → init/systemd → login, colour-banded by firmware/disk/kernel/user mode.

## Captioned tables (7) + inline tables (1)
1. **Table 1** (§2.4) — six system-call types with what they do, Linux/UNIX examples, Windows examples.
2. **Table 2** (§2.5) — eight categories of system programs.
3. **Table 3** (§2.7) — comparison of simple/monolithic, layered, microkernel, modules, hybrid structures.
4. **Table 4** (Exam focus) — objective-items exam map (16 rows).
5. **Table 5** (Exam focus) — written-questions exam map (6 rows).
6. **Table 6** (Exam focus) — system call vs system program comparison.
7. **Table 7** (Exam focus) — 12 rapid-check T/F statements.
- Unnumbered inline table (§2.3): the three parameter-passing methods compared by location, how the kernel reads them, and limit.

## Worked examples (10 `#example` boxes)
1. Classifying day-to-day requests (§2.1).
2. Two ways a shell can implement `rm file.txt` (§2.2).
3. `printf()` is a library call; `write()` is the system call (§2.3).
4. Passing parameters for `read()` (§2.3).
5. Matching a task to a system-call category (§2.4).
6. The UNIX `cp` command: system program over system calls (§2.5).
7. Mechanism versus policy in one sentence each (§2.6).
8. Why debugging a layered system is easier (§2.7).
9. Tracing the first seconds after pressing the power button (§2.10).
10. Final 2023 Q4 style — full model answer (Exam focus).

## Exam-note boxes (10)
- §2.1: T/F and classification items (Midterm 2019 Q1, Final 2023 Q1).
- §2.2: command interpreter (Final 2024 Q1), GUI advantage (Final 2023 Q2), shells/batch fill-ins.
- §2.3: the three parameter-passing methods essay — answer template (Midterm 2019 Q2, 2019b Q3, 2021 Q3, Final 2023 Q4).
- §2.4: `fork`/`exit` (Final 2023 Q2), category matching, communication vs device calls.
- §2.5: purpose of system programs half of Final 2023 Q4.
- §2.6: mechanism vs policy (Midterm 2019b Q4, Midterm 2021 Q1, Final 2024 Q1).
- §2.7: microkernel message passing; layered layer order; kernel modules; hybrid; kernel loaded first.
- §2.10: EPROM bootstrap (Midterm 2022 Q2); system boot (Final 2023 Q2); kernel first (Final 2023 Q1).
- Exam focus: how to answer the three-methods question.
- Exam focus: how to answer "purpose of system calls vs purpose of system programs".

## Other template components
- **Definitions (4):** operating-system service (§2.1); system call (§2.3); API and system-call interface (§2.3); booting and the bootstrap program (§2.10).
- **Keypoint boxes (5):** §2.1 (6 + 3 split); §2.2 (interface design vs OS structure); §2.4 (six categories with one call each); §2.7 (one line per structure); Exam focus (numbers to have ready).
- **Pitfall boxes (9):** §2.1 (service classification); §2.2 (interpreter not in kernel; GUI vs CLI); §2.3 (API ≠ system call; two modes); §2.4 (system call vs system program); §2.5 (system programs are user-mode); §2.6 (policy vs mechanism); §2.7 (layered vs microkernel; modules; MS-DOS); §2.10 (boot vs system generation); Exam focus (three costliest traps).
- **Code blocks (2):** C file-copy sequence (`open`/`read`/`write`/`close`, §2.3) and UNIX `fork`/`exec` loop (§2.4).
- **Source notes (9):** one at the end of each of the eight content sections and one for Exam focus; page numbers are the textbook's printed pages.

## Verification
- Compiled with Typst 0.15.1, zero errors; `pdfinfo` reports 22 A4 pages; rendered all 22 pages with `pdftoppm -r 75 -png` and visually inspected cover, TOC, service map, CLI/GUI + stage strip, system-call flow, parameter-passing diagrams and table, six-call table page, structure diagrams, module/hybrid page, boot sequence, and Exam focus tables.
- No shared-template files were modified; the source is the only Typst file changed for this chapter.
- Diagram counts, heading order, and source notes were re-checked with grep against the source file after the final compile.

## Weak spots / caveats
- **Length vs target:** 22 A4 pages (upper edge of the 12–22 target) and 1068 lines of Typst (the brief's rough 350–600-line guidance is exceeded because of the 14 required diagrams, 7 tables, and verbose layout markup). Body typography is tightened to 9.6 pt / leading 0.56em / spacing 0.72em, and one midterm 2019b context-switch item was dropped from the objective exam table to keep the guide within 22 pages; content itself is not padded.
- **Boot diagram realisation details:** BIOS/UEFI, POST, MBR, GRUB, init/systemd and login are the standard modern realisations of the textbook's generic two-step bootstrap; the source note and figure caption explicitly mark them as such, not as textbook statements. The textbook's §2.10 (pp. 92–93) is the sole printed source for the boot content.
- **Lecture slide pages:** the lecture extract (`Chapter 2 - OS Structures (1).txt`) carries slide labels 2.2–2.54; lecture figures are captions only in the extract, so all diagram geometry is an original redraw (labelled "based on textbook Figure X" where relevant).
- **Hybrid systems detail:** Mac OS X internals (Aqua, Cocoa, Java, QuickTime, BSD, Mach, I/O kit, kernel extensions), iOS layering, and Android/Dalvik come from the §2.7.5 textbook hybrid-systems passage and the Lecture 02 slides; they are summarised rather than drawn as a separate diagram (Table 3 covers them).
- **Out of syllabus:** §2.8 Operating-System Debugging and §2.9 Operating-System Generation are excluded. They carry no heading and no coverage section; a single one-line note at the end of §2.7 states the exclusion. SYSGEN is mentioned only inside the §2.10 pitfall to contrast it with booting.
- **Final 2024 Q1 layering options:** the OCR of the Final 2024 layered-OS MCQ had garbled option letters; the guide states the standard textbook fact (Layer 0 = hardware, topmost layer N = user interface) rather than quoting the option letter.
- **Midterm 2019b context-switch item:** one objective row (context-switch overhead, Chapter 3 material) from Midterm 2019b Q2 was removed during the page-count trim; it is not Chapter 2 content and is not needed for this guide.
- **Final 2025** is not cited anywhere; all exam references are limited to Midterm 2019, Midterm 2019b, Midterm 2021, Midterm 2022, Final 2023, and Final 2024.
