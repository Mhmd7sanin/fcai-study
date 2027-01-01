#import "../lib/os.typ": *

#show: os-guide-doc.with(
  chapter-label: "Chapter 2",
  title: "Operating-System Structures",
  range: "Sections 2.1–2.7, 2.10",
  description: "How an operating system presents itself to programs and users: the services it provides, the command-line and graphical interfaces, the system-call gateway and its three parameter-passing methods, system programs, design goals, the classic kernel structures, and the boot sequence.",
  lectures: "Lecture 02",
  exam-matters: "Chapter 2 is examined through short essays and objective items. The three parameter-passing methods are a 3-mark essay in Midterm 2019 Q2, Midterm 2019 (second version) Q3 and Midterm 2021 Q3, and part of Final 2023 Q4 (6 marks), which also asks for the purpose of system calls and the purpose of system programs. Midterm 2019b Q4 asks for mechanism vs policy. Objective items test service classification (user vs system), microkernel message passing, layered-OS layer order, loadable modules, command interpreters, hybrid systems, bootstrap/EPROM, and the names of system calls (fork/exit).",
)

// Denser body typography keeps this chapter inside the 12–22 page target
// without touching the shared template.
#set text(size: 9.6pt)
#set par(leading: 0.56em, spacing: 0.72em)

// ---- Local helpers (built from the shared palette and components) ----------

#let bstep(num, name, where, body, fill: white, sc: o-blue) = grid(
  columns: (20pt, 1fr),
  column-gutter: 6pt,
  align: (center + horizon, left + horizon),
  opill(num, fill: fill, sc: sc),
  block(width: 100%, inset: (x: 6pt, y: 3.5pt), radius: 2pt, stroke: 0.65pt + sc, fill: fill)[
    #text(font: "DejaVu Sans", size: 7.5pt, weight: "bold", fill: sc)[#name] #h(0.35em) #text(font: "DejaVu Sans", size: 6.5pt, fill: o-muted)[#where] \
    #text(size: 7.9pt)[#body]
  ],
)

#let down = align(center)[#text(size: 9pt, fill: o-muted)[↓]]

// ============================================================================
== 2.1 Operating-System Services

An operating system provides an *environment for the execution of programs* and offers services both to programs and to the users of those programs. The exact set differs from one system to another, but the common services fall into two classes: one set is *helpful to the user*, and a second set exists for the *efficient operation of the system itself* by sharing resources among users and jobs.

#diagram(caption: [A map of operating-system services (based on textbook Figure 2.1). Users reach the operating system through a user interface — one of the user-oriented services — and every request ultimately becomes a system call. The six blue services exist for the convenience of the programmer and user; the three warm services exist for the efficient operation and protection of the system.])[
  #align(center)[#opill("Users and user programs")]
  #v(3pt)
  #grid(columns: (1fr, 1fr, 1fr), gutter: 4pt,
    obox("GUI", [windows, icons, menus, pointer], fill: white, w: 100%),
    obox("Batch", [commands and directives collected in files], fill: white, w: 100%),
    obox("Command line", [text commands typed at a prompt], fill: white, w: 100%),
  )
  #v(2pt)
  #align(center)[#text(font: "DejaVu Sans", size: 6.8pt, fill: o-muted)[user interfaces — the first user-oriented service]]
  #v(2pt)
  #down
  #align(center)[#opill("System calls — the programming interface to the OS", fill: o-warm, sc: o-rust)]
  #v(3pt)
  #block(width: 100%, stroke: 0.7pt + o-blue, radius: 2pt, inset: (x: 6pt, y: 5pt), fill: white)[
    #align(center)[#text(font: "DejaVu Sans", size: 7.1pt, weight: "bold", fill: o-blue)[FUNCTIONS HELPFUL TO THE USER]]
    #v(2pt)
    #grid(columns: (1fr, 1fr, 1fr), gutter: 4pt, row-gutter: 4pt,
      obox("User interface", [CLI, batch, or GUI — how the user commands the OS], fill: o-blue-soft, w: 100%),
      obox("Program execution", [load a program into memory, run it, and end it normally or abnormally], fill: o-blue-soft, w: 100%),
      obox("I/O operations", [read and write files or I/O devices; the OS mediates for protection and efficiency], fill: o-blue-soft, w: 100%),
      obox("File-system manipulation", [create, delete, read, write, list, and search files and directories; manage permissions], fill: o-blue-soft, w: 100%),
      obox("Communications", [exchange data between processes by shared memory or message passing, on one machine or across a network], fill: o-blue-soft, w: 100%),
      obox("Error detection", [detect and respond to errors in the CPU and memory, in I/O devices, and in user programs], fill: o-blue-soft, w: 100%),
    )
  ]
  #v(4pt)
  #block(width: 100%, stroke: 0.7pt + o-rust, radius: 2pt, inset: (x: 6pt, y: 5pt), fill: white)[
    #align(center)[#text(font: "DejaVu Sans", size: 7.1pt, weight: "bold", fill: o-rust)[FUNCTIONS FOR EFFICIENT SYSTEM OPERATION (RESOURCE SHARING)]]
    #v(2pt)
    #grid(columns: (1fr, 1fr, 1fr), gutter: 4pt,
      obox("Resource allocation", [allocate CPU cycles, main memory, file storage, and I/O devices among concurrent users and jobs], fill: o-warm, sc: o-rust, w: 100%),
      obox("Accounting", [record which users use how much of which resources — for billing or usage statistics], fill: o-warm, sc: o-rust, w: 100%),
      obox("Protection and security", [control all access to system resources; authenticate users; defend external I/O devices], fill: o-warm, sc: o-rust, w: 100%),
    )
  ]
  #v(3pt)
  #down
  #block(width: 100%, inset: (x: 6pt, y: 4pt), radius: 2pt, stroke: 0.75pt + o-ink, fill: rgb("#f6f4ef"))[
    #align(center)[#text(font: "DejaVu Sans", size: 7.4pt, weight: "bold")[OPERATING SYSTEM]]
  ]
  #v(2pt)
  #down
  #block(width: 100%, inset: (x: 6pt, y: 4pt), radius: 2pt, stroke: 0.75pt + o-ink, fill: rgb("#f6f4ef"))[
    #align(center)[#text(font: "DejaVu Sans", size: 7.4pt, weight: "bold")[HARDWARE]]
  ]
]

The *user-oriented* services are the ones a programmer or end user asks for directly:

- *User interface (UI)* — almost all operating systems have one. It can be a command-line interface (CLI), a batch interface, or a graphical user interface (GUI); some systems provide two or all three.
- *Program execution* — the system must be able to load a program into memory and run it, and the program must be able to end its execution normally or abnormally (indicating an error).
- *I/O operations* — a running program may need input or output involving a file or an I/O device. Because users cannot control devices directly (for efficiency and protection), the OS must provide the means.
- *File-system manipulation* — programs need to read and write files and directories, create and delete them by name, search for a file, and list file information. Some systems add permission management to allow or deny access.
- *Communications* — processes may need to exchange information on the same computer or across a network. Communication is implemented either by *shared memory* (processes read and write a common region) or by *message passing* (packets of information are moved by the OS).
- *Error detection* — errors may occur in the CPU and memory hardware (memory error, power failure), in I/O devices (parity error on disk, network failure, printer out of paper), or in the user program (arithmetic overflow, illegal memory access, excessive CPU time). For each error the OS should take the appropriate action to ensure correct and consistent computing.

The *system-oriented* services are not there to help an individual user but to keep the system itself efficient when resources are shared:

- *Resource allocation* — when multiple users or jobs run concurrently, resources must be allocated to each of them. Some resources (CPU cycles, main memory, file storage) need special allocation code; others (I/O devices) use general request-and-release code. CPU scheduling is an example.
- *Accounting* — the OS keeps track of which users use how much and what kinds of resources, either for billing or for accumulating usage statistics.
- *Protection and security* — *protection* ensures that all access to system resources is controlled, so that concurrent processes cannot interfere with each other or with the OS; *security* protects the system from outsiders — it starts with user authentication (usually a password) and extends to defending external I/O devices, such as network adapters, from invalid access attempts. Precaution is needed throughout the system.

#definition(title: "Operating-system service")[
  A facility that the operating system provides to programs and users. Services are requested either through a user interface (for people) or through system calls (for programs). The textbook divides them into services *helpful to the user* (user interface, program execution, I/O operations, file-system manipulation, communications, error detection) and services for *efficient system operation* (resource allocation, accounting, protection and security).
]

#example(title: "Classifying day-to-day requests")[
  When a compiler writes an object file to disk, that is *I/O operations* (writing to the device) plus *file-system manipulation* (creating the output file and checking permissions) — both user-oriented. When the OS decides which runnable process gets the next CPU slice, it is providing *resource allocation*, and when it charges that process's CPU time to your account it is providing *accounting* — both system-oriented. A crash caused by an illegal memory access is handled by *error detection*, which the textbook lists among the user-oriented services.
]

#keypoint[
  Memorise the split exactly: *six* user-oriented services (UI, program execution, I/O operations, file-system manipulation, communications, error detection) and *three* system-oriented services (resource allocation, accounting, protection and security). Exam statements like pairing "program execution" with "resource allocation" as both user-oriented are *false*.
]

#pitfall[
  Do not move *resource allocation* into the user-oriented list because users benefit from it indirectly. The textbook defines the second group as functions that exist "not for helping the user but rather for ensuring the efficient operation of the system itself". Also do not reclassify *error detection* as system-oriented just because the OS performs it: it is listed with the user-oriented services in both the slides and the textbook.
]

#exam-note[
  Tested as True/False and classification items (Midterm 2019 Q1; Final 2023 Q1). Read the statement for *one service from each group* joined by "and". The user-oriented list must be known in order because fill-in-the-blank and complete-the-statement items quote it.
]

#source-note[Source: Silberschatz 9e §2.1, pp. 55–58 · Lecture 02 slides 4–7 (textbook Figure 2.1).]

// ============================================================================
== 2.2 User and Operating-System Interface

There are two fundamental ways for people to interface with the operating system: a *command-line interface* (also called a command interpreter or shell) and a *graphical user interface* (GUI). A third form, the *batch interface*, reads commands and directives from files and executes them.

=== Command interpreters

A command interpreter allows users to enter commands that are performed by the operating system. Some operating systems include the interpreter in the kernel; others, such as Windows and UNIX, treat it as a special program that runs when a job is started or when a user first logs on. On systems that offer several interpreters to choose from, the interpreters are called *shells* — for example, on UNIX and Linux the Bourne shell, C shell, Bourne-Again shell, and Korn shell.

The main function of the command interpreter is to *get and execute the next user-specified command*. Commands can be implemented in two general ways:

#example(title: "Two ways a shell can implement `rm file.txt`")[
  *Approach 1 — the interpreter contains the code.* The shell jumps to its own code for the `rm` command, sets up the parameters, and makes the appropriate system call. The number of commands the shell can understand limits its size, because each command needs its own implementing code.
  \
  *Approach 2 — the command names a program (UNIX style).* The shell does not understand `rm` at all; it searches for a file named `rm`, loads that file into memory, and executes it with the parameter `file.txt`. The function of `rm` is defined completely by the code in the file `rm`. New commands can be added simply by creating new files with the right names, and the shell itself does not have to be changed.
]

