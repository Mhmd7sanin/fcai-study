#import "../lib/os.typ": *

#show: os-guide-doc.with(
  chapter-label: "Chapter 3",
  title: "Processes",
  range: "Sections 3.1–3.6",
  description: "From the program-in-execution model and its five-state life cycle to scheduling queues, fork/exec/wait, and the IPC mechanisms that let processes cooperate.",
  lectures: "Lecture 03",
  exam-matters: "Process states and what triggers each transition are a recurring essay (Midterm 2019b Q5; Midterm 2026 Q2). Every paper also tests PCB contents, the three schedulers, context switching, zombie vs orphan processes, fork-counting trees, and the two IPC models with direct vs indirect naming — expect T/F and MCQ items on exactly these definitions.",
)

// ---- local helpers ----------------------------------------------------------
#let dtable(caption: none, columns: auto, header: (), rows: ()) = figure(
  kind: "table",
  supplement: [Table],
  caption: caption,
  data-table(columns: columns, header: header, rows: rows),
)

#let sm(txt) = text(font: "DejaVu Sans", size: 6.9pt, fill: o-muted)[#txt]
#let xnote(txt) = text(font: "DejaVu Sans", size: 7pt, fill: o-muted)[#txt]

// =============================================================================
== 3.1 Process Concept

A *process* is a program in execution. A batch system executes *jobs*; a time-shared system has user *programs* or *tasks*, and the textbook uses the terms job and process almost interchangeably. One program can be several processes: several users running the same program, or one user opening several copies of a browser, are separate processes whose text sections are equivalent while their data, heap and stack sections differ. The OS itself is also a collection of processes: system processes execute system code and user processes execute user code.

#definition(title: "Process")[
  A *process* is a program in execution; process execution must progress in sequential fashion. A program by itself is not a process: a program is a *passive* entity (an executable file stored on disk), whereas a process is an *active* entity with a program counter specifying the next instruction to execute and a set of associated resources. A program becomes a process when its executable file is loaded into memory — for example by double-clicking its icon or by typing its name on the command line.
]

=== What is inside a process

A process is more than its program code. The textbook lists these parts:

- *Text section* — the program code itself.
- *Data section* — global variables.
- *Heap* — memory allocated dynamically during run time (`malloc`, `new`).
- *Stack* — temporary data: function parameters, return addresses and local variables.
- *Current activity* — the program counter and the contents of the processor's registers.

#diagram(caption: [Process in memory (after Figure 3.1). Addresses run from 0 at the bottom to `max` at the top; the stack and the heap grow toward each other through the free gap.])[
  #grid(
    columns: (auto, 1fr, 1.35fr),
    column-gutter: 7pt,
    row-gutter: 2.5pt,
    align: (right + horizon, center + horizon, left + horizon),
    [#sm[max]],
    block(width: 100%, height: 46pt, fill: o-blue-soft, stroke: 0.7pt + o-blue, radius: 2pt)[#align(center + horizon)[#text(font: "DejaVu Sans", size: 7.8pt, weight: "bold", fill: o-blue)[stack]]],
    [#sm[function parameters, return addresses, local variables — grows downward]],
    [],
    block(width: 100%, height: 28pt, stroke: (paint: o-muted, thickness: 0.5pt, dash: "dashed"), radius: 2pt)[#align(center + horizon)[#text(font: "DejaVu Sans", size: 7pt, fill: o-muted)[stack ↓            ↑ heap]]],
    [],
    [],
    block(width: 100%, height: 34pt, fill: o-warm, stroke: 0.7pt + o-rust, radius: 2pt)[#align(center + horizon)[#text(font: "DejaVu Sans", size: 7.8pt, weight: "bold", fill: o-rust)[heap]]],
    [#sm[memory allocated dynamically at run time (`malloc`, `new`) — grows upward]],
    [],
    block(width: 100%, height: 20pt, fill: o-green-soft, stroke: 0.7pt + o-green, radius: 2pt)[#align(center + horizon)[#text(font: "DejaVu Sans", size: 7.8pt, weight: "bold", fill: o-green)[data]]],
    [#sm[global variables]],
    [#sm[0]],
    block(width: 100%, height: 20pt, fill: o-blue-soft, stroke: 0.7pt + o-blue, radius: 2pt)[#align(center + horizon)[#text(font: "DejaVu Sans", size: 7.8pt, weight: "bold", fill: o-blue)[text]]],
    [#sm[program code (instructions)]],
  )
]

=== Process states

As a process executes, it changes state; the state is defined in part by the current activity of the process. Every system has these five states (the names vary across operating systems):

- *New* — the process is being created.
- *Ready* — the process is waiting to be assigned to a processor.
- *Waiting* — the process is waiting for some event to occur, such as an I/O completion or the reception of a signal.
- *Running* — instructions are being executed.
- *Terminated* — the process has finished execution.

Only *one* process can be running on any processor at any instant; many processes may be ready and waiting. The state diagram is the single most examined diagram in this chapter.

#diagram(caption: [Process state diagram (after Figure 3.2). The six transitions and their trigger labels: *admitted*, *scheduler dispatch*, *interrupt*, *I/O or event wait*, *I/O or event completion*, *exit*.])[
  #grid(
    columns: (auto, 1fr, auto, 1fr, auto, 1fr, auto),
    column-gutter: 2pt,
    row-gutter: 3pt,
    align: horizon,
    state-node("New", sub: "being created"),
    harr(label: "admitted"),
    state-node("Ready", sub: "waiting for a processor", fill: o-warm, sc: o-rust),
    harr(label: "scheduler dispatch"),
    state-node("Running", sub: "instructions being executed", fill: o-green-soft, sc: o-green),
    harr(label: "exit"),
    state-node("Terminated", sub: "finished execution"),
    [], [], [], align(center)[#text(font: "DejaVu Sans", size: 7pt, fill: o-rust)[← interrupt]], [], [], [],
    [], [], [], [], varr(label: "I/O or event wait"), [], [],
    [], [], [],
    align(right)[#text(font: "DejaVu Sans", size: 7pt, fill: o-rust)[I/O or event completion ↖]],
    state-node("Waiting", sub: "waiting for an event", fill: o-warm, sc: o-rust), [], [],
  )
  #ocap[Read the labels as triggers: admitted (long-term scheduler) · scheduler dispatch (short-term scheduler) · interrupt (e.g. time slice expires) · I/O or event wait · I/O or event completion · exit.]
]

#keypoint[
  Notice the asymmetry: a process enters *Running* only from *Ready* (scheduler dispatch) and leaves it three ways — back to *Ready* on an interrupt, to *Waiting* on an I/O or event wait, or to *Terminated* on exit. A *Waiting* process must pass through *Ready* before it can run again; there is no Waiting → Running arrow.
]

#pitfall[
  *Ready vs Waiting.* A ready process *could* run but is waiting for the CPU; a waiting process *cannot* run until its event occurs (I/O completion, a signal, a child's termination). Midterm 2022 T/F #8 defines the ready state as "waiting for some events to occur" — that is the definition of *waiting*, so the statement is false.
]

=== Process control block (PCB)

#definition(title: "Process control block (PCB)")[
  Each process is represented in the operating system by a *process control block (PCB)*, also called a task control block. It is the repository for any information that may vary from process to process — process state, program counter, CPU registers, scheduling and memory-management data, accounting data and I/O status.
]

#dtable(
  caption: [The seven fields of a process control block (Figure 3.3 / §3.1.3).],
  columns: (1.15fr, 2.2fr, 1.45fr),
  header: ("PCB field", "What it stores", "Why it matters"),
  rows: (
    ([Process state], [new, ready, running, waiting, terminated, halted, …], [Updated at every state transition]),
    ([Program counter], [Address of the next instruction to execute for this process], [Must be saved when an interrupt occurs]),
    ([CPU registers], [Accumulators, index registers, stack pointers, general-purpose registers, condition codes], [Saved together with the program counter so the process can resume correctly]),
    ([CPU-scheduling information], [Process priority, pointers to scheduling queues, other scheduling parameters], [Used by the scheduler (Chapter 6)]),
    ([Memory-management information], [Base and limit registers, page tables or segment tables], [Depends on the memory system used (Chapter 8)]),
    ([Accounting information], [CPU time used, clock time elapsed since start, time limits, account and job numbers], [Statistics and limits]),
    ([I/O status information], [I/O devices allocated to the process, list of open files], [Restored so I/O and files continue correctly]),
  ),
)

In Linux the PCB is the C structure `task_struct` (in `<linux/sched.h>`): fields include `long state`, `struct sched_entity se`, `struct task_struct *parent`, `struct list_head children`, `struct files_struct *files` and `struct mm_struct *mm`. All active processes sit on a doubly linked list of `task_struct`, and the kernel keeps a pointer `current` to the process currently executing, so changing a state is simply `current->state = new_state;`.

=== Threads

The process model above shows a process with a single thread of execution. Most modern operating systems extend the process concept so that a process can have *multiple threads of execution* and perform more than one task at a time — especially beneficial on multicore systems. On a system that supports threads, the PCB is expanded to include information for each thread.

Lab 2 defines a *thread* as the smallest executable unit of a process: a single process can have multiple threads sharing the process's memory, each having its own task and execution path. Lab 2 also distinguishes *concurrent* programming (processes or threads overlap in time; execution need not happen at the same physical instant) from *parallel* programming (execution at the same instant). In Java, a thread is defined either by implementing the `Runnable` interface or by extending the `Thread` class; `start()` creates the new thread of execution, while calling `run()` directly would just run it on the current thread. `join()` makes one thread wait for the completion of another, `sleep(ms)` suspends it, `interrupt()` signals it to stop what it is doing, `isAlive()` tests whether it is still running, `yield()` lets other threads run, and `setPriority()` changes its priority.

#dtable(
  caption: [Processes versus threads: textbook §3.1.4 combined with Lab 2 (Threads).],
  columns: (1.05fr, 1.8fr, 1.95fr),
  header: ("Aspect", "Process", "Thread (Lab 2)"),
  rows: (
    ([Definition], [A program in execution; the unit of resource allocation and protection], [The smallest executable unit of a process; several threads in one process share its memory, each with its own task and execution path]),
    ([Memory], [Own address space: text, data, heap and stack; after `fork()` the child has a copy of the parent's address space], [All threads of the process share the process's code, data, heap and open files]),
    ([Program counter and registers], [One program counter and register set per process, saved in the PCB on a context switch], [Each thread has its own program counter, registers and stack; the PCB is expanded to include per-thread information]),
    ([Creation and switching cost], [Heavier: `fork()` copies the address space; a process context switch saves the old context and loads a different one], [Lighter: `start()` creates a new thread inside the same address space, so a thread switch stays within one address space]),
    ([Communication], [Requires an IPC mechanism: shared memory or message passing (§3.4)], [Through shared variables in the common address space — still requires synchronization (Chapter 5)]),
    ([Fault isolation], [One process crashing does not normally bring down another], [A faulty thread can bring down the whole process because all threads share its address space]),
    ([Lab 2 API (Java)], [A Java program runs as one process inside the JVM], [`Runnable` or `extends Thread`; `start()`, `sleep()`, `interrupt()`, `isAlive()`, `join()`, `yield()`, priority constants `MIN_PRIORITY`, `NORM_PRIORITY`, `MAX_PRIORITY`]),
  ),
)

#code-block("class Worker extends Thread {            /* Lab 2: define a thread by extending Thread */\n    public void run() {\n        System.out.println(\"worker running\");\n    }\n    public static void main(String[] args) throws Exception {\n        Worker t1 = new Worker();\n        t1.start();                        /* start() -> run() executes in a new thread */\n        t1.join();                         /* main thread waits for t1 to finish */\n        System.out.println(\"main continues\");\n    }\n}", lang: "java")

In C the same create/join pattern is provided by the POSIX thread library (Lab 2 itself teaches the Java API above):

#code-block("#include <pthread.h>\nvoid *worker(void *arg) { printf(\"worker running\\n\"); return NULL; }\nint main(void) {\n    pthread_t t1;\n    pthread_create(&t1, NULL, worker, NULL);   /* equivalent of start() */\n    pthread_join(t1, NULL);                    /* equivalent of join()  */\n    return 0;\n}", lang: "c")

#exam-note[
  A multi-threaded process does *not* have one program counter for all its threads: each thread has its own program counter, registers and stack. Midterm 2022 T/F #6 ("The multi-threaded process has one program counter for all its threads") is therefore *false*. Midterm 2021 Q1.1 asks which part holds function parameters, return addresses and local variables — the *stack*.
]

#source-note[Sources: Silberschatz 9e §3.1 pp. 105–110 · Lecture 03 slides 4–11 (deck labels 3.4–3.11) · Lab 2 — Threads (1).pdf, Theoretical part and "Joining a thread".]

// =============================================================================
== 3.2 Process Scheduling

The objective of *multiprogramming* is to have some process running at all times, to maximize CPU utilization. The objective of *time sharing* is to switch the CPU among processes so frequently that users can interact with each program while it is running. To meet these objectives the *process scheduler* selects an available process for execution on the CPU. On a single-processor system there is never more than one running process; the others wait until the CPU is free and can be rescheduled.

=== Scheduling queues

- *Job queue* — the set of *all* processes in the system. As processes enter the system they are put into the job queue.
- *Ready queue* — the set of processes residing in main memory that are ready and waiting to execute. It is generally stored as a linked list: a queue header holds pointers to the first and last PCBs, and each PCB has a pointer field to the next PCB.
- *Device queue* — the list of processes waiting for a particular I/O device. Each device has its own device queue.

#diagram(caption: [Ready queue and device queues (after Figure 3.5). Each queue is a linked list of PCBs; the queue header keeps `head` and `tail` pointers, and each PCB stores a pointer to the next PCB (its `next` field).])[
  #let qbox(id, state) = box(width: 48pt, inset: (x: 3pt, y: 3pt), radius: 2pt, stroke: 0.7pt + o-blue, fill: o-blue-soft)[
    #align(center)[#text(font: "DejaVu Sans", size: 7.2pt, weight: "bold", fill: o-blue)[PCB #id] \
      #text(size: 6.4pt, fill: o-muted)[#state] \
      #text(size: 6.4pt, fill: o-muted)[next •]]
  ]
  #let qhead(name) = box(width: 86pt, inset: (x: 4pt, y: 3pt), radius: 2pt, stroke: 0.7pt + o-muted, fill: white)[
    #align(center)[#text(font: "DejaVu Sans", size: 7.1pt, weight: "bold")[#name] \
      #text(size: 6.2pt, fill: o-muted)[head •  tail •]]
  ]
  #let qrow(name, state, ids) = {
    let cells = (qhead(name), harr())
    if ids.len() == 0 {
      cells.push(text(size: 7pt, fill: o-muted)[(empty)])
    } else {
      for id in ids {
        cells.push(qbox(id, state))
        cells.push(harr())
      }
      cells.push(text(size: 7pt, fill: o-muted)[null])
    }
    while cells.len() < 9 { cells.push([]) }
    cells
  }
  #grid(
    columns: (auto, auto, 1fr, auto, 1fr, auto, 1fr, auto, auto),
    column-gutter: 3pt,
    row-gutter: 5pt,
    align: horizon,
    ..qrow("ready queue", "ready", ("7", "2")),
    ..qrow("disk unit 0", "waiting", ("3", "14", "6")),
    ..qrow("mag tape unit 0", "", ()),
    ..qrow("terminal unit 0", "waiting", ("5")),
  )
]