=== Graphical user interfaces

A GUI lets users work with a mouse-based *window-and-menu system* built on the *desktop metaphor*. Icons on the screen represent programs, files, directories, and system functions; clicking a mouse button on an icon or menu item can invoke a program, select a file or directory (a *folder*), or open a menu of commands. GUIs originated in research at Xerox PARC in the early 1970s; the first GUI appeared on the Xerox Alto in 1973, and graphical interfaces became widespread with the Apple Macintosh in the 1980s. Microsoft's Windows 1.0 added a GUI to MS-DOS, and Mac OS X introduced the *Aqua* interface. UNIX systems traditionally used command lines but offer CDE, X-Windows, KDE, and GNOME.

On smartphones and tablets a mouse is impractical, so these systems use *touchscreen interfaces*: actions and selection are based on gestures such as pressing and swiping, and text is entered through a simulated keyboard on the screen.

#diagram(caption: [Two routes to the same system calls. A command interpreter either contains the code for a command or locates and runs a system program; a GUI turns pointer, icon, and menu (or touch) events into application and system-program launches. Below either interface, programs issue the same system calls to the kernel.])[
  #grid(columns: (1fr, 1fr), column-gutter: 10pt, align: (center + top, center + top),
    [
      #opill("CLI — command interpreter / shell", fill: o-blue-soft, sc: o-blue)
      #v(3pt)
      #obox("User types a command", [e.g. `rm file.txt` at the prompt], fill: o-blue-soft, w: 100%)
      #v(1pt)
      #text(size: 8pt, fill: o-muted)[↓]
      #v(1pt)
      #obox("Command interpreter", [gets the next user-specified command and executes it], fill: white, w: 100%)
      #v(1pt)
      #text(size: 8pt, fill: o-muted)[↓]
      #v(1pt)
      #grid(columns: (1fr, 1fr), gutter: 4pt, align: top,
        obox("Built into the shell", [the shell itself sets up parameters and makes the system call], fill: o-warm, sc: o-rust, w: 100%),
        obox("System program", [the shell finds `rm`, loads it, and runs it with `file.txt`; new commands need no shell change], fill: o-warm, sc: o-rust, w: 100%),
      )
      #v(4pt)
      #obox("System calls", [e.g. the calls that unlink a file and update its directory], fill: o-blue-soft, w: 100%)
    ],
    [
      #opill("GUI — desktop / window manager", fill: o-green-soft, sc: o-green)
      #v(3pt)
      #obox("User acts on the desktop", [mouse click, drag, menu, icon; on touchscreens: gestures and a virtual keyboard], fill: o-green-soft, sc: o-green, w: 100%)
      #v(1pt)
      #text(size: 8pt, fill: o-muted)[↓]
      #v(1pt)
      #obox("Desktop event loop", [identifies the icon, file, folder, or menu item; opens a window or launches a program], fill: white, w: 100%)
      #v(1pt)
      #text(size: 8pt, fill: o-muted)[↓]
      #v(1pt)
      #obox("Application or system program", [e.g. a file manager copies a file by calling the API], fill: o-warm, sc: o-rust, w: 100%)
      #v(4pt)
      #obox("System calls", [e.g. `open()`, `read()`, `write()`, `close()`], fill: o-green-soft, sc: o-green, w: 100%)
    ]
  )
  #v(4pt)
  #align(center)[
    #grid(columns: (auto, auto, auto, auto, auto), align: horizon,
      stage("System-call interface", fill: o-blue-soft, stroke-color: o-blue),
      arrow,
      stage("Kernel", fill: o-warm, stroke-color: o-rust),
      arrow,
      stage("Hardware", fill: rgb("#f6f4ef"), stroke-color: o-ink),
    )
  ]
  #v(1pt)
  #align(center)[#text(size: 7.4pt, fill: o-muted)[Both paths end at the same system calls: the interface changes how a request is expressed, not the underlying set of system calls.]]
]

=== Choosing an interface

The choice between CLI and GUI is mostly a matter of personal preference. System administrators and power users frequently prefer the CLI because it is more efficient and gives faster access to the activities they need; on some systems only a subset of functions is available through the GUI. Command-line interfaces also make repetitive tasks easier because their commands can be recorded in a file and run as a program — a *shell script* — which the command-line interface interprets rather than compiles. Most Windows users rely on the GUI and rarely use the command shell, while Mac OS X (partly built on a UNIX kernel) provides both the Aqua GUI and a command-line interface. UNIX and Linux are CLI-oriented with optional GUIs.

#keypoint[
  The user interface is substantially removed from the actual system structure, so the design of a friendly interface is not a direct function of the operating system. From the OS's point of view, user programs and system programs are not distinguished.
]

#pitfall[
  The command interpreter is *not* necessarily part of the kernel: Windows and UNIX run it as a special program at logon. Also, "GUI versus CLI" questions test trade-offs carefully — a GUI is more *intuitive and user-friendly*, but a CLI is more *efficient and scriptable* for power users. Do not claim that a GUI is automatically faster, more powerful, or more portable than a CLI.
]

#exam-note[
  Final 2024 Q1 asks for the main function of the command interpreter: *to get and execute the next user-specified command*. Final 2023 Q2 asks for the advantage of a GUI over a CLI: *more intuitive and user-friendly*. Batch interfaces and shells (Bourne, C, Korn, Bourne-Again) are easy fill-in items.
]

#source-note[Source: Silberschatz 9e §2.2, pp. 58–62 · Lecture 02 slides 8–12.]

// ============================================================================
== 2.3 System Calls

System calls provide an *interface to the services made available by the operating system*. They are generally available as routines written in C and C++ (for example, the `read()` and `write()` functions), although some low-level tasks that must access hardware directly may need assembly-language instructions.

#definition(title: "System call")[
  A system call is the programming interface through which a running program requests a service from the operating system. Executing a system call *traps* the processor into kernel mode; the system-call interface uses a call number to invoke the right kernel routine, which performs the service and returns status and any return values to the caller.
]

=== A worked system-call sequence: copying a file

Even a simple program makes heavy use of the OS. To copy the contents of one file to another, a program must first acquire the two file names (possibly by prompting and reading from the keyboard or by opening a window), then open the input file and create the output file, then loop reading from the input and writing to the output until the read fails, and finally close the output file, print a completion message, and terminate. Each of these steps is a system call, and each can fail — the input file may not exist or may be protected, the output file may already exist, a read may hit end-of-file or a hardware error, and a write may run out of disk space.

```c
#include <unistd.h>
#include <fcntl.h>

int main(void)
{
    char    buf[4096];
    ssize_t n;
    int in  = open("source.txt", O_RDONLY);              /* open input file   */
    int out = open("dest.txt", O_WRONLY | O_CREAT, 0644); /* create output file */

    if (in < 0 || out < 0) return 1;                     /* error path        */
    while ((n = read(in, buf, sizeof buf)) > 0)          /* read from input   */
        write(out, buf, n);                              /* write to output   */
    close(in);
    close(out);
    return 0;                                            /* terminate normally */
}
```

The generic sequence is summarised in textbook Figure 2.5: acquire input name → open input → create output → loop (read, write) until read fails → close → write completion message → terminate normally. A real system executes thousands of system calls every second, yet most programmers never see this level because they program against an API.

#definition(title: "API and system-call interface")[
  An *application programming interface* (API) specifies the set of functions available to a programmer, with their parameters and return values. The three most common APIs are the *Windows API* (Win32) for Windows, the *POSIX API* for POSIX-based systems (virtually all versions of UNIX, Linux, and Mac OS X), and the *Java API* for programs running on the Java virtual machine. Behind the scenes, the API functions invoke the actual system calls. The *system-call interface* is the run-time support layer — for C on UNIX/Linux it is the library `libc` — that intercepts API calls, puts the system-call number and arguments in place, executes the trap, and returns the result.
]

#example(title: "`printf()` is a library call; `write()` is the system call")[
  When a C program calls `printf("Greetings")`, the standard C library intercepts the call and invokes the `write()` system call (or calls) in the kernel. The kernel performs the write in kernel mode and returns the value to the library, which passes it back to the program. In the same way, the Windows API call `CreateProcess()` invokes the `NTCreateProcess()` system call in the Windows kernel.
]

Why do programmers use an API rather than invoking system calls directly?

- *Portability* — a program written to an API can be compiled and run on any system that supports the same API (architectural differences still exist, but the API hides most of them).
- *Simplicity* — actual system calls can be more detailed and difficult to work with than the API; the API and its run-time library hide the mechanics of the trap, the call numbers, and the parameter conventions.
- *Strong correspondence* — many POSIX and Windows API functions correspond closely to a native system call, so the API does not lose the power of the OS.

As an example of a standard API, the UNIX function `read()` has the signature `ssize_t read(int fd, void *buf, size_t count)`: `fd` is the file descriptor, `buf` is the buffer, and `count` is the maximum number of bytes to read. It returns the number of bytes read, `0` at end of file, or `-1` on error.

=== System-call implementation: numbers and the dispatch table

Typically, a *number* is associated with each system call, and the system-call interface maintains a *table* indexed by those numbers. The interface invokes the intended system call in the OS kernel and returns the status of the call and any return values. The caller needs to know nothing about how the system call is implemented or what it does during execution; it only has to obey the API and understand what the OS will do as a result of the call.

#diagram(caption: [How a user application invokes a system call such as `open()` or `read()` (based on textbook Figures 2.6, 2.7 and 2.17). The request goes down the left side; the result returns up the right. The dashed line is the user/kernel mode boundary: the API wrapper runs in user mode and the trap instruction switches the processor to kernel mode.])[
  #grid(
    columns: (1.1fr, 0.9fr),
    column-gutter: 10pt,
    row-gutter: 1pt,
    align: (center + horizon, center + horizon),
    opill("Request path — user → kernel", fill: o-blue-soft, sc: o-blue),
    opill("Return path — kernel → user", fill: o-green-soft, sc: o-green),
    obox("User program (user mode)", [e.g. `n = read(fd, buf, 100);`], fill: o-blue-soft, w: 100%),
    box(width: 100%, inset: (x: 4pt, y: 3pt))[#text(size: 7.6pt)[the wrapper returns `n` — bytes read, or `-1` on error]],
    varr(),
    varr(label: "status"),
    obox("API / system-call wrapper (e.g. libc `read()`)", [places the call number and arguments, then executes a `trap` (`syscall`) instruction], fill: white, w: 100%),
    box(width: 100%, inset: (x: 4pt, y: 3pt))[#text(size: 7.6pt)[library returns control to the caller]],
    varr(label: "trap → switch to kernel mode"),
    varr(label: "return to user mode"),
    grid.cell(colspan: 2)[
      #box(width: 100%)[
        #align(left)[#text(font: "DejaVu Sans", size: 6.4pt, weight: "bold", fill: o-blue)[USER MODE]]
        #v(-3pt)
        #line(length: 100%, stroke: (paint: o-rust, thickness: 0.9pt, dash: "dashed"))
        #v(-3pt)
        #align(left)[#text(font: "DejaVu Sans", size: 6.4pt, weight: "bold", fill: o-rust)[KERNEL MODE]]
      ]
    ],
    obox("System-call interface", [dispatch table indexed by the system-call number → selects the kernel routine], fill: o-warm, sc: o-rust, w: 100%),
    box(width: 100%, inset: (x: 4pt, y: 3pt))[#text(size: 7.6pt)[status and return values passed back]],
    varr(),
    varr(),
    obox("OS kernel routine", [validates parameters and performs the service (file system, memory manager, scheduler, device driver …)], fill: o-warm, sc: o-rust, w: 100%),
    box(width: 100%, inset: (x: 4pt, y: 3pt))[#text(size: 7.6pt)[service completes; result and status]],
    varr(label: "requests device / I/O"),
    varr(label: "interrupt signals completion"),
    obox("Hardware", [device controllers, disk, timer, interrupts], fill: rgb("#f6f4ef"), sc: o-ink, w: 100%),
    [],
  )
]

#pitfall[
  The API function and the system call are *not* the same thing. `printf()` is a library routine; `write()` is the system call underneath it. The system-call interface is a dispatch mechanism, not the API. Also remember that hardware provides two modes — user mode and kernel mode — not three (a "system mode" is a common distractor).
]