A new process is initially put in the ready queue. Once it is allocated the CPU and is executing, one of several events can occur:

+ The process issues an I/O request and is placed in an I/O queue.
+ The process creates a new child process and waits for the child's termination.
+ The process is removed forcibly from the CPU as a result of an interrupt and is put back in the ready queue.

In the first two cases the process eventually switches from *waiting* to *ready* and is put back in the ready queue. It continues this cycle until it terminates, at which time it is removed from all queues and its PCB and resources are deallocated.

=== Schedulers

#dtable(
  caption: [Long-term, short-term and medium-term schedulers compared (§3.2.2).],
  columns: (0.85fr, 0.95fr, 2.35fr, 1.25fr),
  header: ("Scheduler", "Also called", "What it does", "Frequency"),
  rows: (
    ([*Long-term*], [Job scheduler], [Selects processes from the pool on disk and loads them into memory for execution; controls the *degree of multiprogramming* (the number of processes in memory); aims for a good mix of I/O-bound and CPU-bound processes], [Infrequent — seconds or minutes may pass; may be slow]),
    ([*Short-term*], [CPU scheduler], [Selects from among the processes that are ready to execute and allocates the CPU to one of them], [Very frequent — at least once every 100 ms; must be fast]),
    ([*Medium-term*], [Swapping scheduler], [Removes a process from memory and stores it on disk (*swap out*), then later brings it back (*swap in*) to continue where it left off; this is *swapping*], [As needed, to reduce multiprogramming, improve the process mix, or free memory]),
  ),
)

Its frequency of execution is the primary distinction between the long-term and short-term schedulers. The long-term scheduler controls the *degree of multiprogramming* — the number of processes in memory. If that degree is stable, the average rate of process creation equals the average departure rate, so the long-term scheduler may be invoked only when a process leaves the system. Some time-sharing systems (UNIX, Windows) have no long-term scheduler or only a minimal one and simply put every new process in memory for the short-term scheduler.

Processes are described as either:

- *I/O-bound process* — spends more time doing I/O than computations; many short CPU bursts.
- *CPU-bound process* — spends more time doing computations; few very long CPU bursts.

The long-term scheduler should select a good process mix. If all processes are I/O-bound the ready queue will almost always be empty and the short-term scheduler will have little to do; if all processes are CPU-bound the I/O waiting queue will almost always be empty and devices will go unused. Best performance comes from a combination of the two.

#example(title: "The cost of a scheduling decision")[
  The short-term scheduler typically runs at least once every 100 milliseconds. If it takes 10 ms to decide which process to run and the chosen process then runs for 100 ms, the fraction of CPU time spent on scheduling itself is $10 \/ (100 + 10) = 10 \/ 110 approx 9.1%$. That is why the short-term scheduler "must be fast" and why the long-term scheduler, invoked only every few seconds or minutes, "can afford to take more time to decide".
]

=== Context switch

#definition(title: "Context switch")[
  Switching the CPU to another process requires performing a *state save* of the current process and a *state restore* of a different process; this task is known as a *context switch*. The kernel saves the context of the old process in its PCB and loads the saved context of the new process scheduled to run.
]

The context of a process is represented in its PCB: the value of the CPU registers, the process state and memory-management information. *Context-switch time is pure overhead*, because the system does no useful work while switching. Typical switching speed is a few milliseconds, depending on memory speed, the number of registers that must be copied, the existence of special instructions (for example the Sun UltraSPARC's multiple register sets, where a switch only changes the pointer to the current register set), and on how complex the OS and its memory-management scheme are.

#diagram(caption: [Context switch from process P0 to process P1 (after Figure 3.4). The CPU is idle for user processes while the kernel saves P0's state and reloads P1's state from its PCB.])[
  #grid(
    columns: (1fr, 1.25fr, 1fr),
    column-gutter: 8pt,
    row-gutter: 3pt,
    align: horizon,
    obox("process P0", "executing", fill: o-green-soft, sc: o-green, w: 100%),
    opill("interrupt or system call"),
    obox("process P1", "idle", fill: white, sc: o-muted, w: 100%),
    [],
    block(width: 100%, inset: (x: 6pt, y: 3pt), radius: 2pt, fill: o-blue-soft, stroke: 0.6pt + o-blue)[#align(center)[#text(font: "DejaVu Sans", size: 7.1pt, fill: o-blue)[*kernel:* save state into PCB0]]],
    [],
    [],
    varr(),
    [],
    [],
    block(width: 100%, inset: (x: 6pt, y: 3pt), radius: 2pt, fill: o-green-soft, stroke: 0.6pt + o-green)[#align(center)[#text(font: "DejaVu Sans", size: 7.1pt, fill: o-green)[*kernel:* reload state from PCB1]]],
    [],
    obox("process P0", "idle", fill: white, sc: o-muted, w: 100%),
    [],
    obox("process P1", "executing", fill: o-green-soft, sc: o-green, w: 100%),
    [],
    opill("interrupt or system call", fill: o-green-soft, sc: o-green),
    [],
    [],
    block(width: 100%, inset: (x: 6pt, y: 3pt), radius: 2pt, fill: o-green-soft, stroke: 0.6pt + o-green)[#align(center)[#text(font: "DejaVu Sans", size: 7.1pt, fill: o-green)[*kernel:* save state into PCB1]]],
    [],
    [],
    varr(),
    [],
    [],
    block(width: 100%, inset: (x: 6pt, y: 3pt), radius: 2pt, fill: o-blue-soft, stroke: 0.6pt + o-blue)[#align(center)[#text(font: "DejaVu Sans", size: 7.1pt, fill: o-blue)[*kernel:* reload state from PCB0]]],
    [],
    obox("process P0", "executing", fill: o-green-soft, sc: o-green, w: 100%),
    [],
    obox("process P1", "idle", fill: white, sc: o-muted, w: 100%),
  )
]

#pitfall[
  *Context switch ≠ useful work.* While a context switch is in progress the CPU does not execute any user process: context-switch time is overhead (Midterm 2019b Q2.2 is *true*; Midterm 2026 Q1.8 is the same idea). What must be saved? Both the contents of the registers and the program counter (Final 2024 Q1.46: "both (a) and (b)").
]

#source-note[Sources: Silberschatz 9e §3.2 pp. 110–115 · Lecture 03 slides 12–18 (deck labels 3.14–3.21).]

// =============================================================================
== 3.3 Operations on Processes

The processes in most systems can execute concurrently and may be created and deleted dynamically, so the system must provide mechanisms for *process creation* and *process termination*.

=== Process creation

During execution a process may create several new processes. The creating process is called a *parent process*, and the new processes are its *children*; each child may in turn create more processes, forming a *tree of processes*. Most operating systems (UNIX, Linux, Windows) identify processes by a unique *process identifier (pid)*, typically an integer that can be used as an index to access a process's attributes inside the kernel.

The textbook's Linux example: `init` (pid 1) is the root parent of all user processes. It creates processes such as `login`, `kthreadd` (which creates kernel helpers such as `khelper` and `pdflush`) and `sshd`; `login` creates a `bash` shell (pid 8416), and that shell creates `ps` and `emacs`. The command `ps -el` lists complete information for all active processes.

When a parent creates a child, the child needs resources (CPU time, memory, files, I/O devices). It may obtain them directly from the OS, or it may be constrained to a subset of the parent's resources; the parent may partition its resources among its children or share some of them. Restricting a child to a subset of the parent's resources prevents one process from overloading the system by creating too many children. The parent may also pass initialization data (input) to the child.

#keypoint[
  Two questions, two answers each. *Execution possibilities:* (1) the parent continues to execute concurrently with its children, or (2) the parent waits until some or all of its children have terminated. *Address-space possibilities:* (1) the child is a duplicate of the parent process (same program and data), or (2) the child has a new program loaded into it.
]

=== Process creation in UNIX and Windows

In UNIX/Linux a new process is created by the `fork()` system call. The new process consists of a *copy of the address space* of the original process. Both processes continue execution at the instruction *after* the `fork()`, with one difference: the return code of `fork()` is *zero in the new (child) process*, whereas the (nonzero) *pid of the child is returned to the parent*.

After a `fork()`, one of the two processes typically uses `exec()` to replace the process's memory space with a new program. `exec()` loads a binary file into memory (destroying the memory image of the program that called `exec()`) and starts its execution; it does *not* return control unless an error occurs. The parent, if it has nothing else to do while the child runs, can issue `wait()` to move itself off the ready queue until the child terminates. `execlp()` is a version of the `exec()` system call.

#code-block("#include <sys/types.h>\n#include <stdio.h>\n#include <unistd.h>\n\nint main() {\n    pid_t pid;\n\n    pid = fork();                       /* fork a child process */\n    if (pid < 0) {                      /* error occurred */\n        fprintf(stderr, \"Fork Failed\");\n        return 1;\n    } else if (pid == 0) {              /* child process */\n        execlp(\"/bin/ls\", \"ls\", NULL);   /* replace the child's image by ls */\n    } else {                            /* parent process (pid > 0) */\n        wait(NULL);                     /* parent waits for the child */\n        printf(\"Child Complete\");\n    }\n    return 0;\n}", lang: "c")

#diagram(caption: [Process tree and control flow for the `fork()` / `execlp()` / `wait()` program (after Figures 3.9 and 3.10): the child copies the parent's address space and then `exec()` replaces that copy with `/bin/ls`; the parent blocks in `wait()` until the child exits.])[
  #grid(
    columns: (1.05fr, 1fr),
    column-gutter: 12pt,
    align: top,
    block(width: 100%)[
      #obox("P0 · parent process (pid 1200)", [runs `pid = fork();`], w: 100%) \
      #align(center)[#text(size: 7.1pt, fill: o-muted)[↓ `fork()` creates a child]] \
      #obox("P1 · child process (pid 1201)", [same code after `fork()`; `pid == 0`, so it calls `execlp("/bin/ls", "ls", NULL)`], fill: o-warm, sc: o-rust, w: 100%) \
      #align(center)[#text(size: 7.1pt, fill: o-muted)[↓ `exec()` overlays a new program image]] \
      #obox("ls program image", [P1's memory is replaced by `/bin/ls`; on success `exec()` never returns], fill: o-green-soft, sc: o-green, w: 100%) \
      #align(center)[#text(size: 7.1pt, fill: o-muted)[↓ implicit or explicit `exit()`]] \
      #obox("P1 terminated", [exit status stays in the process table until the parent calls `wait()`], w: 100%)
    ],
    block(width: 100%)[
      #align(center)[#opill("Parent's branch: fork() returned pid > 0")] \
      #v(3pt)
      #obox("", [calls `wait(NULL)` → moves off the ready queue into the *waiting* state until the child terminates], w: 100%) \
      #align(center)[#text(size: 9pt, fill: o-muted)[↓]] \
      #obox("", [child exits → parent is moved back to *ready*, then *running*; `wait()` returns the child's pid], w: 100%) \
      #align(center)[#text(size: 9pt, fill: o-muted)[↓]] \
      #obox("", [prints `Child Complete` and terminates with `exit()`], fill: o-green-soft, sc: o-green, w: 100%) \
      #v(3pt)
      #align(center)[#text(size: 6.9pt, fill: o-muted)[The child branch never runs the parent's `wait()`: `pid == 0` selects the `execlp` branch.]]
    ],
  )
]

#dtable(
  caption: [Linux process-creation flow: `fork()`, `exec()`, `wait()` and `exit()` step by step.],
  columns: (0.35fr, 1.9fr, 1.75fr),
  header: ("Step", "Parent P0", "Child P1"),
  rows: (
    ([1], [Running; calls `pid = fork()`.], [Does not exist yet.]),
    ([2], [`fork()` returns the child's pid (> 0).], [New process; `fork()` returns 0. Has a copy of P0's address space and inherits privileges, scheduling attributes and open files.]),
    ([3], [Calls `wait(NULL)`: moves off the ready queue, enters the *waiting* state.], [Calls `execlp("/bin/ls", "ls", NULL)`: its memory image is replaced by `ls`.]),
    ([4], [Waiting while P1 is ready/running.], [Running `/bin/ls`; when it finishes, `exit()` is invoked implicitly or explicitly.]),
    ([5], [`wait()` returns the child's pid; P0 goes ready → running, prints `Child Complete`, then exits.], [Terminated; resources deallocated; status is collected by the parent's `wait()`.]),
  ),
)

Windows takes a different approach: processes are created with the `CreateProcess()` function. Unlike `fork()`, which takes no parameters and gives the child a copy of the parent's address space, `CreateProcess()` requires loading a specified program into the child's address space at creation time and takes no fewer than ten parameters (including `STARTUPINFO` and `PROCESS_INFORMATION` structures). The parent waits for the child with `WaitForSingleObject(pi.hProcess, INFINITE)`.

=== Process termination

A process terminates when it finishes executing its final statement and asks the operating system to delete it by using the `exit()` system call. At that point the process may return a status value (typically an integer) to its parent process (via the `wait()` system call), and all its resources — physical and virtual memory, open files, I/O buffers — are deallocated by the operating system. Under normal termination `exit()` may be called directly or indirectly (by a `return` from `main`).

A parent may terminate the execution of one of its children for reasons such as:

- the child has exceeded its usage of some of the resources it was allocated;
- the task assigned to the child is no longer required;
- the parent is exiting and the operating system does not allow a child to continue if its parent terminates.

Some systems do not allow a child to exist if its parent has terminated: if a process terminates, all its children must also be terminated. This is called *cascading termination* and is normally initiated by the operating system. Note the system call: a parent terminates a child with `abort()` (or `TerminateProcess()` in Windows), *not* with `exit()`. `exit()` terminates the calling process itself.