=== Passing parameters to system calls

Often more information is required than simply the identity of the desired system call — for example, to read input we must specify the source file or device, the buffer address, and the length to read. The exact type and amount of information vary with the OS and the call. The textbook gives *three general methods* for passing parameters to the operating system.

*Method 1 — registers (simplest).* The parameters are placed directly in processor registers. The limitation is obvious: there may be more parameters (or larger parameters) than there are registers available for the purpose.

#diagram(caption: [Method 1 — registers. The simplest method: the call number and every parameter are placed directly in registers, and the kernel reads them from there. It is limited by the number of registers.])[
  #grid(columns: (1fr, 24pt, 1fr), column-gutter: 4pt, align: horizon,
    [
      #align(center)[#opill("User program")]
      #v(3pt)
      #grid(columns: (1fr, 1fr, 1fr, 1fr), gutter: 3pt,
        obox("R1", [call no.], fill: o-blue-soft, w: 100%),
        obox("R2", [param 1], fill: o-blue-soft, w: 100%),
        obox("R3", [param 2], fill: o-blue-soft, w: 100%),
        obox("R4", [param 3], fill: o-blue-soft, w: 100%),
      )
      #v(2pt)
      #align(center)[#text(size: 7.4pt, fill: o-muted)[load values into registers, then `trap`]]
    ],
    harr(),
    obox("OS kernel", [reads the call number and all parameters directly from the registers], fill: o-green-soft, sc: o-green, w: 100%),
  )
]

*Method 2 — a block or table in memory.* When there are too many parameters for registers, the parameters are stored in a block (table) in memory and the *address of the block* is passed as a parameter in a register. This is the approach taken by Linux and Solaris.

#diagram(caption: [Method 2 — block/table in memory. The program puts the parameters in a table, places the table's address in a register (X), and issues the system call; the kernel follows X and reads the parameters from memory. Used by Linux and Solaris.])[
  #grid(columns: (0.95fr, 22pt, 0.8fr, 22pt, 0.95fr), column-gutter: 3pt, align: horizon,
    [
      #align(center)[#opill("User program")]
      #v(3pt)
      #obox("Register X", [address of the table], fill: o-blue-soft, w: 100%)
      #v(2pt)
      #align(center)[#text(size: 7.3pt)[load address X \
        `system call 13`]]
    ],
    harr(),
    [
      #align(center)[#opill("Memory block / table", fill: o-warm, sc: o-rust)]
      #v(3pt)
      #grid(columns: (1fr,), gutter: 2pt,
        obox("", [param 1], fill: white, sc: o-rust, w: 100%),
        obox("", [param 2], fill: white, sc: o-rust, w: 100%),
        obox("", [param 3], fill: white, sc: o-rust, w: 100%),
        obox("", [⋯  param N], fill: white, sc: o-rust, w: 100%),
      )
    ],
    harr(),
    obox("OS kernel", [follows X and uses the parameters stored in the table], fill: o-green-soft, sc: o-green, w: 100%),
  )
]

*Method 3 — the stack.* Parameters are placed (pushed) onto the stack by the program and popped off the stack by the operating system. The block and stack methods do not limit the number or length of parameters being passed.

#diagram(caption: [Method 3 — the stack. The program pushes the parameters; the OS pops them in reverse order. Like the block method, the stack does not limit the number or length of parameters.])[
  #grid(columns: (1fr, 22pt, 0.72fr, 22pt, 1fr), column-gutter: 3pt, align: horizon,
    [
      #align(center)[#opill("User program")]
      #v(3pt)
      #align(center)[#text(size: 7.4pt)[`push param 3` \
        `push param 2` \
        `push param 1`]]
      #v(2pt)
      #align(center)[#text(size: 7.2pt, fill: o-muted)[then execute the `trap`]]
    ],
    harr(),
    [
      #align(center)[#opill("Stack", fill: o-warm, sc: o-rust)]
      #v(3pt)
      #obox("", [param 3], fill: white, sc: o-rust, w: 100%)
      #v(1pt)
      #obox("", [param 2], fill: white, sc: o-rust, w: 100%)
      #v(1pt)
      #obox("", [param 1 ← top], fill: o-warm, sc: o-rust, w: 100%)
      #v(1pt)
      #align(center)[#text(size: 6.8pt, fill: o-muted)[grows ↓]]
    ],
    harr(),
    obox("OS kernel", [pops the parameters from the stack — last pushed, first popped], fill: o-green-soft, sc: o-green, w: 100%),
  )
]

#data-table(
  columns: (0.85fr, 1.6fr, 1fr, 1.35fr),
  header: ("Method", "Where the parameters live", "How the kernel gets them", "Limit"),
  rows: (
    ([Registers], [In processor registers, together with the call number], [Read directly from the named registers], [Limited by the number of available registers]),
    ([Block / table], [In a block (table) in main memory; its starting address is in one register], [The kernel follows the address in the register and reads the table], [No limit on the number or length of parameters (Linux, Solaris)]),
    ([Stack], [Pushed onto the stack by the program], [The kernel pops them off the stack], [No limit on the number or length of parameters]),
  ),
)

#example(title: "Passing parameters for `read()`")[
  *Registers:* put `fd`, the address `buf`, and `count` in three separate registers (plus the read call number). \
  *Block:* store a table `{ fd, buf, count }` in memory, put the table's address in register `X`, and issue the read call — the kernel reads the three entries from the table at `X`. \
  *Stack:* push `count`, then the address `buf`, then `fd`; the kernel pops `fd`, `buf`, and `count` off the stack. \
  Notice why the block and stack methods are preferred when a call takes many or large arguments: neither is limited by the register file.
]

#exam-note[
  *The three parameter-passing methods are the most repeated essay in this chapter* — 3 marks in Midterm 2019 Q2, Midterm 2019 (second version) Q3 and Midterm 2021 Q3, and one third of Final 2023 Q4. Answer template: (1) *registers* — simplest, parameters placed in registers, limited by the number of registers; (2) *block/table* — parameters stored in a block in memory and the block's address passed in a register, used by Linux and Solaris; (3) *stack* — parameters pushed onto the stack by the program and popped by the OS. Finish with the sentence that block and stack methods do *not* limit the number or length of parameters. A one-line sketch of each method earns full marks if you have time.
]

#source-note[Source: Silberschatz 9e §2.3, pp. 62–66 (Figures 2.5–2.7, 2.17) · Lecture 02 slides 13–19.]

// ============================================================================
== 2.4 Types of System Calls

System calls can be grouped roughly into *six major categories*: process control, file management, device management, information maintenance, communications, and protection. The names used in programs are generic; each operating system has its own actual names, and Linux follows the UNIX/POSIX naming.

#figure(
  kind: "table",
  supplement: [Table],
  caption: [The six categories of system calls with representative Linux/UNIX and Windows examples (based on textbook Figure 2.8 and the "Examples of Windows and UNIX System Calls" table).],
  [#data-table(
    columns: (0.78fr, 1.18fr, 1.02fr, 1.42fr),
    header: ("Type", "What the calls do", "Linux / UNIX examples", "Windows examples"),
    rows: (
      ([*Process control*], [End or abort a program; load and execute; create and terminate a process; get or set process attributes; wait for time or an event; signal an event; allocate and free memory], [`fork()`, `exec()`, `exit()`, `wait()`], [`CreateProcess()`, `ExitProcess()`, `WaitForSingleObject()`]),
      ([*File management*], [Create or delete a file; open and close; read, write, and reposition; get or set file attributes], [`open()`, `read()`, `write()`, `close()`], [`CreateFile()`, `ReadFile()`, `WriteFile()`, `CloseHandle()`]),
      ([*Device management*], [Request or release a device; read, write, and reposition; get or set device attributes; logically attach or detach devices], [`ioctl()`, `read()`, `write()`], [`SetConsoleMode()`, `ReadConsole()`, `WriteConsole()`]),
      ([*Information maintenance*], [Get or set the time and date; get or set system data; get or set process, file, or device attributes], [`getpid()`, `alarm()`, `sleep()`], [`GetCurrentProcessID()`, `SetTimer()`, `Sleep()`]),
      ([*Communications*], [Create or delete a communication connection; send and receive messages; create and attach shared memory; transfer status; attach or detach remote devices], [`pipe()`, `shm_open()`, `mmap()`], [`CreatePipe()`, `CreateFileMapping()`, `MapViewOfFile()`]),
      ([*Protection*], [Control access to resources; get and set permissions; allow or deny user access], [`chmod()`, `umask()`, `chown()`], [`SetFileSecurity()`, `InitializeSecurityDescriptor()`]),
    ),
  )],
)

=== Process control

A running program needs to be able to halt its execution normally (`end()`) or abnormally (`abort()`). When a program terminates abnormally or traps on an error, a *dump of memory* (a core dump) is sometimes written to disk and can be examined by a *debugger* — a system program for finding and correcting bugs. Under normal or abnormal termination, the OS must transfer control to the invoking command interpreter, which then reads the next command. The program may also define an *error level*: a higher value means a more severe error, and normal termination can be treated as error level 0.

Other process-control calls *load* and *execute* another program, *create* and *terminate* processes, get and set process attributes (such as priority and maximum execution time), *wait* for time or for an event, *signal* an event, *allocate and free memory*, and acquire or release *locks* on shared data. The fork/exec sequence of a UNIX shell shows how these calls fit together:

```c
/* How a UNIX-style shell runs a program (multitasking system) */
pid_t pid = fork();                      /* create a new process         */
if (pid == 0) {                          /* child process                */
    execlp("ls", "ls", "-l", NULL);      /* load and execute "ls"        */
    _exit(127);                          /* reached only if exec fails   */
}
waitpid(pid, NULL, 0);                   /* parent waits for the child   */
```