#definition(title: "Zombie and orphan processes")[
  *Zombie:* a process that has terminated but whose parent has not yet called `wait()`. Its entry in the process table must remain because the table holds the process's exit status. All processes pass through this state when they terminate, but generally only briefly: once the parent calls `wait()`, the zombie's pid and process-table entry are released.

  *Orphan:* a process whose parent terminated without calling `wait()`. Linux and UNIX handle this by assigning the `init` process (pid 1) as the new parent of orphan processes; `init` periodically invokes `wait()` to collect their exit status and release their pids and process-table entries.
]

#code-block("pid_t pid = fork();\nif (pid == 0) {\n    exit(0);              /* child terminates immediately */\n} else {\n    sleep(10);            /* parent delays wait(): the exited child is a zombie for ~10 s */\n    wait(NULL);           /* zombie's pid and process-table entry are now released */\n}", lang: "c")

#example(title: "Counting processes with fork()")[
  Assume every `fork()` succeeds and every process runs to completion. *Include the initial parent* unless a question says otherwise.

  *Program A — three sequential forks (the pattern of Midterm 2019b Q8).*
  #code-block("fork();\nfork();\nfork();", lang: "c")
  Every call doubles the number of processes: 1 → 2 → 4 → 8. *Total = 8 processes* (the initial parent plus 7 created).

  *Program B — two unconditional forks, then a fork only in the children of the second.*
  #code-block("pid_t pid;\nfork();                 /* 1 -> 2 processes */\npid = fork();           /* 2 -> 4 processes */\nif (pid == 0)           /* true only in the 2 processes just created */\n    fork();             /* 4 -> 6 processes */", lang: "c")
  After the first two calls there are 4 processes. The second call's return value is stored in `pid`, which is 0 only in the two processes that call created; those two fork once more, adding 2. *Total = 6 processes* (5 created).

  *Program C — a fork inside a loop (textbook Figure 3.32).*
  #code-block("for (i = 0; i < 4; i++)\n    fork();", lang: "c")
  Each iteration doubles the current population, so total $= 2^4 = 16$ processes (15 created). In general, $k$ sequential `fork()` calls — or $k$ loop iterations that each call `fork()` once — produce $2^k$ processes including the original parent. For $k = 5$, that is 32.
]

#diagram(caption: [Doubling process tree for three sequential `fork()` calls (Program A). Each row shows all live processes after the $k$-th call: every existing process forks exactly one child, so the count doubles to 8.])[
  #let pbox(name, fill: o-blue-soft, sc: o-blue) = box(width: 100%, inset: (y: 2.5pt), radius: 2pt, stroke: 0.6pt + sc, fill: fill)[
    #align(center)[#text(font: "DejaVu Sans", size: 7pt, weight: "bold", fill: sc)[#name]]
  ]
  #let step(txt) = align(center)[#text(size: 6.8pt, fill: o-muted)[#text(size: 9pt)[↓] #txt]]
  #grid(
    columns: 8,
    column-gutter: 2.5pt,
    row-gutter: 1.5pt,
    grid.cell(colspan: 8)[#pbox("P0 (initial parent)", fill: o-green-soft, sc: o-green)],
    grid.cell(colspan: 8, align(center)[#step[fork() #1]]),
    grid.cell(colspan: 4)[#pbox("P0")], grid.cell(colspan: 4)[#pbox("P1", fill: o-warm, sc: o-rust)],
    grid.cell(colspan: 8, align(center)[#step[fork() #2 — both P0 and P1 fork]]),
    grid.cell(colspan: 2)[#pbox("P0")], grid.cell(colspan: 2)[#pbox("P1", fill: o-warm, sc: o-rust)], grid.cell(colspan: 2)[#pbox("P2", fill: o-warm, sc: o-rust)], grid.cell(colspan: 2)[#pbox("P3", fill: o-warm, sc: o-rust)],
    grid.cell(colspan: 8, align(center)[#step[fork() #3 — all four processes fork]]),
    grid.cell(colspan: 1)[#pbox("P0")], grid.cell(colspan: 1)[#pbox("P1", fill: o-warm, sc: o-rust)], grid.cell(colspan: 1)[#pbox("P2", fill: o-warm, sc: o-rust)], grid.cell(colspan: 1)[#pbox("P3", fill: o-warm, sc: o-rust)],
    grid.cell(colspan: 1)[#pbox("P4", fill: o-warm, sc: o-rust)], grid.cell(colspan: 1)[#pbox("P5", fill: o-warm, sc: o-rust)], grid.cell(colspan: 1)[#pbox("P6", fill: o-warm, sc: o-rust)], grid.cell(colspan: 1)[#pbox("P7", fill: o-warm, sc: o-rust)],
  )
  #ocap[Warm-coloured boxes are the processes created by the latest call. Counting created processes only? Subtract the initial parent: $8 - 1 = 7$ new processes.]
]

#example(title: "Fork copies; it does not share (textbook Figure 3.30)")[
  #code-block("int value = 5;\n\nint main() {\n    pid_t pid = fork();\n    if (pid == 0) {                       /* child */\n        value += 15;\n        return 0;\n    } else if (pid > 0) {                 /* parent */\n        wait(NULL);\n        printf(\"PARENT: value = %d\\n\", value);\n        return 0;\n    }\n}", lang: "c")
  The parent prints *`PARENT: value = 5`*. After `fork()` the child has its own copy of the address space, so `value += 15` changes only the child's copy; `wait(NULL)` only orders the parent's `printf` after the child finishes — it does not merge the memories. The parent therefore still reads 5, not 20. Only memory in an explicit shared-memory segment is shared between parent and child.
]

#example(title: "Tracing the output of a fork/wait program")[
  #code-block("printf(\"A \");\npid = fork();\nif (pid == 0) {\n    printf(\"B \");\n    exit(0);\n} else {\n    wait(NULL);\n    printf(\"C \");\n}", lang: "c")
  With line-buffered output the program *always* prints `A B C ` (a space after each letter). `A` is printed once by the parent before the fork. The child prints `B` and exits; the parent is blocked in `wait(NULL)` until the child terminates, so `C` can only be printed after `B`. Remove the `wait(NULL)` and the order of `B` and `C` becomes unpredictable (`A B C` or `A C B`).

  By contrast, `fork(); printf("X ");` has no wait at all: both the parent and the child print `X`, so the output is `X X ` in an order that depends on the scheduler.
]

#source-note[Sources: Silberschatz 9e §3.3 pp. 115–122 (Figures 3.8–3.11, 3.30, 3.31) · Lecture 03 slides 19–24 (deck labels 3.22–3.28) · Midterm 2019b Q6, Q8.]

// =============================================================================
== 3.4 Interprocess Communication

Processes executing concurrently in the operating system may be either *independent* or *cooperating*:

#definition(title: "Independent vs cooperating process")[
  A process is *independent* if it cannot affect or be affected by the other processes executing in the system — any process that does not share data with any other process is independent. A process is *cooperating* if it can affect or be affected by the other processes executing in the system — any process that shares data with other processes is cooperating.
]

There are four reasons for providing an environment that allows process cooperation:

+ *Information sharing* — several users may be interested in the same piece of information (for example a shared file).
+ *Computation speedup* — a task can be broken into subtasks that execute in parallel; such a speedup can be achieved only if the computer has multiple processing cores.
+ *Modularity* — the system can be constructed in a modular fashion by dividing system functions into separate processes or threads.
+ *Convenience* — even an individual user may work on many tasks at the same time (editing, listening to music, compiling).

#definition(title: "Interprocess communication (IPC)")[
  *Interprocess communication (IPC)* is the mechanism cooperating processes use to exchange data and information. There are two fundamental models: *shared memory* — a region of memory shared by cooperating processes is established, and the processes exchange information by reading and writing to that region; and *message passing* — communication takes place by means of messages exchanged between the cooperating processes.
]

#diagram(caption: [The two IPC models (after Figure 3.12). (a) In message passing every exchange goes through the kernel via `send`/`receive`. (b) In shared memory the kernel is involved only to establish the shared region; after that, processes read and write memory directly.])[
  #grid(
    columns: (1fr, 1fr),
    column-gutter: 12pt,
    align: top,
    block(width: 100%)[
      #align(center)[#text(font: "DejaVu Sans", size: 7.6pt, weight: "bold", fill: o-blue)[(a) Message passing]] \
      #v(4pt)
      #grid(
        columns: (1fr, auto, 1.1fr, auto, 1fr),
        column-gutter: 2pt,
        row-gutter: 3pt,
        align: horizon,
        obox("process A", "sender", w: 100%),
        harr(label: "send"),
        obox("message queue", "m0 m1 m2 …", fill: o-warm, sc: o-rust, w: 100%),
        harr(label: "receive"),
        obox("process B", "receiver", fill: o-green-soft, sc: o-green, w: 100%),
      ) \
      #v(3pt)
      #block(width: 100%, fill: o-blue-soft, stroke: 0.5pt + o-rule, radius: 2pt, inset: 5pt)[#align(center)[#text(font: "DejaVu Sans", size: 6.9pt, fill: o-blue)[kernel — every send/receive is a system call]]]
    ],
    block(width: 100%)[
      #align(center)[#text(font: "DejaVu Sans", size: 7.6pt, weight: "bold", fill: o-green)[(b) Shared memory]] \
      #v(4pt)
      #grid(
        columns: (1fr, 1fr),
        column-gutter: 8pt,
        row-gutter: 2pt,
        align: center,
        obox("process A", "attached", w: 100%),
        obox("process B", "attached", fill: o-green-soft, sc: o-green, w: 100%),
        [#text(size: 10pt, fill: o-muted)[↓]],
        [#text(size: 10pt, fill: o-muted)[↓]],
        grid.cell(colspan: 2)[#obox("shared memory region", "established once; afterwards ordinary memory reads/writes, no kernel assistance", fill: o-green-soft, sc: o-green, w: 100%)],
      ) \
      #v(3pt)
      #block(width: 100%, fill: o-blue-soft, stroke: 0.5pt + o-rule, radius: 2pt, inset: 5pt)[#align(center)[#text(font: "DejaVu Sans", size: 6.9pt, fill: o-blue)[kernel — involved only to establish the shared region]]]
    ],
  )
]

#dtable(
  caption: [Shared memory versus message passing (§3.4).],
  columns: (1.05fr, 1.85fr, 1.85fr),
  header: ("", "Shared memory", "Message passing"),
  rows: (
    ([Mechanism], [Processes establish a region of memory shared by them and read/write data in it], [Processes exchange messages using `send(message)` and `receive(message)`]),
    ([Kernel involvement], [System calls only to establish the shared region; afterwards routine memory accesses, no kernel help], [Every message exchange is typically implemented with system calls, so kernel intervention is more time-consuming]),
    ([Speed], [Can be faster than message passing once the region exists], [Slower per exchange because of system calls; on multicore systems may outperform shared memory, which suffers cache-coherency issues as data migrate between caches]),
    ([Typical use], [Large amounts of data and tight cooperation; the programmer writes the sharing code and ensures the processes do not write to the same location simultaneously], [Smaller amounts of data where conflicts need not be avoided, and distributed systems (no shared memory between computers)]),
    ([Who writes the code], [Application programmers: the OS only provides the shared memory], [The OS provides the messaging facility; the processes just call send/receive]),
  ),
)

=== Shared-memory systems

Interprocess communication using shared memory requires the communicating processes to establish a region of shared memory. Typically the region resides in the address space of the process that creates it; other processes that wish to communicate must *attach* it to their address space. Normally the OS tries to prevent one process from accessing another process's memory, so shared memory requires that two or more processes agree to remove this restriction. They then exchange information by reading and writing data in the shared areas; the form of the data and its location are determined by the processes, not by the OS. The processes are also responsible for ensuring that they do not write to the same location simultaneously (Chapter 5 adds the synchronization).

=== The producer–consumer problem

The *producer–consumer problem* is a common paradigm for cooperating processes: a *producer* process produces information that is consumed by a *consumer* process (a compiler produces assembly code consumed by an assembler; a web server produces HTML files consumed by a client browser). A solution uses a *buffer* of items in shared memory that can be filled by the producer and emptied by the consumer so that the two can run concurrently:

- *Unbounded buffer* — places no practical limit on the size of the buffer; the consumer may have to wait for new items, but the producer can always produce new items.
- *Bounded buffer* — assumes a fixed buffer size; the consumer must wait if the buffer is empty, and the producer must wait if the buffer is full.

The bounded-buffer shared-memory solution declares `#define BUFFER_SIZE 10`, `item buffer[BUFFER_SIZE]`, and two indices `in = 0` and `out = 0`. It is a *circular array*: `in` points to the next free position, `out` points to the first full position. The buffer is *empty when `in == out`*, and *full when `(in + 1) % BUFFER_SIZE == out`*. Because one slot is kept empty to tell full from empty, this scheme holds at most *`BUFFER_SIZE - 1` items* at the same time.

#code-block("/* Shared data */\n#define BUFFER_SIZE 10\ntypedef struct { /* ... */ } item;\nitem buffer[BUFFER_SIZE];\nint in = 0, out = 0;\n\n/* Producer process */\nitem next_produced;\nwhile (true) {\n    /* produce an item in next_produced */\n    while (((in + 1) % BUFFER_SIZE) == out)\n        ;                           /* do nothing -- no free buffers (busy wait) */\n    buffer[in] = next_produced;\n    in = (in + 1) % BUFFER_SIZE;\n}\n\n/* Consumer process */\nitem next_consumed;\nwhile (true) {\n    while (in == out)\n        ;                           /* do nothing -- empty buffer (busy wait) */\n    next_consumed = buffer[out];\n    out = (out + 1) % BUFFER_SIZE;\n    /* consume the item in next_consumed */\n}", lang: "c")

#diagram(caption: [Bounded-buffer ring with `BUFFER_SIZE = 10`. Top: after 9 items are produced, `in = 9`, `out = 0` and the buffer is full. Bottom: after 4 items are consumed (`out = 4`) and 4 more produced (`in = 3`), the buffer is full again with 9 items. One slot always stays empty to distinguish full from empty.])[
  #let slot(i, full: false) = box(width: 100%, height: 21pt, radius: 1.5pt, fill: if full { o-blue-soft } else { white }, stroke: if full { 0.7pt + o-blue } else { (paint: o-muted, thickness: 0.5pt, dash: "dashed") })[#align(center + horizon)[#text(font: "DejaVu Sans", size: 7.2pt, weight: "bold", fill: if full { o-blue } else { o-muted })[#i]]]
  #let pring(title, inn, out, filled) = {
    let cells = range(10).map(i => slot(i, full: i in filled))
    let heads = range(10).map(i => {
      let parts = ()
      if i == out { parts.push("out") }
      if i == inn { parts.push("in") }
      if parts.len() == 0 { [] } else { align(center)[#text(font: "DejaVu Sans", size: 6.4pt, weight: "bold", fill: o-rust)[#parts.join(" ")]] }
    })
    block(width: 100%)[
      #align(center)[#text(font: "DejaVu Sans", size: 7.3pt, weight: "bold", fill: o-blue)[#title]]
      #v(2pt)
      #grid(columns: (1fr,) * 10, column-gutter: 2pt, ..cells)
      #grid(columns: (1fr,) * 10, column-gutter: 2pt, ..heads)
    ]
  }
  #pring("Full buffer after 9 produces: in = 9, out = 0, because (9 + 1) mod 10 = 0 = out", 9, 0, (0, 1, 2, 3, 4, 5, 6, 7, 8))
  #v(8pt)
  #pring("Full buffer after 4 consumes and 4 more produces: in = 3, out = 4, because (3 + 1) mod 10 = 4 = out", 3, 4, (4, 5, 6, 7, 8, 9, 0, 1, 2))
  #v(2pt)
  #ocap[Filled blue slots hold items; dashed slots are free. The wrapped slots 9, 0, 1, 2 are why the array is called circular.]
]

#example(title: "Walking the bounded-buffer pointers")[
  With `BUFFER_SIZE = 10` the ring holds at most 9 items. Count the items as `(in - out) mod 10`.

  - *Start:* `in = out = 0` → empty.
  - *Produce 9:* `in` advances to 9, `out` stays 0 → `(9 - 0) mod 10 = 9` items; `(9 + 1) % 10 == 0 == out` → *full*; a 10th produce would wait.
  - *Consume 4:* `out` becomes 4 → items = `(9 - 4) mod 10 = 5`; the producer may run again.
  - *Produce 4 more:* writes go to slots 9, 0, 1, 2, so `in = (9 + 4) % 10 = 3` → `(3 + 1) % 10 == 4 == out` → *full* again with 9 items. The producer cannot write a 5th item without overwriting slot 4, the oldest item (`out`).
]

=== Message-passing systems

Message passing provides a mechanism to allow processes to communicate and synchronize their actions *without sharing the same address space*. It is particularly useful in a distributed environment, where the communicating processes may reside on different computers connected by a network. A message-passing facility provides at least two operations:

#align(center)[#opill("send(message)") #h(8pt) #opill("receive(message)")]

Messages can be *fixed* or *variable* in size. Fixed-sized messages make the system-level implementation straightforward but make programming more difficult; variable-sized messages require a more complex system-level implementation but make programming simpler — a common trade-off in OS design. For processes P and Q to communicate, a communication link must exist between them. The logical implementation of the link and of `send()`/`receive()` covers three design dimensions: *direct or indirect communication* (naming), *synchronous or asynchronous communication* (synchronization), and *automatic or explicit buffering*.

=== Naming: direct and indirect communication

Under *direct communication* each process that wants to communicate must explicitly name the recipient or the sender:

- `send(P, message)` — send a message to process P.
- `receive(Q, message)` — receive a message from process Q.

A communication link in this scheme has three properties: the link is established *automatically* between every pair of processes that want to communicate (they need to know only each other's identity); a link is associated with *exactly two* processes; and between each pair of processes there exists *exactly one* link. This is symmetric addressing. A variant is *asymmetric* addressing: only the sender names the recipient — `send(P, message)` and `receive(id, message)`, where `id` is set to the name of the process the message came from. The disadvantage of both forms is *limited modularity*: changing a process's identifier may require finding and changing every reference to it in every other process.

Under *indirect communication* messages are sent to and received from *mailboxes* (also called *ports*), each with a unique identification (for example, POSIX message queues use an integer):

- `send(A, message)` — send a message to mailbox A.
- `receive(A, message)` — receive a message from mailbox A.

Here a link is established between a pair of processes *only if both members share a mailbox*; a link may be associated with *more than two* processes; and between each pair of communicating processes a number of different links may exist, each corresponding to one mailbox.

*Mailbox sharing.* Suppose P1, P2 and P3 all share mailbox A. P1 sends a message to A while both P2 and P3 execute `receive()` from A. Which process gets the message? The scheme must pick one of three methods: allow a link to be associated with at most two processes; allow only one process at a time to execute `receive()`; or allow the system to select the receiver arbitrarily (for example round-robin) and notify the sender who received it. A mailbox may be owned by a *process* (part of its address space: the owner can only receive from it, users can only send to it; the mailbox disappears when its owner terminates) or by the *operating system* (it exists independently; the OS provides calls to create, send/receive through, and delete a mailbox). The process that creates a mailbox is its owner by default, and ownership and receive privileges may be passed to other processes.

#diagram(caption: [Direct versus indirect communication. In direct communication the sender and receiver name each other, so the link is automatically between exactly two processes. In indirect communication both address a shared mailbox; any number of processes may share that mailbox.])[
  #grid(
    columns: (0.95fr, 1.05fr),
    column-gutter: 10pt,
    align: top,
    block(width: 100%)[
      #align(center)[#text(font: "DejaVu Sans", size: 7.6pt, weight: "bold", fill: o-blue)[(a) Direct communication]] \
      #v(5pt)
      #grid(
        columns: (1fr, auto, 1fr),
        column-gutter: 4pt,
        row-gutter: 3pt,
        align: horizon,
        obox("Process P", "sender: names Q", w: 100%),
        harr(label: "send(Q, msg)"),
        obox("Process Q", "receiver: names P", fill: o-green-soft, sc: o-green, w: 100%),
        [],
        align(center)[#text(font: "DejaVu Sans", size: 7pt, fill: o-muted)[← receive(P, msg)]],
        [],
      ) \
      #v(5pt)
      - each process names the other explicitly
      - link established *automatically*
      - link is associated with *exactly two* processes
      - between each pair there is *exactly one* link
      - usually bidirectional, may be unidirectional
    ],
    block(width: 100%)[
      #align(center)[#text(font: "DejaVu Sans", size: 7.6pt, weight: "bold", fill: o-rust)[(b) Indirect communication]] \
      #v(5pt)
      #grid(
        columns: (1fr, auto, 1.25fr, auto, 1fr),
        column-gutter: 3pt,
        row-gutter: 3pt,
        align: horizon,
        obox("Process P", "sender", w: 100%),
        harr(label: "send(A)"),
        obox("Mailbox A", "unique id; owned by a process or the OS", fill: o-warm, sc: o-rust, w: 100%),
        harr(label: "receive(A)"),
        obox("Process Q", "receiver", fill: o-green-soft, sc: o-green, w: 100%),
      ) \
      #v(5pt)
      - messages go to and from a *mailbox (port)*
      - link exists only if both processes *share a mailbox*
      - a link may be associated with *more than two* processes
      - each pair may share *several* links (one per mailbox)
      - if P2 and P3 both receive from A, only one gets the message
    ],
  )
]