The two classic examples contrast *single-tasking* and *multitasking* systems. *MS-DOS* is single-tasking: when a command is issued it loads the program into memory, overwriting most of itself (including the command interpreter) to give the program as much memory as possible, sets the instruction pointer to the program's first instruction, and when the program terminates reloads the overwritten part of the command interpreter from disk. *FreeBSD* (and UNIX-like systems) is multitasking: the shell stays in memory and uses `fork()` to create a new process, `exec()` to load the selected program into it, optionally `wait()`, and the program ends with `exit()`, returning a status code (0 or nonzero) to the shell.

=== File management

The file system provides calls to `create()` and `delete()` files (each needs the file name and perhaps attributes), `open()` and `close()` a file, `read()`, `write()`, and `reposition()` (rewind or skip), and `get file attributes()` / `set file attributes()`. Attributes include the file name, type, protection codes, and accounting information. Directories need the same set of operations for organising files. Some systems add calls such as move and copy, while others implement them as APIs or system programs built on the basic calls.

=== Device management

A process needs resources to execute — main memory, disk drives, file access, and so on. A system with multiple users may require a process to first `request()` a device to ensure exclusive use, and `release()` it when finished; these resemble `open()` and `close()` for files. Once a device is allocated, the process can `read()`, `write()`, and `reposition()` it. Some systems allow unmanaged access to devices, which creates the hazard of device contention and possible deadlock. Physical devices and virtual/abstract devices (such as files) are treated alike: UNIX, for example, merges files and devices into a combined file–device structure and identifies devices by special file names.

=== Information maintenance

Many calls simply transfer information between the user program and the OS: get or set the time and date, get system data (number of users, OS version, free memory or disk space), and get or set process, file, or device attributes. Debugging calls include `dump()` memory, program trace (each system call is listed as it executes), and *single step* (the CPU traps after every instruction so a debugger can inspect state). A *time profile* records the program counter at frequent timer interrupts to show where the program spends its time. The OS also keeps information about all processes, accessed with get/set process attribute calls.

=== Communications

There are two models of interprocess communication (IPC):

- *Message-passing model* — communicating processes exchange messages to transfer information, either directly or indirectly through a common *mailbox*. Before communication, a connection must be opened: the name of the other communicator must be known (a host name or IP address, and a process name translated to an identifier by `get hostid()` and `get processid()`). Connection calls include `open connection()`, `close connection()`, and `accept connection()`; a receiving *daemon* (server) waits with `wait for connection()` and then exchanges messages with the client using `read message()` and `write message()`. Message passing is useful for exchanging smaller amounts of data (no conflicts to avoid) and is easier for intercomputer communication.
- *Shared-memory model* — processes use `shared memory create()` and `shared memory attach()` to create and gain access to regions of memory. Because the OS normally prevents one process from touching another's memory, the processes must agree to remove that restriction. They then read and write the shared region directly; the format of the data is up to the processes, not the OS, and the processes must ensure they do not write to the same location at the same time. Shared memory gives maximum speed and convenience within one computer, at the cost of protection and synchronisation problems.

#example(title: "Matching a task to a system-call category")[
  - Start a new process → *process control* (`fork()` / `CreateProcess()`). \
  - Copy a file → *file management* (`open()`, `read()`, `write()`, `close()`). \
  - Read a key press from the console → *device management* (`read()` / `ReadConsole()`). \
  - Ask for the current process ID or the time → *information maintenance* (`getpid()`, `time()`). \
  - Send a message to another process → *communications* (`pipe()`, shared memory, sockets). \
  - Make a file readable only by its owner → *protection* (`chmod()` / `SetFileSecurity()`).
]

=== Protection

Protection provides a mechanism for controlling access to the resources provided by the computer system. Although it was historically a concern only on multiprogrammed multiuser systems, networking and the Internet make protection relevant to every system, from servers to mobile devices. Typical calls are `set permission()` and `get permission()` (manipulating the permission settings of resources such as files and disks) and `allow user()` / `deny user()` (specifying whether particular users may access certain resources).

#keypoint[
  Learn the *six* categories in order — process control, file management, device management, information maintenance, communications, protection — and one real call for each. Most matching/MCQ items simply give a call name and ask for its category: `fork()`/`exit()` → process control; `open()`/`read()`/`write()` → file management (or device management, because UNIX uses the same calls for devices); `getpid()`/`sleep()` → information maintenance; `pipe()`/`mmap()` → communications; `chmod()`/`chown()` → protection.
]

#pitfall[
  Do not confuse the *system call* that does the work with the *system program* that the user runs. `ls` is a system program; `fork()`/`exec()`/`open()`/`read()` are system calls. Also, `read()` and `write()` appear under both file management and device management — that is intentional, because UNIX treats devices as files.
]

#exam-note[
  Final 2023 Q2 asks which UNIX calls create and terminate a process — `fork()` and `exit()`. Matching items ask for the category of a call, and T/F items mix the communication models with the device calls. Learn the table's four columns: category, what it does, a Linux/UNIX name, a Windows name.
]

#source-note[Source: Silberschatz 9e §2.4, pp. 66–73 (Figures 2.8–2.10 and the Windows/UNIX system-call table) · Lecture 02 slides 20–25.]

// ============================================================================
== 2.5 System Programs

Another aspect of a modern system is its collection of *system programs*, also called *system utilities*. They provide a convenient environment for program development and execution. Some of them are simply user interfaces to system calls; others are considerably more complex. The logical hierarchy is: hardware → operating system → system programs → application programs. Most users' view of the operating system is defined by system programs (and applications), not by the actual system calls.

#figure(
  kind: "table",
  supplement: [Table],
  caption: [The categories of system programs and what each provides (textbook §2.5; slide categories).],
  [#data-table(
    columns: (0.95fr, 2.6fr),
    header: ("Category", "What the programs do (examples)"),
    rows: (
      ([*File management*], [Create, delete, copy, rename, print, dump, list, and generally manipulate files and directories]),
      ([*Status information*], [Ask the system for the date, time, available memory or disk space, number of users; and give detailed performance, logging, and debugging information. Some systems provide a *registry* to store and retrieve configuration information]),
      ([*File modification*], [Text editors to create and modify files; commands to search file contents or transform text]),
      ([*Programming-language support*], [Compilers, assemblers, debuggers, and interpreters for common languages (C, C++, Java, PERL …), often supplied with the OS or available as a download]),
      ([*Program loading and execution*], [Absolute loaders, relocatable loaders, linkage editors, overlay loaders; debugging systems for high-level and machine language]),
      ([*Communications*], [Create virtual connections among processes, users, and computers: send messages, browse web pages, send e-mail, log in remotely, transfer files]),
      ([*Background services*], [Launched at boot time. Some run only to complete a task, others run until the system is halted — *services*, *subsystems*, or *daemons* (disk checking, process scheduling, error logging, printing). They run in user context, not kernel context]),
      ([*Application programs*], [Web browsers, word processors, spreadsheets, database systems, games. They do not pertain to the system itself, are run by users, and are not typically considered part of the OS]),
    ),
  )],
)

#diagram(caption: [Where system programs sit (based on textbook Figure 1.1 and §2.5). The user sees applications and system programs, not system calls; system programs are ordinary user-mode programs built on the API and the system-call interface.])[
  #grid(columns: (1fr, 0.72fr), column-gutter: 10pt, align: (center + horizon, left + horizon),
    [
      #obox("Application programs", [web browsers, word processors, spreadsheets, database systems, games], fill: o-blue-soft, w: 100%)
      #v(1pt)
      #text(size: 8pt, fill: o-muted)[↓]
      #v(1pt)
      #obox("System programs (system utilities)", [file management · status information · file modification · programming-language support · program loading and execution · communications · background services], fill: o-warm, sc: o-rust, w: 100%)
      #v(1pt)
      #text(size: 8pt, fill: o-muted)[↓]
      #v(1pt)
      #obox("System-call interface and library", [API wrappers such as `libc` trap into the kernel], fill: white, w: 100%)
      #v(1pt)
      #text(size: 8pt, fill: o-muted)[↓]
      #v(1pt)
      #obox("Operating-system kernel", [the services themselves], fill: rgb("#f6f4ef"), sc: o-ink, w: 100%)
      #v(1pt)
      #text(size: 8pt, fill: o-muted)[↓]
      #v(1pt)
      #obox("Hardware", [], fill: rgb("#f6f4ef"), sc: o-ink, w: 100%)
    ],
    [
      #text(size: 7.6pt)[*User view.* What most people call "the operating system" is defined by the applications and system programs they see — the shell, desktop, file manager, compiler, editor.] \
      #v(3pt)
      #text(size: 7.6pt)[*Programmer view.* System programs are ordinary user-mode programs built on the API; underneath, they issue system calls.] \
      #v(3pt)
      #text(size: 7.6pt)[*Kernel view.* The OS does not distinguish user programs from system programs — both call the same system-call interface.]
    ]
  )
]

#example(title: "The UNIX `cp` command: a system program over system calls")[
  When the user types `cp a.txt b.txt`, the shell locates and runs the system program `cp`. `cp` parses its arguments, calls `open()` on the source file, `open()` or `creat()` on the destination, loops calling `read()` and `write()` on a buffer, checks for errors (unreadable source, disk full), closes both files, and exits with a status code. The user sees one command; the shell sees one program; the kernel sees a sequence of system calls. A command interpreter could instead contain the logic of `cp` itself, but UNIX keeps it as a separate program so that new commands can be added without changing the shell.
]

#pitfall[
  System programs are *not* system calls and they do not run in kernel mode; they are user-mode utilities that invoke system calls. Some system programs are thin user interfaces to a single system call, but many are far more complex (compilers, editors, browsers). Background services (daemons) also run in user context. Application programs are not part of the operating system.
]

#exam-note[
  Final 2023 Q4 asks for the *purpose of system programs*, immediately after the purpose of system calls. Answer with the definition (convenient environment for program development and execution), the key phrase that most of the user's view of the OS is defined by system programs, at least four categories with examples, and the link: system programs are built on system calls (some are just user interfaces to them). The comparison table in the Exam focus shows the exact contrast the grader expects.
]

#source-note[Source: Silberschatz 9e §2.5, pp. 74–75 · Lecture 02 slides 28–31.]

// ============================================================================
== 2.6 Operating-System Design and Implementation

Designing an operating system is not a problem with a single complete solution, but some approaches have proved successful. The first step is to define *goals and specifications*. At the highest level, the design is affected by the choice of hardware and the type of system — batch, time sharing, single user, multiuser, distributed, real time, or general purpose. Below that level the requirements are hard to specify precisely; they are usually divided into two groups:

- *User goals* — the system should be convenient to use, easy to learn, reliable, safe, and fast.
- *System goals* — the system should be easy to design, implement, and maintain, and it should be flexible, reliable, error-free, and efficient.

These requirements are vague: there is no general agreement on how to achieve them, and different environments produce very different systems (a real-time embedded system such as VxWorks versus a large multiuser mainframe system such as MVS). Specifying and designing an OS is therefore a highly creative software-engineering task.

#diagram(caption: [Design goals and the policy/mechanism split (textbook §2.6.1–2.6.2). A policy says *what* will be done; a mechanism says *how* to do it. A mechanism that is insensitive to policy changes lets policy be changed by redefining parameters, without rewriting code.])[
  #grid(columns: (1fr, 1fr), gutter: 6pt,
    [
      #align(center)[#opill("User goals", fill: o-blue-soft, sc: o-blue)]
      #v(3pt)
      #grid(columns: (1fr, 1fr), gutter: 3pt, row-gutter: 3pt,
        obox("Convenient", [], fill: white, w: 100%),
        obox("Easy to learn", [], fill: white, w: 100%),
        obox("Reliable", [], fill: white, w: 100%),
        obox("Safe", [], fill: white, w: 100%),
        obox("Fast", [], fill: white, w: 100%),
      )
    ],
    [
      #align(center)[#opill("System goals", fill: o-warm, sc: o-rust)]
      #v(3pt)
      #grid(columns: (1fr, 1fr), gutter: 3pt, row-gutter: 3pt,
        obox("Easy to design", [], fill: white, sc: o-rust, w: 100%),
        obox("Easy to implement", [], fill: white, sc: o-rust, w: 100%),
        obox("Easy to maintain", [], fill: white, sc: o-rust, w: 100%),
        obox("Flexible", [], fill: white, sc: o-rust, w: 100%),
        obox("Reliable / error-free", [], fill: white, sc: o-rust, w: 100%),
        obox("Efficient", [], fill: white, sc: o-rust, w: 100%),
      )
    ]
  )
  #v(5pt)
  #grid(columns: (1fr, 30pt, 1fr), column-gutter: 4pt, align: horizon,
    obox("Policy — WHAT will be done", [Example: how long the timer is set for a particular user; whether I/O-intensive programs get priority; which scheduling class a table selects], fill: o-blue-soft, sc: o-blue, w: 100%),
    [\ #align(center)[#text(size: 7.4pt, fill: o-muted)[implemented by]]],
    obox("Mechanism — HOW to do it", [Example: the timer interrupt and the code that switches to the kernel; a general priority mechanism], fill: o-green-soft, sc: o-green, w: 100%),
  )
]

=== Mechanisms and policies

One important design principle is the *separation of policy from mechanism*. *Mechanisms determine how to do something; policies determine what will be done.* For example, the timer construct is a *mechanism* for CPU protection, but deciding how long the timer should be set for a particular user is a *policy* decision.

The separation matters for *flexibility*. Policies are likely to change across places and over time; if each policy change required changing the underlying mechanism, the system would be rigid. A general mechanism insensitive to policy changes lets a change in policy require redefining only certain parameters. A priority mechanism, properly separated, can be used either to give I/O-intensive programs priority over CPU-intensive ones or to support the opposite policy. The textbook gives two contrasting examples:

- *Microkernel systems* take the separation to an extreme: the kernel implements only a basic set of primitive building blocks that are almost policy-free, and more advanced policies are added through user-created kernel modules or user programs. Solaris is an example: its scheduler was originally time-sharing, but in its modern version scheduling is controlled by loadable tables — depending on the table loaded, the system can be time-sharing, batch, real time, fair share, or a combination. A single "load new table" command makes a vast policy change.
- *Windows* sits at the other extreme: both mechanism and policy are encoded in the system to enforce a global look and feel, because the interface itself is built into the kernel and system libraries. Mac OS X has similar functionality.

Whenever a resource allocation decision is needed, a policy decision is being made; whenever the question is *how* rather than *what*, a mechanism is being determined.

#example(title: "Mechanism versus policy in one sentence each")[
  - *Timer:* the timer interrupt and the kernel's ability to regain control is the mechanism; the length of the time slice given to each user is the policy. \
  - *Scheduling:* the scheduler and its priority machinery are the mechanism; the rule "I/O-bound jobs get priority" (or "CPU-bound jobs get priority") is the policy. \
  - *Solaris:* the general-purpose scheduler is the mechanism; the loadable table that makes it time-sharing, batch, or real-time is the policy.
]

=== Implementation

Once designed, an operating system must be implemented. Because operating systems are collections of many programs written by many people over a long period, implementation varies widely. Early systems were written in assembly language; later systems began to use system-programming languages such as Algol and PL/1; today most are written in C or C++, and a real system is a mix: the lowest kernel levels in assembly, the main body in C, and system programs in C, C++, or scripting languages such as Perl, Python, and shell scripts.

The advantages of a higher-level language for an OS are the same as for application programs: the code can be written faster, is more compact, is easier to understand and debug, and compiler improvements improve the whole OS by recompilation. Most importantly, an OS written in a higher-level language is far easier to *port* to other hardware. For example, MS-DOS was written for the Intel 8088 in assembly and runs natively only on x86 (emulators allow it to run elsewhere, slowly); Linux is written mostly in C and runs natively on x86, SPARC, PowerPC, and other CPUs. The only disadvantages are reduced speed and increased storage requirements — no longer a major issue, because modern compilers optimize well and major performance gains come more from better data structures and algorithms than from hand-written assembly. Only a small part of an OS is critical to performance — the interrupt handler, I/O manager, memory manager, and CPU scheduler — and bottleneck routines can later be replaced with assembly if necessary.

#pitfall[
  Do not reverse the definitions: *policy* = what will be done (the rule), *mechanism* = how to do it (the machinery). The separation is desirable for *maximum flexibility when policies change*, not because it makes the OS faster, smaller, or simpler to implement.
]

#exam-note[
  Midterm 2019b Q4 (2 marks) asks for the difference between mechanism and policy and why separating them is desirable; Midterm 2021 Q1 tests the definition of "policy" (it determines what will be done); Final 2024 Q1 asks for the primary benefit of separating policy from mechanism (maximum flexibility if policy decisions need to be changed later). Use the timer example for two marks of credit.
]

#source-note[Source: Silberschatz 9e §2.6, pp. 75–78 · Lecture 02 slides 32–34.]

// ============================================================================
== 2.7 Operating-System Structure

A modern general-purpose operating system is a very large program. A common approach to managing its complexity is to partition the task into small components, or *modules*, each a well-defined portion of the system with carefully defined inputs, outputs, and functions. The textbook presents five ways of structuring an OS: simple structure, layered approach, microkernel, modules (loadable kernel modules), and hybrid systems.

=== Simple structure (MS-DOS and traditional UNIX)

Many operating systems do not have well-defined structures; they started small and grew beyond their original scope. *MS-DOS* is the classic example. It was written to provide the most functionality in the least space and was not carefully divided into modules. Its interfaces and levels of functionality are not well separated: application programs can access the basic I/O routines to write directly to the display and disk drives, which leaves the system vulnerable to errant or malicious programs and lets a user program crash the whole system. MS-DOS was also limited by the hardware of its era: the Intel 8088 provided no dual mode and no hardware protection, so the designers had no choice but to leave the base hardware accessible.

#diagram(caption: [Simple structure: the MS-DOS layers (textbook Figure 2.11). The layers exist, but the interfaces between them are not enforced, so an application can reach the device drivers directly.])[
  #grid(columns: (1fr, 0.68fr), column-gutter: 10pt, align: (center + horizon, left + horizon),
    [
      #obox("Application program", [user programs — may bypass the OS and call I/O routines directly], fill: o-blue-soft, w: 100%)
      #v(2pt)
      #obox("Resident system program", [command interpreter and resident utilities], fill: white, w: 100%)
      #v(2pt)
      #obox("MS-DOS device drivers", [device-specific I/O routines], fill: o-warm, sc: o-rust, w: 100%)
      #v(2pt)
      #obox("ROM BIOS device drivers", [firmware I/O routines], fill: rgb("#f6f4ef"), sc: o-ink, w: 100%)
    ],
    [
      #text(font: "DejaVu Sans", size: 7pt, weight: "bold", fill: o-rust)[NO CLEAN LAYERING] \
      #text(size: 7.6pt)[Applications can call the basic I/O routines to write to the display and disk directly. Levels of functionality are not well separated, so the system is vulnerable to errant or malicious programs.] \
      #v(3pt)
      #text(size: 7.6pt)[Written for the Intel 8088, which had no dual mode and no hardware protection — the base hardware had to stay accessible.]
    ]
  )
]

*Traditional UNIX* is another example of limited structuring. It consists of two separable parts: the *system programs* above the system-call interface, and the *kernel* below it. Everything below the system-call interface and above the physical hardware is the kernel. The kernel provides the file system, CPU scheduling, memory management, and other OS functions in a single level. This *monolithic* structure was difficult to implement and maintain, but it had a performance advantage: very little overhead in the system-call interface or in communication within the kernel. Traces of this monolithic structure remain in UNIX, Linux, and Windows.

#diagram(caption: [Traditional UNIX: a monolithic kernel (textbook Figure 2.12). Everything between the system-call interface and the hardware is one kernel level. This is "beyond simple but not fully layered".])[
  #grid(columns: (1fr, 0.62fr), column-gutter: 10pt, align: (center + horizon, left + horizon),
    [
      #obox("(the users)", [], fill: white, w: 100%)
      #v(1pt)
      #obox("Shells and commands · compilers and interpreters", [], fill: o-blue-soft, w: 100%)
      #v(1pt)
      #obox("System libraries", [], fill: o-blue-soft, w: 100%)
      #v(1pt)
      #block(width: 100%, stroke: (paint: o-rust, thickness: 0.8pt, dash: "dashed"), inset: (x: 5pt, y: 3pt))[
        #align(center)[#text(font: "DejaVu Sans", size: 7.2pt, weight: "bold", fill: o-rust)[system-call interface to the kernel]]
      ]
      #v(2pt)
      #block(width: 100%, stroke: 0.9pt + o-ink, radius: 2pt, inset: (x: 5pt, y: 5pt), fill: o-warm)[
        #align(center)[#text(font: "DejaVu Sans", size: 7.2pt, weight: "bold")[KERNEL — one monolithic level]]
        #v(2pt)
        #grid(columns: (1fr, 1fr, 1fr), gutter: 2pt, row-gutter: 2pt,
          opill("signals", fill: white, sc: o-ink), opill("file system", fill: white, sc: o-ink), opill("CPU scheduling", fill: white, sc: o-ink),
          opill("swapping / block I/O", fill: white, sc: o-ink), opill("page replacement", fill: white, sc: o-ink), opill("demand paging", fill: white, sc: o-ink),
          opill("character I/O", fill: white, sc: o-ink), opill("terminal drivers", fill: white, sc: o-ink), opill("virtual memory", fill: white, sc: o-ink),
        )
      ]
      #v(2pt)
      #block(width: 100%, stroke: 0.7pt + o-rule, inset: (x: 5pt, y: 3pt))[
        #align(center)[#text(font: "DejaVu Sans", size: 7pt, fill: o-muted)[kernel interface to the hardware]]
      ]
      #v(1pt)
      #obox("terminal controllers · device controllers · memory controllers", [terminals · disks and tapes · physical memory], fill: rgb("#f6f4ef"), sc: o-ink, w: 100%)
    ],
    [
      #text(font: "DejaVu Sans", size: 7pt, weight: "bold", fill: o-ink)[MONOLITHIC KERNEL] \
      #text(size: 7.6pt)[One large level holding the file system, CPU scheduling, memory management, and drivers together.] \
      #v(3pt)
      #text(size: 7.6pt)[*Cost:* hard to implement and maintain; a change in one area can ripple through others.] \
      #v(3pt)
      #text(size: 7.6pt)[*Benefit:* very little overhead in the system-call interface or in communication inside the kernel — a performance advantage.]
    ]
  )
]