=== Synchronization: blocking and non-blocking

Message passing may be either *blocking* or *nonblocking* — also known as *synchronous* and *asynchronous*:

- *Blocking send* — the sending process is blocked until the message is received by the receiving process or by the mailbox.
- *Nonblocking send* — the sending process sends the message and resumes operation.
- *Blocking receive* — the receiver blocks until a message is available.
- *Nonblocking receive* — the receiver retrieves either a valid message or a null.

Different combinations of `send()` and `receive()` are possible. When both `send()` and `receive()` are blocking, we have a *rendezvous* between the sender and the receiver.

#definition(title: "Rendezvous")[
  A *rendezvous* is the meeting of a sender and a receiver when both the `send()` and the `receive()` primitives are *blocking*: the sender waits until the message is received and the receiver waits until a message is available.
]

With blocking `send()` and `receive()` the producer–consumer problem becomes trivial: the producer invokes the blocking `send()` and waits until the message is delivered, and the consumer invokes `receive()` and blocks until a message is available.

#code-block("/* Producer */\nmessage next_produced;\nwhile (true) {\n    /* produce an item in next_produced */\n    send(next_produced);\n}\n\n/* Consumer */\nmessage next_consumed;\nwhile (true) {\n    receive(next_consumed);\n    /* consume the item in next_consumed */\n}", lang: "c")

=== Buffering

Whether communication is direct or indirect, messages exchanged by communicating processes reside in a temporary queue attached to the link. The queue can be implemented in three ways:

+ *Zero capacity* — the queue has maximum length 0, so no message can wait in it; the sender must block until the recipient receives the message. This is a message system with *no buffering*.
+ *Bounded capacity* — the queue has finite length $n$, so at most $n$ messages can reside in it. If the queue is not full when a new message is sent, the message is placed in the queue (copied, or a pointer to it is kept) and the sender can continue without waiting. If the link is full, the sender must block until space is available.
+ *Unbounded capacity* — the queue's length is potentially infinite, so any number of messages can wait in it; the sender *never blocks*. Bounded and unbounded queues are systems with *automatic buffering*.