=== Layered approach

With proper hardware support, an operating system can be broken into smaller pieces than MS-DOS or original UNIX allowed. In the *layered approach* the OS is divided into a number of *layers* (levels), each built on top of lower layers. *Layer 0 is the hardware; the highest layer, layer N, is the user interface.* An operating-system layer is an implementation of an abstract object — data structures plus the operations that manipulate them. Layer M can invoke operations on lower-level layers only; each layer uses functions and services of only lower-level layers. This modularity also gives *information hiding*: a layer needs to know only *what* lower operations do, not *how* they are implemented.

#diagram(caption: [A layered operating system (textbook Figure 2.13). Layer 0 is the hardware and layer N is the user interface. A request may call only lower-numbered layers, so a system call passes through every intermediate layer — easy to verify, but slower than a non-layered design.])[
  #grid(columns: (76pt, 1fr), column-gutter: 8pt, align: (center + horizon, center + horizon),
    [
      #text(font: "DejaVu Sans", size: 7pt, weight: "bold", fill: o-rust)[calls go only] \
      #text(font: "DejaVu Sans", size: 7pt, weight: "bold", fill: o-rust)[to lower layers] \
      #v(2pt)
      #text(size: 15pt, fill: o-rust)[↓] \
      #v(2pt)
      #text(font: "DejaVu Sans", size: 7pt, fill: o-rust)[each layer adds overhead]
    ],
    [
      #obox("Layer N — user interface", [user programs and the command interface], fill: o-blue-soft, w: 100%)
      #varr()
      #obox("Layer N − 1", [e.g. file-system / directory services], fill: white, w: 100%)
      #varr()
      #obox("Layer 2", [e.g. memory management], fill: white, w: 100%)
      #varr()
      #obox("Layer 1", [e.g. CPU scheduling and device drivers], fill: white, w: 100%)
      #varr()
      #obox("Layer 0 — hardware", [the physical machine; assumed correct], fill: rgb("#f6f4ef"), sc: o-ink, w: 100%)
    ]
  )
  #v(2pt)
  #align(center)[#text(size: 7.4pt, fill: o-muted)[Example of a layering constraint: the backing-store (disk) driver must sit below memory management, because memory management uses it; but it must also sit above or below the CPU scheduler depending on whether the scheduler's data fits in memory.]]
]

*Advantages.* The main advantage is *simplicity of construction and debugging*. The layers are chosen so that each uses only lower layers. The first layer can be debugged without worrying about the rest of the system, because it uses only the (assumed correct) hardware; once layer 1 is debugged, layer 2 can be debugged, and so on. If an error is found while debugging a layer, it must be in that layer, because the layers below are already debugged. System verification is simplified in the same way, and design is simplified because each layer hides data structures, operations, and hardware from the layers above.

*Disadvantages.* The major difficulty is *defining the layers appropriately*. Because a layer can call only lower layers, careful planning is needed. The backing-store driver must be below memory management (which uses it), yet it would normally be above the CPU scheduler (since it may wait for I/O while the CPU is rescheduled); but on a large system the scheduler may have more information about active processes than fits in memory, so that information must be swapped in and out — which requires the backing-store driver to be *below* the CPU scheduler. A second problem is *efficiency*: when a user program makes an I/O system call, the call is trapped to the I/O layer, which calls the memory-management layer, which calls the CPU-scheduling layer, and so on to the hardware; at each layer parameters may be modified and data passed, and each layer adds overhead. The result is a system call that takes longer than on a non-layered system. For these reasons, recent designs use *fewer layers with more functionality*.

#example(title: "Why debugging a layered system is easier")[
  Suppose layer 1 (CPU scheduling and device drivers) has been tested and works. While testing layer 2 (memory management), a fault appears. Because layer 2 can call only layer 1 and the hardware (both already trusted), the fault must be in layer 2 — you do not have to search the file system or user-interface code. Compare this with a monolithic kernel, where a bad pointer in the file system can corrupt data owned by the scheduler, and the fault may surface far from its cause.
]

=== Microkernels

As UNIX grew, its kernel became large and hard to manage. In the mid-1980s researchers at Carnegie Mellon University developed *Mach*, which modularised the kernel using the *microkernel* approach: remove all nonessential components from the kernel and implement them as system and user-level programs, leaving a smaller kernel. There is little consensus on exactly which services must stay in the kernel, but a typical microkernel provides only minimal process and memory management plus a *communication facility*.

The main function of the microkernel is to provide communication between the client program and the various services running in user space. Communication uses *message passing*. For example, if a client wants to access a file, it does not call the file server directly; instead the client and the file server exchange messages through the microkernel.

#diagram(caption: [Microkernel architecture (textbook Figure 2.14). Only minimal memory management, CPU scheduling, and message passing stay in the kernel (warm). The file system, device drivers, and interprocess communication run as user-mode servers (blue); every request between them travels as messages through the microkernel.])[
  #block(width: 100%, inset: (x: 7pt, y: 6pt), radius: 2pt, stroke: (paint: o-blue, thickness: 0.8pt, dash: "dashed"), fill: o-blue-soft)[
    #align(right)[#text(font: "DejaVu Sans", size: 6.5pt, weight: "bold", fill: o-blue)[USER MODE]]
    #v(-5pt)
    #grid(columns: (1.15fr, 1fr, 1fr, 1fr), gutter: 4pt,
      obox("Application program", [client], fill: white, w: 100%),
      obox("File system", [server], fill: white, w: 100%),
      obox("Device driver", [server], fill: white, w: 100%),
      obox("Interprocess communication", [server], fill: white, w: 100%),
    )
  ]
  #v(2pt)
  #align(center)[#text(font: "DejaVu Sans", size: 7.2pt, fill: o-rust)[⇅  messages  ⇅  ·  ⇅  messages  ⇅  ·  ⇅  messages  ⇅]]
  #v(2pt)
  #block(width: 100%, stroke: 0.9pt + o-rust, radius: 2pt, inset: (x: 7pt, y: 6pt), fill: o-warm)[
    #align(right)[#text(font: "DejaVu Sans", size: 6.5pt, weight: "bold", fill: o-rust)[KERNEL MODE]]
    #v(-5pt)
    #align(center)[#text(font: "DejaVu Sans", size: 7.3pt, weight: "bold", fill: o-rust)[MICROKERNEL]]
    #v(2pt)
    #grid(columns: (1fr, 1fr, 1fr), gutter: 4pt,
      obox("Memory management", [minimal], fill: white, sc: o-rust, w: 100%),
      obox("CPU scheduling", [minimal], fill: white, sc: o-rust, w: 100%),
      obox("Message passing", [communication facility], fill: white, sc: o-rust, w: 100%),
    )
  ]
  #v(2pt)
  #down
  #v(1pt)
  #block(width: 100%, inset: (x: 6pt, y: 4pt), radius: 2pt, stroke: 0.75pt + o-ink, fill: rgb("#f6f4ef"))[
    #align(center)[#text(font: "DejaVu Sans", size: 7.3pt, weight: "bold")[HARDWARE]]
  ]
]

*Benefits.* (1) *Easier to extend*: new services are added to user space and do not require modifying the kernel; when the kernel must change, the changes are fewer because the kernel is small. (2) *Easier to port* the OS to new hardware architectures. (3) *More reliable and secure*: most services run as user rather than kernel processes, so if a service fails the rest of the OS remains untouched.

*Detriment.* *Performance* suffers from the overhead of communication between user space and kernel space (message passing and mode switches). The history of Windows NT illustrates this: the first release had a layered microkernel organisation and performed poorly compared with Windows 95; Windows NT 4.0 moved layers from user space into kernel space, and by Windows XP the architecture had become more monolithic than microkernel.

*Examples.* Mach; Tru64 UNIX (UNIX interface on a Mach kernel, which maps UNIX system calls into messages to user-level services); the Mac OS X kernel (Darwin) is partly based on Mach; QNX Neutrino is a real-time microkernel whose kernel handles message passing, process scheduling, low-level network communication, and hardware interrupts, with all other services running in user mode.

=== Modules (loadable kernel modules)

Perhaps the best current methodology for OS design is *loadable kernel modules*. The kernel has a set of core components and links in additional services via modules, either at boot time or during run time. This design is common in modern UNIX implementations such as Solaris, Linux, and Mac OS X, as well as Windows.

The kernel provides core services while other services are implemented dynamically as the kernel runs. Linking services dynamically is preferable to adding features directly to the kernel, which would require recompiling the kernel after every change. For example, CPU scheduling and memory management can be built directly into the kernel, while support for different file systems is added as loadable modules. The result resembles a layered system — each kernel section has defined, protected interfaces — but it is more flexible: *any module can call any other module*. It also resembles the microkernel approach — the primary module has only core functions and knowledge of how to load and communicate with other modules — but it is more efficient, because modules do not need to use message passing to communicate.

#diagram(caption: [Loadable kernel modules — the Solaris organisation (textbook Figure 2.15). A core kernel links in seven types of modules at boot or run time. Modules have defined interfaces but, unlike strict layers, any module can call any other module, and no message passing is required.])[
  #grid(columns: (1fr, 1.15fr, 1fr), gutter: 5pt, row-gutter: 4pt, align: center + horizon,
    obox("Scheduling classes", [], fill: o-blue-soft, w: 100%),
    grid.cell(rowspan: 4)[
      #block(width: 100%, stroke: 1pt + o-ink, radius: 2pt, inset: (x: 5pt, y: 10pt), fill: rgb("#f6f4ef"))[
        #align(center)[#text(font: "DejaVu Sans", size: 7.4pt, weight: "bold")[CORE KERNEL]] \
        #text(size: 7.2pt)[core services + code to load and communicate with modules] \
        #v(2pt)
        #line(length: 100%, stroke: 0.5pt + o-rule)
        #v(2pt)
        #text(font: "DejaVu Sans", size: 7pt, weight: "bold", fill: o-blue)[system-call interface above]
      ]
    ],
    obox("Device and bus drivers", [], fill: o-blue-soft, w: 100%),
    obox("File systems", [], fill: o-blue-soft, w: 100%),
    obox("Loadable system calls", [], fill: o-blue-soft, w: 100%),
    obox("STREAMS modules", [], fill: o-blue-soft, w: 100%),
    obox("Executable formats", [], fill: o-blue-soft, w: 100%),
    obox("Miscellaneous", [], fill: o-blue-soft, w: 100%),
    block(width: 100%, stroke: (paint: o-rust, thickness: 0.7pt, dash: "dashed"), radius: 2pt, inset: (x: 5pt, y: 5pt))[
      #text(size: 7.2pt, fill: o-rust)[any module can call any other module — no message passing]
    ],
  )
  #v(2pt)
  #align(center)[#text(size: 7.4pt, fill: o-muted)[Linked in at boot time or run time — adding a service does not require recompiling the kernel.]]
]

*Solaris* is organised around a core kernel with seven types of loadable kernel modules: scheduling classes, file systems, loadable system calls, executable formats, STREAMS modules, miscellaneous modules, and device and bus drivers. *Linux* also uses loadable kernel modules, primarily for device drivers and file systems.

=== Hybrid systems

In practice, very few operating systems adopt a single, strictly defined structure. They combine structures into *hybrid systems* that address performance, security, and usability at once:

- *Linux and Solaris* are monolithic — the OS lies in a single address space, which gives very efficient performance — but they are also modular, so functionality can be added dynamically to the kernel.
- *Windows* is largely monolithic for performance, but retains microkernel-like behaviour by supporting separate subsystems (operating-system personalities) that run as user-mode processes, and it supports dynamically loadable kernel modules.
- *Mac OS X* is a layered hybrid: the top layers are the Aqua GUI and application environments and services (Cocoa, Java, QuickTime, BSD); the kernel environment consists of the Mach microkernel (memory management, IPC and message passing, RPCs, thread scheduling), the BSD UNIX kernel (command-line interface, networking, file systems, POSIX APIs), and the I/O kit plus dynamically loadable *kernel extensions*. *iOS* is structured on Mac OS X with added functionality. *Android* is built on a modified Linux kernel and includes libraries and the Dalvik virtual machine.

#figure(
  kind: "table",
  supplement: [Table],
  caption: [Comparison of operating-system structures: core idea, main strength, main cost, and examples from the textbook.],
  [#data-table(
    columns: (0.72fr, 1.15fr, 1.05fr, 1.05fr, 0.95fr),
    header: ("Structure", "Core idea", "Strength", "Weakness", "Examples"),
    rows: (
      ([*Simple / monolithic*], [No well-separated modules; one kernel level below the system-call interface], [Little overhead in system calls and kernel communication], [Hard to design, implement, and maintain; no protection between levels], [MS-DOS, traditional UNIX]),
      ([*Layered*], [Layers 0 (hardware) to N (user interface); each layer calls only lower layers], [Simplicity of construction and debugging; information hiding; easy verification], [Hard to define layer order; each layer adds overhead to a system call], [Textbook model (Figure 2.13)]),
      ([*Microkernel*], [Minimal kernel (process/memory management + IPC); other services are user-mode servers using message passing], [Easy to extend and port; more reliable and secure], [Performance overhead of user–kernel message passing], [Mach, Tru64 UNIX, QNX, Mach part of Mac OS X]),
      ([*Modules*], [Core kernel + loadable kernel modules linked at boot or run time], [Flexible and dynamic; any module can call any other; no kernel recompile], [Requires well-defined protected interfaces], [Solaris, Linux, Mac OS X, Windows]),
      ([*Hybrid*], [Combines several approaches for performance, security, usability], [Practical; takes the best of each approach], [More complex than a pure model], [Linux, Solaris, Windows, Mac OS X, iOS, Android]),
    ),
  )],
)

#keypoint[
  One line per structure for the exam: *MS-DOS* = simple, no clean layering; *UNIX* = monolithic kernel below the system-call interface; *layered* = layer 0 hardware, layer N user interface, each layer only calls lower layers; *microkernel* = minimal kernel + user-mode servers + message passing (Mach, QNX); *modules* = core kernel + loadable kernel modules, any module calls any other; *hybrid* = modern systems mix these (Linux, Windows, Mac OS X).
]

#pitfall[
  "Layered" and "microkernel" are not synonyms: a layered OS runs everything (including the inner layers) in the kernel and calls downward through functions; a microkernel moves services *out* of the kernel into user space and makes them communicate by messages. Also, "kernel modules cannot be loaded into a running OS" is *false* — loadable kernel modules are precisely the counterexample. And MS-DOS is the textbook example of *simple* structure, not layered structure.
]

#exam-note[
  Objective items in this section: microkernels communicate by *message passing* (Midterm 2021); in a layered OS the topmost layer N is the user interface and layer 0 is the hardware (Final 2024 Q1); the statement that modules cannot be loaded into the running kernel is the false one (Final 2023 Q2 — loadable modules can); Mac OS, Linux, and Windows are all hybrid (Final 2024 Q1); the kernel is loaded first during booting and stays in memory (Final 2023 Q2). Essay items ask for the advantages and disadvantages of microkernels or layered designs — always give one advantage, one cost, and one example.
]

#text(size: 8.6pt, fill: o-muted)[Note: §2.8 Operating-System Debugging and §2.9 Operating-System Generation are excluded from the syllabus and are not covered in this guide.]

#source-note[Source: Silberschatz 9e §2.7, pp. 78–86 (Figures 2.11–2.16) · Lecture 02 slides 35–48.]

// ============================================================================
== 2.10 System Boot

After an operating system has been generated (or installed) it must be made available for use by the hardware. How does the hardware know where the kernel is and how to load it? The procedure of starting a computer by loading the kernel is called *booting* the system.

#definition(title: "Booting and the bootstrap program")[
  *Booting* is the procedure of starting a computer by loading the kernel into memory and beginning its execution. On most systems a small piece of code called the *bootstrap program* or *bootstrap loader* locates the kernel, loads it into main memory, and starts its execution. PCs use a two-step process: a simple bootstrap loader in firmware fetches a more complex boot program from disk (the boot block), which in turn loads the kernel.
]

When the CPU receives a *reset* event — for example when it is powered up or rebooted — the instruction register is loaded with a predefined memory location and execution starts there. The initial bootstrap program is stored in *read-only memory* (ROM), because RAM is in an unknown state at startup. ROM is convenient because it needs no initialization and cannot easily be infected by a computer virus. All forms of ROM are also called *firmware*, since their characteristics fall between hardware and software.

The bootstrap program can perform several tasks: it usually runs *diagnostics* to determine the state of the machine (the power-on self-test), and it initializes all aspects of the system — CPU registers, device controllers, and the contents of main memory. If the diagnostics pass, the program continues with the booting steps and sooner or later starts the operating system.

There are two places the operating system can live:

- *In ROM / firmware* — small systems such as cellular phones, tablets, and game consoles may store the whole operating system in ROM. This suits small OSs, simple hardware, and rugged operation, but changing the bootstrap code requires changing the ROM chips. Some systems use *erasable programmable ROM* (EPROM), which is read-only except when explicitly given a command to become writable. Firmware has two general drawbacks: executing code in firmware is slower than executing from RAM (some systems copy the OS to RAM for speed), and firmware is relatively expensive, so usually only a small amount is available.
- *On disk* — large general-purpose systems (Windows, Mac OS X, UNIX) and systems that change frequently store only the bootstrap loader in firmware and keep the operating system on disk. The firmware bootstrap runs diagnostics, then reads a single block at a fixed location (block zero) from disk into memory and executes the code from that *boot block*. The boot block code may be sophisticated enough to load the whole OS, but more typically it is simple (it must fit in one disk block) and knows only the disk address and length of the rest of the bootstrap program. *GRUB* is an example of an open-source bootstrap program for Linux; it can select a kernel from multiple disks, versions, and kernel options. All of the disk-bound bootstrap and the OS itself can be changed by writing new versions to disk. A disk with a boot partition is called a *boot disk* or *system disk*.

Once the full bootstrap program has been loaded, it traverses the file system to find the operating system kernel, loads it into memory, and starts its execution. It is only at this point that the system is said to be running.

#diagram(caption: [The boot sequence on a typical general-purpose computer. Steps 1–2 run from firmware (ROM); step 3 reads the boot block from a fixed disk location (MBR/boot sector) and loads the full bootloader (e.g. GRUB); step 4 loads the kernel into RAM; steps 5–6 are user-space startup (init/systemd is PID 1). The textbook describes this same flow as the two-step bootstrap: firmware → boot block → full bootstrap → kernel.])[
  #bstep("1", "Power-on / reset", "firmware ROM", [The CPU loads its instruction register with a fixed address and starts executing the bootstrap code stored in ROM; RAM contents are unknown at this point.], fill: o-blue-soft, sc: o-blue)
  #v(1pt)
  #down
  #v(1pt)
  #bstep("2", "BIOS / UEFI POST", "firmware diagnostics", [Power-on self-test checks CPU, memory, and devices; the bootstrap initializes CPU registers, device controllers, and main memory. If diagnostics fail, boot stops; if they pass, continue.], fill: o-blue-soft, sc: o-blue)
  #v(1pt)
  #down
  #v(1pt)
  #bstep("3", "Bootloader / MBR", "firmware → boot disk", [Firmware reads a single fixed block — the boot block (MBR / boot sector) — into memory and executes it. The full bootstrap loader (e.g. GRUB) then locates the kernel and may offer a menu of kernels or boot options.], fill: o-warm, sc: o-rust)
  #v(1pt)
  #down
  #v(1pt)
  #bstep("4", "Kernel load", "boot disk → RAM", [The bootstrap traverses the file system, loads the kernel image into memory, and jumps to its entry point. The kernel initializes its own tables, interrupt handlers, and drivers. The system is now running.], fill: o-warm, sc: o-rust)
  #v(1pt)
  #down
  #v(1pt)
  #bstep("5", "init / systemd", "first user-mode process (PID 1)", [The kernel starts the initial user-space process. It mounts remaining file systems and launches background services and daemons (the system programs of §2.5).], fill: o-green-soft, sc: o-green)
  #v(1pt)
  #down
  #v(1pt)
  #bstep("6", "login / shell or GUI", "user mode", [The user authenticates at a login prompt; a command shell or graphical desktop is started for the session. The system is ready for use.], fill: o-green-soft, sc: o-green)
]

#example(title: "Tracing the first seconds after pressing the power button")[
  *Reset* → the CPU jumps to the firmware entry point in ROM and runs the bootstrap (step 1). The *POST* checks memory and devices and initializes controllers (step 2). The firmware reads block zero of the boot disk into memory and runs it; the *bootloader* (e.g. GRUB) then loads the kernel image from disk (steps 3–4). The kernel takes control, sets up its own structures, and starts *init/systemd* as PID 1, which starts services (step 5). Finally a *login* prompt (or GUI display manager) appears and the user's shell or desktop is launched (step 6). The diagnostic and bootstrap steps run from firmware; only steps 5–6 run in ordinary user processes.
]

#pitfall[
  Do not confuse *system boot* with *system generation* (SYSGEN, §2.9): generation builds a system-specific kernel for a machine configuration; boot loads an already-built kernel. The bootstrap loader is *not* the kernel and does not run in user mode; it is firmware (ROM) plus, on PCs, a disk boot block. `MBR` / batch of the boot sector is read at a *fixed location*; the kernel image itself is found through the file system by the full bootstrap loader.
]

#exam-note[
  Midterm 2022 Q2 (complete the statement) asks for the piece of software stored in EPROM that is loaded when a computer is powered up or rebooted: *bootstrap* (bootstrap program/loader). Final 2023 Q2 asks what loads the operating system into main memory and starts its execution — the answer among "system boot / system generation / system initialization / system termination" is *system boot*. Final 2023 Q1 also tests kernel facts: the kernel is the first part of the OS loaded during booting and stays in memory for the whole session.
]

#source-note[Source: Silberschatz 9e §2.10, pp. 92–93 · Lecture 02 slide 54. BIOS/UEFI, MBR, GRUB, init/systemd and login are the standard concrete realisations of the textbook's two-step bootstrap on modern PCs.]