#diagram(caption: [The three buffering capacities of a message-passing link (§3.4.2.3). Only bounded and unbounded queues are called "automatic buffering"; zero capacity is no buffering.])[
  #grid(
    columns: (auto, auto, auto, 1.35fr, auto, auto, 1.5fr),
    column-gutter: 3pt,
    row-gutter: 5pt,
    align: horizon,
    opill("Zero capacity"), obox("sender", "A", w: 46pt), harr(),
    block(width: 100%, height: 22pt, stroke: (paint: o-rust, thickness: 0.6pt, dash: "dashed"), radius: 1.5pt)[#align(center + horizon)[#text(font: "DejaVu Sans", size: 6.9pt, fill: o-rust)[queue length 0 — no message can wait]]],
    harr(), obox("receiver", "B", fill: o-green-soft, sc: o-green, w: 46pt),
    [#sm[A must block until B receives the message (rendezvous if both block).]],
    opill("Bounded capacity n", fill: o-warm, sc: o-rust), obox("sender", "A", w: 46pt), harr(),
    block(width: 100%)[#grid(columns: (1fr,) * 4, column-gutter: 2pt, ..("m1", "m2", "…", "mn").map(t => box(width: 100%, inset: 3pt, radius: 1.5pt, stroke: 0.6pt + o-blue, fill: o-blue-soft)[#align(center)[#text(font: "DejaVu Sans", size: 6.8pt, weight: "bold", fill: o-blue)[#t]]]))],
    harr(), obox("receiver", "B", fill: o-green-soft, sc: o-green, w: 46pt),
    [#sm[A continues while the queue is not full; blocks when the link is full until space is available.]],
    opill("Unbounded capacity", fill: o-green-soft, sc: o-green), obox("sender", "A", w: 46pt), harr(),
    block(width: 100%, height: 22pt, stroke: 0.6pt + o-green, fill: o-green-soft, radius: 1.5pt)[#align(center + horizon)[#text(font: "DejaVu Sans", size: 6.9pt, fill: o-green)[m0 m1 m2 m3 m4 … — any number of messages]]],
    harr(), obox("receiver", "B", fill: o-green-soft, sc: o-green, w: 46pt),
    [#sm[Queue length is potentially infinite; the sender never blocks.]],
  )
]

#pitfall[
  *Three definitions to keep straight.* (1) *Direct* vs *indirect* is about *naming* (process id vs mailbox). (2) *Blocking* vs *nonblocking* is about *waiting* (synchronous vs asynchronous); both blocking = *rendezvous*. (3) *Buffering* is about the *queue length* (0, $n$, infinite). A zero-capacity link has no queue, so a non-blocking send cannot succeed there — the sender blocks until the receiver receives.
]

#source-note[Sources: Silberschatz 9e §3.4 pp. 122–130 (Figures 3.12–3.16) · Lecture 03 slides 25–39 (deck labels 3.30–3.44) · Midterm 2022 Q4 · Midterm 2021 Q1.9, Q1.10, Q1.14.]

// =============================================================================
== 3.5 Examples of IPC Systems

This section looks at three real IPC systems: the POSIX API for *shared memory*, *message passing* in the Mach operating system, and *Windows*, which interestingly uses shared memory as a mechanism for providing certain types of message passing.

=== 3.5.1 An example: POSIX shared memory

POSIX shared memory is organized using *memory-mapped files*, which associate the region of shared memory with a file. The producer (creating process) performs these calls:

+ `shm_open(name, O_CREAT | O_RDWR, 0666)` — create a shared-memory object if it does not exist and open it for reading and writing. The first parameter is the name other processes use to refer to the object; the last sets directory permissions. A successful call returns an integer file descriptor `shm_fd`.
+ `ftruncate(shm_fd, 4096)` — configure the size of the object in bytes (4,096 bytes here).
+ `ptr = mmap(0, SIZE, PROT_WRITE, MAP_SHARED, shm_fd, 0)` — establish a memory-mapped file containing the shared-memory object and return a pointer `ptr` used to access it. `MAP_SHARED` specifies that changes to the object are visible to all processes sharing it.
+ Write to the object through the pointer (the book uses `sprintf(ptr, "%s", message0)` and then advances `ptr += strlen(message0)` after each write).

The consumer process opens the object with `shm_open(name, O_RDONLY, 0666)` and maps it with `PROT_READ` and `MAP_SHARED`, prints the contents with `printf("%s", (char *)ptr)`, and calls `shm_unlink(name)` to remove the shared-memory object once it has finished reading.

#code-block("/* Producer: create, size, map and write a shared-memory object */\nint shm_fd;  void *ptr;\nconst int SIZE = 4096;  const char *name = \"OS\";\n\nshm_fd = shm_open(name, O_CREAT | O_RDWR, 0666);   /* create/open -> fd */\nftruncate(shm_fd, SIZE);                            /* set size in bytes  */\nptr = mmap(0, SIZE, PROT_WRITE, MAP_SHARED, shm_fd, 0);  /* -> pointer  */\n\nsprintf(ptr, \"%s\", \"Hello\");  ptr += strlen(\"Hello\");\nsprintf(ptr, \"%s\", \"World!\");\n\n/* Consumer: open the same name, map read-only, read, then remove */\nshm_fd = shm_open(name, O_RDONLY, 0666);\nptr = mmap(0, SIZE, PROT_READ, MAP_SHARED, shm_fd, 0);\nprintf(\"%s\", (char *)ptr);\nshm_unlink(name);                                   /* remove the object  */", lang: "c")

=== 3.5.2 An example: Mach

Mach is an example of *message passing*. The Mach kernel supports the creation and destruction of multiple *tasks*, which are similar to processes but have multiple threads of control and fewer associated resources. Most communication in Mach — including all intertask information — is carried out by messages. Messages are sent to and received from mailboxes called *ports*.

- Each task gets two special mailboxes — *Kernel* and *Notify*. Three calls transfer messages: `msg_send()`, `msg_receive()`, and `msg_rpc()` (send and wait for exactly one reply).
- `port_allocate()` creates a mailbox (queue default *8 messages*); only one task at a time may own or receive from it, though rights can be transferred. Messages have a fixed header (length, destination and sender mailbox names) and typed data; FIFO is guaranteed only per sender.
- If the mailbox is full the sender may wait indefinitely, wait at most $n$ ms, return immediately, or cache one pending message. A receiver can name a mailbox or a *mailbox set*; `port_status()` reports the queue length.
- Ordinary message passing *double-copies* (sender → mailbox → receiver); Mach avoids this for *intrasystem* messages by mapping the sender's message memory into the receiver's address space.

=== 3.5.3 An example: Windows

Windows uses *advanced local procedure call (ALPC)* for message passing between processes on the *same machine*; it resembles RPC. A server publishes a *connection port*; a client opens a handle to it and sends a *connection request*. The server creates a *channel* — a pair of private *communication ports* (client→server and server→client) — and returns a handle to the client; channels also support *callbacks*.

Three message sizes are handled differently: up to *256 bytes* are copied through the port queue; larger messages use a *section object* (shared memory associated with the channel); data too large for a section object is read or written directly into the client's address space. ALPC is *not* part of the Windows API: applications call standard RPCs, which on the same machine go through ALPC.

#diagram(caption: [Windows ALPC (after Figure 3.19). The client sends a connection request to the server's published connection port; the server creates a channel made of two private communication ports. Messages over 256 bytes travel through a shared section object instead of being copied through the port queue.])[
  #grid(
    columns: (1fr, 1.15fr, 1fr),
    column-gutter: 8pt,
    row-gutter: 4pt,
    align: horizon,
    obox("Client", "application process", w: 100%),
    block(width: 100%)[#align(center)[#opill("connection request")] \ #align(center)[#text(size: 7pt, fill: o-muted)[opens handle to connection port ↓]]],
    obox("Server", "subsystem server", fill: o-green-soft, sc: o-green, w: 100%),
    [],
    block(width: 100%)[#align(center)[#opill("connection port", fill: o-warm, sc: o-rust)] \ #align(center)[#text(size: 6.8pt, fill: o-muted)[published by the server, visible to all]]],
    [],
    obox("client-side communication port", "client → server messages", w: 100%),
    block(width: 100%)[#align(center)[#text(font: "DejaVu Sans", size: 7pt, weight: "bold", fill: o-blue)[channel ⇄] \ #text(size: 6.7pt, fill: o-muted)[pair of private ports + optional callback]]],
    obox("server-side communication port", "server → client messages", fill: o-green-soft, sc: o-green, w: 100%),
    grid.cell(colspan: 3)[#obox("Section object (shared memory region)", "used for messages larger than 256 bytes; even larger data is read/written directly into the client's address space", fill: o-warm, sc: o-rust, w: 100%)],
  )
]

#source-note[Sources: Silberschatz 9e §3.5 pp. 130–136 (Figures 3.17–3.19) · Lecture 03 slides 40–45 (deck labels 3.51–3.57; Mach is in the textbook only).]

// =============================================================================
== 3.6 Communication in Client–Server Systems

Shared memory and message passing can be used for communication in client–server systems as well. Two other commonly used strategies are *sockets*, *remote procedure calls (RPCs)* and *pipes* (the lecture also lists Java's *remote method invocation (RMI)*, a Java mechanism similar to RPCs that lets a Java program on one machine invoke a method on a remote object).

=== Sockets

A *socket* is defined as an *endpoint for communication*. A pair of processes communicating over a network employs a pair of sockets — one for each process. A socket is identified by an *IP address concatenated with a port number*; for example, the socket `161.25.19.8:1625` refers to port 1625 on host `161.25.19.8`. Sockets use a client–server architecture: the server waits for incoming client requests by *listening to a specified port*. Once a request is received, the server *accepts* a connection from the client socket to complete the connection.

Servers implementing standard services listen on *well-known ports*: all ports *below 1024* are well known (a telnet server listens to port 23, an FTP server to port 21, a web/HTTP server to port 80). When a client process initiates a connection, its host computer assigns it a port with some arbitrary number *greater than 1024*. For example, a client on host X (IP address `146.86.5.20`) connecting to a web server at `161.25.19.8` listening on port 80 might be assigned port 1625; the connection then consists of the socket pair `(146.86.5.20:1625)` on host X and `(161.25.19.8:80)` on the web server. All connections must be unique: another process on host X connecting to the same server would get a different port above 1024, so every connection is a unique pair of sockets. Packets travelling between the hosts are delivered to the appropriate process based on the destination port number.

A special IP address, `127.0.0.1` (*loopback*), refers to the host itself and lets a client and server on the same host communicate using TCP/IP. Java provides three kinds of sockets: connection-oriented (TCP) sockets via the `Socket` class (server side `ServerSocket`), connectionless (UDP) sockets via `DatagramSocket`, and `MulticastSocket` (a subclass of `DatagramSocket`) to send data to multiple recipients.

Sockets are a *low-level* form of communication between distributed processes: they allow only an unstructured stream of bytes to be exchanged, so the client or server application must impose any structure on the data.

#diagram(caption: [Communication using sockets (after Figure 3.20). The connection is the unique pair of sockets; the client's port above 1024 is assigned by its host, while the server listens on its well-known port (80 for HTTP).])[
  #grid(
    columns: (1fr, auto, 1fr),
    column-gutter: 10pt,
    row-gutter: 3pt,
    align: horizon,
    block(width: 100%, fill: o-blue-soft, stroke: 0.7pt + o-blue, radius: 2pt, inset: 7pt)[
      #align(center)[#text(font: "DejaVu Sans", size: 7.5pt, weight: "bold", fill: o-blue)[host X · 146.86.5.20]] \
      #v(2pt)
      #align(center)[#sm[client process]] \
      #v(2pt)
      #obox("socket", "146.86.5.20:1625", fill: white, sc: o-blue, w: 100%)
    ],
    block[
      #align(center)[#opill("TCP connection")] \
      #v(2pt)
      #align(center)[#text(size: 11pt, fill: o-muted)[↔]] \
      #align(center)[#sm[pair of sockets; \
      packets routed by destination port]]
    ],
    block(width: 100%, fill: o-green-soft, stroke: 0.7pt + o-green, radius: 2pt, inset: 7pt)[
      #align(center)[#text(font: "DejaVu Sans", size: 7.5pt, weight: "bold", fill: o-green)[web server · 161.25.19.8]] \
      #v(2pt)
      #align(center)[#sm[server listening on port 80]] \
      #v(2pt)
      #obox("socket", "161.25.19.8:80", fill: white, sc: o-green, w: 100%)
    ],
  )
]

=== Remote procedure calls

A *remote procedure call (RPC)* is a way of abstracting procedure calls over a network: a client invokes a procedure that resides on a remote machine as if it were a local procedure call. The typical RPC system provides *stubs* on both sides:

- A *client-side stub* is the proxy for the remote procedure in the client process. It *locates* the server (binding), *marshals* (packs) the parameters into a message, and sends the request to the RPC daemon on the server's port; it then waits for the reply and unpacks the return value.
- A *server-side stub* receives the request from the server's RPC daemon, *unpacks* the parameters, *performs* the procedure, marshals the result, and sends it back.

Because client and server may use different byte orders or data representations, parameters are encoded in a machine-independent *external data representation (XDR)*, a common network standard for big-endian and little-endian systems. The message format is well structured, unlike the unstructured byte stream of sockets.

Two semantic problems arise. *At most once* means each procedure is executed at most once; the server keeps a history of processed requests with timestamps so a retransmitted request can be recognized and ignored. *Exactly once* means the procedure is executed exactly once; this requires *at most once* plus positive acknowledgment and periodic retransmission of the request until a reply is received. Binding the client to the server can be *static* (a fixed port number compiled into the client) or *dynamic* (a rendezvous mechanism: the server registers its port with a matchmaker daemon and the client asks the matchmaker for the server's port).

#diagram(caption: [Remote procedure call (after Figure 3.25). The client calls a local-looking procedure through the client stub; the request crosses the network to the server stub, which performs the real procedure and returns the result.])[
  #grid(
    columns: (1fr, auto, 1fr, auto, 1fr, auto, 1fr, auto, 1fr),
    column-gutter: 2pt,
    row-gutter: 3pt,
    align: horizon,
    obox("client process", "calls `foo()`", w: 100%),
    harr(),
    obox("client stub", "locates server; *marshals* arguments", fill: o-warm, sc: o-rust, w: 100%),
    harr(label: "request"),
    obox("network", "RPC daemon / port", fill: o-blue-soft, sc: o-blue, w: 100%),
    harr(label: "request"),
    obox("server stub", "unpacks; calls local `foo()`", fill: o-warm, sc: o-rust, w: 100%),
    harr(),
    obox("server process", "performs `foo()`", fill: o-green-soft, sc: o-green, w: 100%),
    [], [], [], [], [], [], [], [], [],
    [], [], [], [], [], [], [], [], [],
    grid.cell(colspan: 9, align: center)[#text(font: "DejaVu Sans", size: 7pt, fill: o-muted)[values returned in reverse: server stub marshals result → RPC daemon → network → client stub unpacks and returns to the caller]],
  )
]

=== Pipes

A *pipe* acts as a conduit allowing two processes to communicate. Four issues must be considered when implementing and using pipes:

+ Is the pipe *unidirectional* or *bidirectional* — can data flow in one direction only, or in both directions?
+ If bidirectional, is it *half-duplex* (data may travel in both directions, but only one direction at a time) or *full-duplex* (data may travel in both directions simultaneously)?
+ Must a relationship such as *parent–child* exist between the communicating processes? For example, in UNIX a pipe is typically used between a parent and a child process.
+ Can the pipe be used for communication over a *network*, or only between processes on the *same machine*?

*Ordinary pipes* are unidirectional and require a parent–child relationship: the parent creates the pipe and passes it to the child (via `fork()`); the parent writes to the write-end, the child reads from the read-end. In UNIX, `pipe(int fd[])` returns the read-end in `fd[0]` and the write-end in `fd[1]`. Ordinary pipes are byte-oriented and exist only while the processes using them exist. Windows provides equivalent *anonymous pipes* through `CreatePipe()`, with `ReadFile()` and `WriteFile()`.

*Named pipes* are bidirectional, can be used between unrelated processes (no parent–child relationship), can be used by several processes at once, and persist after the processes using them terminate (they exist as a special file in the file system). In UNIX, a named pipe is a *FIFO* created with `mkfifo()`; it is half-duplex (data travels one way at a time) and works only between processes on the same machine. In Windows, `CreateNamedPipe()` and `ConnectNamedPipe()` create named pipes that are full-duplex, may be message-oriented or byte-oriented, and can be used between processes on the same or different machines.

#diagram(caption: [Ordinary pipes versus named pipes. An ordinary pipe is unidirectional, needs a parent–child relationship, and disappears when the processes terminate; a named pipe is bidirectional and can be opened by any process that knows its name.])[
  #grid(
    columns: (1fr, 1fr),
    column-gutter: 12pt,
    align: top,
    block(width: 100%)[
      #align(center)[#text(font: "DejaVu Sans", size: 7.6pt, weight: "bold", fill: o-blue)[(a) Ordinary pipe — parent → child]] \
      #v(4pt)
      #grid(
        columns: (1fr, auto, 1fr),
        column-gutter: 4pt,
        row-gutter: 2pt,
        align: horizon,
        obox("parent", "write end `fd[1]`", w: 100%),
        harr(label: "one-way"),
        obox("child", "read end `fd[0]`", fill: o-green-soft, sc: o-green, w: 100%),
      ) \
      #v(3pt)
      #align(center)[#text(size: 6.8pt, fill: o-muted)[created with `pipe(fd)` before `fork()`; \ only parent–child; gone when processes terminate]]
    ],
    block(width: 100%)[
      #align(center)[#text(font: "DejaVu Sans", size: 7.6pt, weight: "bold", fill: o-rust)[(b) Named pipe — any two processes]] \
      #v(4pt)
      #grid(
        columns: (1fr, auto, 1fr),
        column-gutter: 4pt,
        row-gutter: 2pt,
        align: horizon,
        obox("process A", "opens FIFO", w: 100%),
        harr(label: "⇄ both ways"),
        obox("process B", "opens FIFO", fill: o-warm, sc: o-rust, w: 100%),
      ) \
      #v(3pt)
      #align(center)[#text(size: 6.8pt, fill: o-muted)[UNIX `mkfifo()` (half-duplex, same machine) \ Windows `CreateNamedPipe()` (full-duplex, network allowed)]]
    ],
  )
]

#pitfall[
  *Frequent T/F traps.* *Named pipes do not require a parent–child relationship* (Midterm 2019b Q2.5 is false). *Direct communication names the other process; mailboxes belong to indirect communication* (Midterm 2019 T/F #5 and Final 2023 T/F #28 are false). *The degree of multiprogramming is the number of processes in memory, not the size of the ready queue* (Midterm 2019 T/F #8 false). *`abort()` terminates a child; `exit()` is normal self-termination* (Midterm 2019b Q2.3 false). *An IPC send/receive pair operates at the primitive level, and blocking send and blocking receive together form a rendezvous* (Midterm 2019b Q2.4 true). *A context switch is pure overhead* (Midterm 2019b Q2.2 true).
]

#source-note[Sources: Silberschatz 9e §3.6 pp. 136–147 (Figures 3.20–3.27, Table 3.1) · Lecture 03 slides 40–50 (deck labels 3.51–3.62) · Midterm 2019 Q1, Midterm 2019b Q2.]

// =============================================================================
== Exam focus

The chapter is examined in two formats: *conceptual definitions and diagrams* (state diagram, PCB fields, schedulers, context switch, IPC) and *small traces* (fork counts and output order). Learn every transition arrow together with its trigger label, and practise saying which queue a process is in after each event.

#dtable(
  caption: [Chapter 3 exam question map: what each question type expects and where to revise it.],
  columns: (0.9fr, 1.6fr, 1.5fr),
  header: ("Exam item", "What is tested", "Where to revise"),
  rows: (
    ([Midterm 2026 Q2], [Five process states and the event/trigger for every transition; full state diagram (5 marks)], [§3.1 states and state diagram]),
    ([Midterm 2019b Q5], [State diagram with transitions and triggers (3 marks)], [§3.1; arrows Running→Ready, Running→Waiting, Waiting→Ready, etc.]),
    ([Midterm 2019b Q6], [Zombie vs orphan process (2 marks)], [§3.3 termination; `wait()` and `init` adopting orphans]),
    ([Midterm 2019b Q8], [Three sequential `fork()` calls: total processes and process tree (2 marks)], [§3.3; $2^3 = 8$ including parent]),
    ([Midterm 2019b Q2], [T/F on schedulers, context switch, abort, rendezvous, named pipes, interrupt atomicity], [§3.2–§3.6 definitions and pitfalls]),
    ([Midterm 2019 Q1], [T/F on direct communication/mailboxes, degree of multiprogramming, ready queue], [§3.2, §3.4 naming]),
    ([Midterm 2021 Q1], [MCQs: stack contents, microkernel message passing, device queue, child possibilities, context switch, Ready transitions, rendezvous, indirect mailbox, program vs process, short-term scheduler, direct-link property], [§3.1–§3.4; table of terms]),
    ([Midterm 2022 Q3–Q4], [Define process; two IPC models and direct vs indirect communication (4 marks)], [§3.1, §3.4; use a diagram and examples]),
    ([Midterm 2022 T/F #6–#8], [Threads share one program counter? Process creation/deletion? Ready state definition?], [§3.1.4, §3.3, §3.1.2]),
    ([Final 2023 / Final 2024], [MCQs/T-F: PCB purpose, fork/exit, IPC models, waiting state, stack vs globals, scheduler frequency, multiprogramming goal, context switch saves registers + PC, degree of multiprogramming, zero-capacity buffering, client stub, indirect=mailbox], [Whole chapter; recap table below]),
    ([Final 2025 Q1 #14–15, #17 (PDF p. 1); Q2 #24–25 (PDF p. 2)], [T/F and MCQ: ready vs waiting, shared-memory vs message-passing IPC, cascading termination, pipes, and the process definition], [§3.1–3.4, 3.6; Lecture 03 slides 4–50]),
  ),
)

#keypoint[
  *Answer templates.* For *define process*, write: a program in execution; an active entity with a program counter and associated resources; a program is passive, a process is active. For *zombie vs orphan*, write: a zombie has terminated but its parent has not yet called `wait()`, so its exit status and process-table entry remain; an orphan is still executing or ready but its parent has terminated without calling `wait()`, so `init` (pid 1) adopts it and later collects its status. For *IPC models*, name shared memory (region set up once, processes read/write directly, programmer handles synchronization) and message passing (`send`/`receive` through the kernel, suited to distributed systems), then contrast direct (names the process, one link per pair, exactly two processes) with indirect (mailboxes, link only if shared, many processes per link, several links per pair).
]

#pitfall[
  *Last-minute traps.*
  - A multi-threaded process does *not* have a single program counter for all threads: each thread has its own program counter, registers, and stack.
  - The *stack* holds temporary data (function parameters, return addresses, local variables); *global variables* live in the data section, not the stack.
  - Only one process per processor can be *Running*; many may be *Ready* or *Waiting*.
  - A process never moves directly from Waiting to Running: Waiting → Ready (event completion) → Running (dispatch).
  - A zero-capacity message link has *no buffering*: a sender blocks until the receiver receives. Bounded capacity $n$: sender blocks only when the queue is full. Unbounded: sender never blocks.
  - *At most once* RPC uses a timestamp/history of requests; *exactly once* adds acknowledgment and retransmission.
  - The *short-term* scheduler runs most frequently (every ~100 ms); the *long-term* scheduler runs most infrequently and controls the degree of multiprogramming.
]

#exam-note[
  *Worked practice (no peeking until you have written your answer).*
  + Draw the five-state process diagram and label all six transitions and their triggers. *(Answer: New→Ready admitted; Ready→Running scheduler dispatch; Running→Ready interrupt; Running→Waiting I/O or event wait; Waiting→Ready I/O or event completion; Running→Terminated exit.)*
  + A program executes `fork(); fork(); fork();` and every process runs to completion. How many processes exist in total? *(Answer: 8 including the original parent, 7 created.)*
  + What does `fork()` return to the child and to the parent? *(Answer: 0 to the child; the child's pid (> 0) to the parent.)*
  + Why is a context switch considered overhead? What two things must be saved? *(Answer: the CPU performs no user work during the switch; the register contents and the program counter are saved in the PCB.)*
  + A pipe is created with `pipe(fd)` and used between a parent and its child. Which descriptor is read and which is written? *(Answer: `fd[0]` read, `fd[1]` write.)*
]

#source-note[Sources: Silberschatz 9e §§3.1–3.4, 3.6 and Lecture 03 slides 4–50; past-paper map from Midterm 2019, 2019b, 2021, 2022, 2026 and Finals 2023–2025. Final 2025 items: `OS Final 2025.pdf`, pp. 1–2; the question map paraphrases the paper.]