// ============================================================================
== Exam focus

Chapter 2 appears in two forms. In the *midterms* it supplies 3-mark essay questions — almost always the three parameter-passing methods (2019, 2019 second version, 2021) and mechanism vs policy (2019 second version) — plus True/False and MCQ items on services, structures, interfaces, and boot. In the *final*, Final 2023 Q4 is a 6-mark essay combining the purpose of system calls, the purpose of system programs, and the three parameter-passing methods; the objective sections of Final 2023 and Final 2024 test the same material as short MCQs. Everything below is the minimum you should be able to write from memory.

=== Historical exam map — objective items

#figure(
  kind: "table",
  supplement: [Table],
  caption: [Chapter 2 objective items in the past papers (paraphrased) and the reasoning expected.],
  [#data-table(
    columns: (1.05fr, 1.75fr, 1.15fr),
    header: ("Paper and item", "What is tested", "Answer and why"),
    rows: (
    ([Midterm 2019 Q1], [T/F: pairing program execution and resource allocation as user-oriented services], [*False* — resource allocation is system-oriented]),
    ([Midterm 2021 Q1], [MCQ: microkernels use which mechanism for communication], [*Message passing* — not shared memory or system calls]),
    ([Midterm 2021 Q1], [MCQ: what does "policy" do], [*Determines what will be done* (mechanism = how)]),
    ([Midterm 2021 Q1], [Fill-in: what provides an interface to the services provided by an OS], [*System call*]),
    ([Midterm 2022 Q2], [Complete: software stored in EPROM, loaded on power-up or reboot], [*Bootstrap* (bootstrap program/loader)]),
    ([Final 2023 Q1], [T/F: same user-oriented service pair as above], [*False* — resource allocation is system-oriented]),
    ([Final 2023 Q1], [T/F: hardware has three modes — user, system, kernel], [*False* — two modes: user and kernel]),
    ([Final 2023 Q2], [MCQ: which kernel statement is NOT true], [*Modules cannot be loaded into the running OS* — loadable kernel modules can]),
    ([Final 2023 Q2], [MCQ: UNIX system calls that create and terminate a process], [`fork()` and `exit()`]),
    ([Final 2023 Q2], [MCQ: main advantage of a GUI over a CLI], [*More intuitive and user-friendly* — CLI remains more efficient/scriptable]),
    ([Final 2023 Q2], [MCQ: process that loads the OS into memory and starts it], [*System boot*]),
    ([Final 2024 Q1], [MCQ: main function of the command interpreter], [*Get and execute the next user-specified command*]),
    ([Final 2024 Q1], [MCQ: layered approach — which layer is which], [*Topmost layer N is the user interface*; layer 0 is hardware]),
    ([Final 2024 Q1], [MCQ: primary benefit of separating policy from mechanism], [*Maximum flexibility if policy decisions change later*]),
    ([Final 2024 Q1], [MCQ: which is a hybrid system], [*All of the above* — Mac OS, Linux, Windows]),
    ([Final 2025 Q2 #23 (PDF p. 2)], [MCQ: mechanism for a process to request an OS-kernel service], [*System call* — §2.3]),
    ),
  )],
)

=== Historical exam map — written questions

#figure(
  kind: "table",
  supplement: [Table],
  caption: [Chapter 2 written questions in the past papers (paraphrased) and where the model answer lives in this guide.],
  [#data-table(
    columns: (1.15fr, 1.85fr, 0.95fr),
    header: ("Paper and marks", "What is asked", "Model answer"),
    rows: (
    ([Midterm 2019 Q2 · 3 marks], [Describe the three methods for passing parameters to system calls], [§2.3 + template below]),
    ([Midterm 2019b Q3 · 3 marks], [Describe three general methods for passing parameters to the OS], [§2.3 + template below]),
    ([Midterm 2019b Q4 · 2 marks], [Mechanism vs policy; why separating them is desirable], [§2.6]),
    ([Midterm 2021 Q3 · 3 marks], [Describe the three methods for passing parameters to system calls], [§2.3 + template below]),
    ([Final 2023 Q4 · 6 marks], [Purpose of system calls, purpose of system programs, three parameter-passing methods], [model answer below]),
    ([Final 2024 Q1 · 30 marks], [Sixty 0.5-mark MCQs across the syllabus, including Ch 2 items above], [table above]),
    ),
  )],
)

=== Model answer — system calls, system programs, and parameter passing (6 marks)

#example(title: "Final 2023 Q4 style — full model answer")[
  *1. Purpose of system calls (≈2 marks).* A system call is the programming interface to the services made available by the operating system. It lets a running program request a service that it cannot perform itself in user mode — creating or terminating processes, loading and executing programs, reading or writing files and devices, allocating memory, communicating with other processes, and managing permissions. The call traps into the kernel through the system-call interface, which uses a call number and a dispatch table to invoke the right kernel routine, and then returns the status and any return values. System calls therefore provide controlled access to the OS and protect the hardware, the OS, and other processes.
  \
  *2. Purpose of system programs (≈2 marks).* System programs (system utilities) provide a convenient environment for program development and execution. Most of what a user sees as "the operating system" is defined by system programs rather than by system calls. Some are simple user interfaces to system calls; others are much more complex. Categories: file management, status information, file modification, programming-language support, program loading and execution, communications, and background services (daemons). Examples: a command shell, file manager, editor, compiler, loader, and print or network daemon. They are ordinary user-mode programs built on the API and ultimately issue system calls; application programs are not part of the OS.
  \
  *3. Three methods for passing parameters to system calls (≈2 marks).*
  + *Registers* — the simplest method: the parameters (with the call number) are placed in processor registers and read by the kernel. Limited by the number of registers.
  + *Block / table in memory* — the parameters are stored in a block (table) in memory and the address of the block is passed in a register; the kernel follows the address and reads the parameters from the table. This is the approach used by Linux and Solaris.
  + *Stack* — the parameters are pushed onto the stack by the program and popped off the stack by the operating system.
  \
  The block and stack methods do not limit the number or length of parameters being passed.
]

#exam-note[
  *How to answer the three-methods question.* Write exactly three numbered points, each with (a) the method name, (b) where the parameters live, and (c) how the kernel gets them. Point 1: registers — simplest — parameters in registers — limited by register count. Point 2: block/table — parameters in a memory table — address of the table in a register — used by Linux and Solaris. Point 3: stack — program pushes, OS pops. Close with one sentence: block and stack methods do not limit the number or length of parameters. That is 3 out of 3 marks; add a tiny labelled sketch of the register, table and stack if the paper rewards diagrams.
]

#exam-note[
  *How to answer "purpose of system calls vs purpose of system programs".* Structure the answer in two clearly separated paragraphs and finish with the link. For *system calls*: definition (interface to OS services), role (controlled entry to kernel mode, trap, dispatch table, returns status/values), what they enable (process control, file/device I/O, memory, communication, protection), examples (`open()`, `read()`, `fork()`, `exit()`). For *system programs*: definition (convenience environment for program development and execution), user-view point (users see system programs, not system calls), categories with examples (file management, status information, file modification, language support, loading and execution, communications, background services), and the relation (some are user interfaces to system calls; all are user-mode programs that invoke system calls underneath). A quick comparison table (below) makes the contrast explicit.
]

#figure(
  kind: "table",
  supplement: [Table],
  caption: [System calls versus system programs — the distinction Final 2023 Q4 is built on.],
  [#data-table(
    columns: (0.75fr, 1.3fr, 1.3fr),
    header: ("Aspect", "System call", "System program"),
    rows: (
    ([What it is], [The programming interface to OS services; a request that traps into the kernel], [A system utility that provides a convenient environment for program development and execution]),
    ([Where it runs], [Kernel mode (after the trap)], [User mode (ordinary program built on the API)]),
    ([Who invokes it], [A running program, via the API wrapper and system-call interface], [A user (through the shell, GUI, or another program)]),
    ([Examples], [`open()`, `read()`, `write()`, `fork()`, `exec()`, `exit()`, `wait()`], [shell, `cp`, `ls`, editors, compilers, loaders, daemons]),
    ([Relationship], [The primitive that actually performs the service], [Ultimately calls one or more system calls; some are thin interfaces to a single call]),
    ),
  )],
)

=== Rapid-check statements

#figure(
  kind: "table",
  supplement: [Table],
  caption: [Rapid-check statements in the style of the objective sections (paraphrased). Cover the right column and answer before checking.],
  [#data-table(
    columns: (2.1fr, 0.55fr, 1.35fr),
    header: ("Statement", "T / F", "Why"),
    rows: (
    ([Accounting and protection are system-oriented OS services.], [*T*], [Efficient-operation group (§2.1)]),
    ([A command interpreter must be part of the kernel.], [*F*], [Windows/UNIX run it as a system program; shells are interchangeable]),
    ([A GUI is always more efficient than a CLI for repetitive tasks.], [*F*], [CLI is faster and scriptable for power users]),
    ([The API function and the system call are the same routine.], [*F*], [API wraps the call; e.g. `printf()` → `write()`]),
    ([The block and stack parameter methods limit the number of parameters.], [*F*], [Neither limits number or length; only registers do]),
    ([A microkernel provides minimal process/memory management and message passing.], [*T*], [Services moved to user space (§2.7.3)]),
    ([The lowest layer of a layered OS is the user interface.], [*F*], [Layer 0 is hardware; layer N is the user interface]),
    ([Loadable kernel modules can be added while the kernel is running.], [*T*], [Linked at boot or run time, no recompile (§2.7.4)]),
    ([MS-DOS is an example of a layered operating system.], [*F*], [Simple structure, interfaces not well separated]),
    ([A loadable kernel module must use message passing to call another module.], [*F*], [Any module can call any other directly]),
    ([The bootstrap program is stored in ROM/firmware because RAM is unknown at startup.], [*T*], [§2.10]),
    ([System generation and system boot are the same procedure.], [*F*], [Generation builds a kernel; boot loads it (§2.9 excluded)]),
    ),
  )],
)

=== Answer checklist for Chapter 2

#keypoint[
  *Numbers to have ready:* 6 user-oriented services + 3 system-oriented services · 3 common APIs (Windows, POSIX, Java) · 3 parameter-passing methods (registers, block/table, stack) · 6 system-call categories · 7 system-program categories · 2 modes (user, kernel) · 5 OS structures (simple, layered, microkernel, modules, hybrid).
]

#pitfall[
  The three traps that cost the most marks: (1) misclassifying *resource allocation* as a user-oriented service; (2) describing the *module* structure as "layered" or saying modules cannot be loaded at run time; (3) confusing *booting* (loading the kernel) with *system generation* (building a system-specific kernel), or saying bootstrap is part of the kernel. Also keep `fork()` vs `exec()` vs `exit()` straight for process-control items: `fork()` creates a process, `exec()` loads a program, `exit()` terminates.
]

#source-note[Exam map compiled from Midterm 2019, Midterm 2019 (second version), Midterm 2021, Midterm 2022, and Finals 2023–2025; all statements are paraphrased rather than quoted verbatim. Final 2025 Q2 #23: `OS Final 2025.pdf`, p. 2; Silberschatz 9e §2.3, pp. 62–66; Lecture 02 slides 13–19.]
