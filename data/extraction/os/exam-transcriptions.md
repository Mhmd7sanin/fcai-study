# OS (CS341 / SCS241) — Historical Exam Transcriptions (verbatim extraction)

> Source PDFs live in `subjects/os/exams/midterm/` and `subjects/os/exams/final/`; the four
> midterm answer keys are in `subjects/os/exams/midterm/solutions/`. Transcribed for the
> question bank. **The site now includes 8 papers — 5 midterms (2019, 2019 Second Version,
> 2021, 2022, 2026) + 3 finals (Final 2023, Final 2024, and the separately supplied
> `OS Final 2025.pdf`).** A prior, different file named `11- Final 2025.pdf` was excluded
> because it duplicated Final 2023; that historical comparison remains below and does not
> describe the newly supplied paper. Scanned papers were read page-by-page and the scan
> was preferred wherever OCR and image disagreed. Typographical errors printed on the paper
> are marked `[sic]`; unrecoverable text is `[illegible]`; student annotations are
> `[student note: ...]`. Marks are printed only where stated; for Midterm 2021 and Midterm
> 2022 the papers print no marks and the marks recorded for the bank are **estimated**.

## Midterm 2019 — `midterm/Midterm 2019.pdf` (1 page, text PDF) + key `solutions/6- Midterm 2019 - Answers.pdf` (3 pages)

- Printed on paper: only the title `2019 Midterm Exam` (no header, date, duration or marks on the question paper).
- Key header: Cairo University — Faculty of Computers and Information; Course: (BCS241) Operating Systems | Midterm Exam; Date: 24th March, 2019; Instructors: Dr. Khaled Wassif; Allowed Time: 60 minutes; "Attempt ALL Questions".
- Marks (from the key): Q1 5, Q2 3, Q3 5, Q4 7 (total 20).

1. **Q1 [5 marks]** — Mark each statement with T or F in the right side:
   1. Operating systems have a common device driver for all device controllers. — **F**
   2. Solid-state disks are nonvolatile and in general are slower than magnetic disks. — **F**
   3. The instruction to switch to user mode is an example of a privileged instruction. — **T**
   4. Processing of a real-time system must be done within the predefined space constraints, or the system will fail. — **F**
   5. With direct communication, the messages are sent to and received from mailboxes, or ports. — **F**
   6. Program execution and resource allocation are example [sic] of operating-system services provides [sic] functions that are helpful to the user. — **F**
   7. The virtual machine concept is difficult to implement due to the effort required to provide an exact duplicate to the underlying machine. — **T**
   8. The degree of multiprogramming is the number of processes in the ready queue. — **F**
   9. As processes enter the system, they are put into a ready queue, which consists of all processes in the system. — **F**
   10. Any solution to the critical-section problem must satisfy at least one of three requirements. — **F**
2. **Q2 [3 marks]** — Describe the three methods for passing parameters needed by system calls.
   - Key: a. Pass parameters in registers. b. Registers pass starting addresses of blocks of parameters. c. Parameters can be placed, or pushed, onto the stack by the program, and popped off the stack by the operating system.
3. **Q3 [5 marks]** — What are the main types of multiprocessor systems? What are the advantages of using multiprocessors?
   - Key: two types — asymmetric multiprocessing (boss processor assigns work to worker processors) and symmetric multiprocessing (SMP, all processors are peers). Three advantages: 1. Increased throughput; 2. Economy of scale; 3. Increased reliability.
4. **Q4 [7 marks]** — Show using a code how semaphores solve the critical section problem without busy waiting. Describe how the semaphores are used to solve the readers-writers problem.
   - Key (semaphore with waiting list): `typedef struct { int value; struct process *list; } semaphore;` — `wait(S)`: `S.value--; if (S.value < 0) { add this process to S.list; block(); }` — `signal(S)`: `S.value++; if (S.value <= 0) { remove a process P from S.list; wakeup(P); }`.
   - Key (readers-writers): `semaphore rw_mutex = 1; semaphore mutex = 1; int read_count = 0;`. Writer: `do { wait(rw_mutex); /* writing is performed */ signal(rw_mutex); } while (true);`. Reader: `do { wait(mutex); read_count++; if (read_count == 1) wait(rw_mutex); signal(mutex); /* reading is performed */ wait(mutex); read count--; if (read_count == 0) signal(rw_mutex); signal(mutex); } while (true);` (the key prints `read count--` [sic]).

## Midterm 2019 (Second Version) — `midterm/Midterm 2019 (Second Version).pdf` (2 pages, text PDF) + key `solutions/7- Midterm 2019 (Second Version) - Answers.pdf` (2 pages)

- Printed on paper: only `2019 Midterm Exam (Second Version)` and the questions; page 1 opens with the Q5 text above the title (Q5 is then repeated as Q5 on page 2) [as printed]. No marks or header on the question paper.
- Key header: Cairo University — Faculty of Computers and Artificial Intelligence; Course: Operating Systems – 1 | Midterm Exam; Date: 19 Nov 2019; Instructors: Dr. Khaled Wassif, Dr. Sara Maadawy; Allowed Time: 60 Minutes; Group: CS 1, IT 2, IS 3, DS 4, Eng 5; "Attempt ALL Questions".
- Marks (from the key): Q1 2, Q2 3, Q3 3, Q4 2, Q5 3, Q6 2, Q7 3, Q8 2 (total 20).

1. **Q1 [2 marks]** — Complete the following using the storage hierarchy diagram:
   1. All devices above the (................) are volatile, the rest are non-volatile. — **solid state disk**
   2. The storage size (...............) as we move upwards. — **decreases**
   3. The cost of the storage device (................) as we move upwards. — **increases**
   4. The speed of the storage device (...................) as we move upwards. — **increases**
   - Key diagram (top→bottom): registers, cache, main memory, solid-state disk, magnetic disk, optical disk, magnetic tapes.
2. **Q2 [3 marks]** — Write True (T) or False (F) beside each statement:
   1. CPU scheduler is a short-term scheduler that is invoked frequently while Job scheduler is a long-term one that is invoked infrequently. — **T**
   2. Context-switch time is overhead; the system does no useful work while switching. — **T**
   3. A parent process may terminate the execution of children processes using the exit() system call. — **F** (key note: Abort() system call not exit())
   4. In message passing, if both sender and receiver are synchronous, this is called rendezvous. — **T**
   5. Named pipes must be accessed through a parent-child relationship. — **F** (key note: ordinary pipes)
   6. An atomic instruction is a type of instructions that can be interrupted during its execution. — **F** (key note: An atomic instruction is a non-interruptible instruction)
3. **Q3 [3 marks]** — Describe three general methods for passing parameters to the operating system.
   - Key: Method#1: Pass the parameters in registers. Method#2: Parameters stored in a block, or table, in memory, and address of block passed as a parameter in a register. Method#3: Parameters placed, or pushed, onto the stack by the program and popped off the stack by the operating system.
4. **Q4 [2 marks]** — What is the difference between mechanism and policy in designing and implementing an OS? Why is the separation of them desirable?
   - Key: Mechanisms determine how to do something, policies decide what will be done (i.e. rules applied). Separation of policy from mechanism allows maximum flexibility if policy decisions are to be changed later.
5. **Q5 [3 marks]** — Illustrate using a diagram the different states of a process and what triggers the state of each state.
   - Key diagram: new →(admitted)→ ready →(scheduler dispatch)→ running →(exit)→ terminated; running →(I/O or event wait)→ waiting →(I/O or event completion)→ ready; running →(interrupt)→ ready.
6. **Q6 [2 marks]** — What is the difference between zombie and orphan processes?
   - Key: If no parent invoked wait() but is still running, process is a zombie. If a parent terminated without invoking wait(), process is an orphan.
7. **Q7 [3 marks]** — A solution to the critical section problem must satisfy three main requirements. Explain these requirements.
   - Key: Mutual Exclusion (if Pi executes in its critical section, no other process can execute in its critical section); Progress (if no process is in its critical section and some wish to enter, the selection of the next process cannot be postponed indefinitely); Bounded Waiting (a bound must exist on the number of times other processes are allowed to enter after a request has been made and before it is granted).
8. **Q8 [2 marks]** — Including the initial parent process, how many processes are created by the program shown in the code below? Illustrate your answer using a tree.
   ```c
   #include <stdio.h>
   #include <unistd.h>
   int main() {
     fork();
     fork();
     fork();
     return 0;
   }
   ```
   - Key: Number of processes: 8; tree has 1 root, doubling after each fork() (1 → 2 → 4 → 8). The key's copy of the code adds comments (`/* fork a child process */`, `/* fork another child process */`, `/* and fork another */`) not printed in the question paper.

## Midterm 2021 — `midterm/Midterm 2021.pdf` (3 pages, text PDF) + key `solutions/8- Midterm 2021 - Answers.pdf` (3 pages)

- Printed on paper: only the title `Midterm 2021`; no institution, course code, date, instructors, duration or marks are printed. **Marks are not printed anywhere (paper or key) — all marks recorded for this paper are estimated** (BRIEF convention: 0.5 per objective item, essays 2–6).
- Key answers are highlighted in the PDF: Q1 answers are given in yellow highlight; fill-in answers 6, 8, 12 in blue; Q2, Q3, Q4 answers follow the questions.

1. **Q1 [marks not printed — estimated 0.5 per item] — Multiple Choice:**
   1. The _____ of a process contains temporary data such as function parameters, return addresses, and local variables: a. text section b. data section c. program counter d. stack — **d**
   2. Microkernels use _____ for communication. a) message passing b. shared memory c. system calls — **a**
   3. The list of processes waiting for a particular I/O device is called a(n) _____ a) standby queue b. device queue c) ready queue d) interrupt queue — **b**
   4. Policy _____ a. determines how to do something b. determines what will be done c. is not likely to change across places d. is not likely to change over time — **b**
   5. When a child process is created, which of the following is a possibility in terms of execution or address space of the child process? a. The child process runs concurrently with the parent b. The child process has a new program loaded into it c. The child is a duplicate of the parent d. All the choices — **d**
   6. A _______ saves the state of the currently running process and restores the state of the next process to run. — **Context Switch**
   7. A process may transition to the Ready state by which of the following actions? a. Completion of an I/O event b. Awaiting its turn on the CPU c. Newly admitted process d. All the choices — **d**
   8. _______ provides an interface to the services provided by an operating system. — **System Call**
   9. A blocking send() and blocking receive() is known as a(n): a. synchronized message b. rendezvous c. blocked message d. asynchronous message — **b**
   10. In indirect communication between processes P and Q _____: a. there is another process R to handle and pass on the messages between P and Q b. there is another machine between the two processes to help communication c. there is a mailbox to help communication between P and Q d. none of the mentioned — **c**
   11. The difference between a program and a process is that a program is a(n) _____ entity while a process is a _______ entity: a. passive, active b. active, passive c. dynamic, static d. static, dynamic — **a**
   12. Concurrent access to shared data may result in _____. — **data inconsistency**
   13. What is a short-term scheduler? a) It selects which process has to be brought into the ready queue b) It selects which process has to be executed next and allocates CPU c) It selects which process to remove from memory by swapping d) None of the mentioned — **b**
   14. Which of the following are TRUE for direct communication? a) A communication link can be associated with N number of process(N = max. number of processes supported by system) b) A communication link is associated with exactly two processes c) Exactly N/2 links exist between each pair of processes(N = max. number of processes supported by system) d) Exactly two link exists between each pair of processes — **b** (paper prints option d as printed, grammar `[sic]`)
2. **Q2 [marks not printed]** — What is the difference between each of the following term pairs? • Multiprocessors and Multi-core • Multiprogramming and Multitasking
   - Key: Multiprocessor: each processor has own cheap [sic — chip]. Multicore: more than one processor in same cheap [sic]. Multiprogramming: keeping multiple programs in the main memory. Multitasking: Working on two or more tasks simultaneously. Switching back and forth from one thing to another.
3. **Q3 [marks not printed]** — Describe the three methods for passing parameters needed by system calls.
   - Key: a. Pass parameters in registers. b. Registers pass starting memory addresses of blocks of parameters. c. Parameters can be placed, or pushed, onto the stack by the program, and popped off the stack by the operating system.
4. **Q4 [marks not printed]** — A Semaphore does not suffer busy waiting. Explain how its implementation avoids this drawback and describe how it is used to solve the readers-writers problem.
   - Key: modify wait() and signal() so a process finding the semaphore value not positive blocks itself: the block operation places the process into a waiting queue associated with the semaphore and switches its state to the waiting state; it is restarted by a wakeup() operation after some other process executes signal(), changing it from waiting to ready and placing it in the ready queue. Readers-writers: `semaphore rw_mutex = 1; semaphore mutex = 1; int read_count = 0;` with the standard writer (`wait(rw_mutex)` … `signal(rw_mutex)`) and reader (`wait(mutex); read_count++; if (read_count == 1) wait(rw_mutex); signal(mutex); /* reading */ wait(mutex); read count-- [sic]; if (read_count == 0) signal(rw_mutex); signal(mutex);`) code.

## Midterm 2022 — `midterm/Midterm 2022.pdf` (2 pages, text PDF) + key `solutions/9- Midterm 2022 - Answers.pdf` (7 scanned pages `m2022ans-1..7.png`)

- Printed on paper: only `2022_OS_midterm`; no institution, date, instructors, duration or marks on the paper.
- Key marks: Q2 (3 Marks), Q3 (3 Marks), Q4 (4 Marks), Q5 (6 Marks); **Q1 (8 T/F items) has answers printed but no marks, and no total is printed anywhere — marks for Q1 (and any paper total) are estimated.**
- Scan/OCR notes: in the key, Q4's answer is cut off mid-sentence at the bottom of its page (`...only if both members of the pair have a`); the key's Q5 reproduces the question with additional "C++-like pseudo programs" — only the Reader Process (lines 1–7) is visible in the scan, the writer pseudo-code is not captured. The key's Q2 has 5 fill-ins (adds an extra item 3 on interrupts) whereas the paper prints 4.

1. **Q1 [marks not printed — estimated] — True or False?** (answers from key)
   1. An Operating system is considered an Interrupt Driven System. — **T**
   2. Switching from User mode to kernel mode is a non-privileged instruction. — **F**
   3. In the asynchronous I/O method, the OS returns the control to the user program before the request is completed. — **T**
   4. Multiprocessor architecture increases the overall system throughput and decreases the system reliability. — **F**
   5. Virtual memory allows the execution of processes that are stored completely in memory. — **F**
   6. The multi-threaded process has one program counter for all its threads. — **F**
   7. Creating and deleting both user and system processes are considered one. [paper sentence ends here; the key completes it: "...one of the process management activities that could be fulfilled by the OS."] — **T**
   8. The ready process state describes the process that is being waited for some events to occur. — **F**
2. **Q2 [3 marks]** — Complete the following statements:
   1. The one program running at all times on the computer is called _______. — **KERNEL**
   2. _______ is a piece of software that is stored in EPROM and is loaded when a computer is powered up or rebooted. — **BOOTSTRAP**
   3. _______ and _______ multiprocessing are the two types of multiprocessor systems. — **SYMMETRIC and ASYMMETRIC**
   4. Mapping files onto secondary storage is one of the activities of the _______ component of the OS. — **FILE-SYSTEM MANAGEMENT**
   - Key-only extra item (not printed on the paper, numbered 3 in the key): "A Device Controller informs the CPU that it has finished its operation through a/an __INTERRUPT__."
3. **Q3 [3 marks]** — Briefly Define each of the following terms: • Operating System • Process • Caching
   - Key: OS — a program that acts as an intermediary between a user of a computer and the computer hardware. OR a resource manager that manages underline [sic] hardware in an efficient way. Process — a program in execution that need resources to accomplish its task. Caching — process of copying information into a faster storage system i.e. from main memory to local processor cache.
4. **Q4 [4 marks]** — Briefly explain the fundamental models of interprocess communication and the difference between direct and indirect communication.
   - Key: two fundamental models — shared memory (a region of memory shared by cooperating processes is established; processes exchange information by reading and writing data to the shared region) and message passing (communication through messages exchanged between the cooperating processes) [2 Marks]; direct communication — each process must explicitly name the recipient or sender, the link is established automatically and associated with exactly two processes; indirect communication — messages are sent to and received from mailboxes, link established between a pair only if both members of the pair have a … [key sentence truncated in scan].
5. **Q5 [6 marks]** — Regarding the Readers-Writers Problem: The following variables are shared among all processes: `int readCount; FILE *sharedFile; semaphore mutex, writeBlock;`
   1. How should the shared variable readCount, and the semaphores mutex and writeBlock be initialized so that the system would work properly? — **readCount = 0, mutex = 1 and writeBlock = 1 (1 Mark)**
   2. Suppose that when a writer is updating, three new readers have arrived and they are the only reader processes at that time. Show where the readers are blocked. — **Will be blocked inside reader process line 5 (1.5 Mark)**
   3. Suppose that some readers are reading, explain what happens to a newly arrived writer. — **The newly arrived writer will be blocked on the writeBlock semaphore till all readers will finish. (1.5 Mark)**
   4. Are writers subject to starvation in this solution? Justify your answer. — **Yes, where the writer will block until all readers finish so starvation could happen due to an infinite number of readers arriving before allowing the writer to unblock. (2 Marks)**
   - Key's Reader Process pseudo-code (visible lines): `while (TRUE) { 1 <other computing>; 2 wait(mutex); 3 readCount++; 4 if(readCount == 1) 5 wait(writeBlock); 6 signal(mutex); 7 read(sharedFile); // critical section ... }`

## Midterm 2026 — `midterm/Midterm 2026.pdf` (2 pages; text + process-table image on page 2)

- Printed on paper: **no header at all** — no institution, course title/code, date, duration, instructors or total is printed. Only per-question marks: Q1 5, Q2 5, Q3 6, Q4 4 (sum 20).
- **No answer key exists** for this paper (nothing in `subjects/os/exams/midterm/solutions/`). The student-note text in Q1 item 8 is transcribed as printed.

1. **Q1 [5 marks]** — T or F:
   1) An atomic instruction is non interrupted.
   2) A parent process may terminate child processes using the exit() system call.
   3) Kernel is the first part of operating system to load into memory during booting.
   4) Operating systems have a common device driver for all device controllers.
   5) Multiprogramming is maximizing the utilization of CPU ,so [sic] the CPU always has one process to execute
   6) The operating system allows privileged instructions by switching to user mode
   7) Busy waiting is more desirable to avoid context switch overhead time.
   8) In Context switch time, the CPU doesn't execute any process. /Context switch overhead is the time when the CPU does not execute any process. `[student note: not sure exactly how it was]`
   9)Multilevel Queue Scheduling allows processes to move between queues.
   10)Throughput is the amount of time to execute a particular process
2. **Q2 [5 marks]** — Write the different states of a process and what triggers the state of each state.
3. **Q3 [6 marks]** — How does Peterson's solution solve the critical section problem? Explain how it preserves the three requirements must any solution to the critical-section problem satisfy? What is its restriction?
4. **Q4 [4 marks]** — Assume the following set of processes in the ready queue with their arrival and burst time: (table from page 2 image)

   | Process | Arrival Time | Burst Time |
   |---|---|---|
   | P1 | 0 | 8 |
   | P2 | 2 | 2 |
   | P3 | 3 | 5 |
   | P4 | 5 | 1 |

   calculate average turnaround time and the average waiting time for SRTF scheduling algorithm.

## Final 2023 — `final/9- Final 2023.pdf` (8 pages, scan `f2023-1..8.png`)

- Page 1 (cover): Cairo University — Faculty of Computers and Artificial Intelligence — **Final Exam**; Course Title: Operating Systems; Course Code: CS341 / SCS241; Semester: Fall 2023/2024; Instructors: Prof. Khaled Wassif, Dr. Desouky Abd Elkawy; Date: 8 January 2024; Exam Duration: 2 Hours. Mark table: Question One, Two, Three — "Out of 45 / Answer in Bubble Sheet"; Four, Five blank; a boxed `15` in a square; "Total Marks in Writing: ______"; an Arabic instructions box (warnings against cheating and mobile phones/Bluetooth — summarized, not verbatim).
- Marks printed: Q1 [15 Marks], Q2 [15 Marks], Q3 [15 Marks], Q4 [6 Marks], Q5 [9 Marks] (total 60). Q1/Q2/Q3 are answered on the bubble sheet (30 + 30 + 10 objective items).
- Scan notes: page 7's Q3 heading has its leading label clipped at the left edge (`[Q3)]`); Q2 options 50 b and 50 c are printed identically `[sic]`; Q3 item 69 prints "page replacements" `[sic]`. No answer key exists.

1. **Q1 [15 marks]** — Mark each statement with T or F on the Bubble Sheet:
   1. Virtual memory increases the system throughput.
   2. During MMU address translation, a page fault routine will be executed If the page is a memory resident.
   3. The operating system executes the page fault routing through a software interrupt.
   4. During the demand paging the operating system doesn't need to perform a context switch.
   5. Effective access time is a measure to evaluate the demand paging implementation.
   6. Zero-fill-on-demand pages have been zeroed out while being allocated thus erasing the previous content.
   7. Page replacement algorithms make use of a dirty bit to reduce the overhead of page transfer.
   8. The frame allocation algorithm determines how many frames to be given for each process.
   9. LRU page replacement algorithm with a second chance if the page to be replaced has reference bit = 1, it will be left in memory and updated to 0.
   10. If there are 100 frames and 5 processes, a fixed frame allocation algorithm will allocate 20 frames for each process.
   11. The thrashing phenomenon occurs when a process has more frames than it needs.
   12. If the request address is less than the value within the base register, the CPU checks the value against the limit register to grant access.
   13. External fragmentation could be reduced by using Compaction techniques.
   14. Mapping of two-dimensional logical addresses of each process into one-dimensional physical addresses is done using a page table.
   15. STLR register points to the segment table's location in memory.
   16. Segmentation is a memory-management scheme that supports the user view of memory, while paging is a memory-management scheme that supports the system view of memory.
   17. TLB is used to solve the double memory access problem in paging-based memory management systems.
   18. Paging eliminates external fragmentation, while segmentation eliminates internal fragmentation.
   19. The time it takes for a dispatcher to stop one process and start another one is called dispatcher latency.
   20. SJF is the optimal CPU scheduling algorithm for minimizing the average waiting time.
   21. FCFS CPU scheduling is the same as RR with infinite quantum.
   22. Multilevel queue CPU scheduling algorithm cannot suffer from starvation.
   23. Within the context of the critical section problem, each process must ask permission to enter the critical section in the entry section.
   24. The solution to the critical section problem should satisfy only bounded waiting.
   25. Peterson Algorithms for critical section problems guarantee mutual exclusion, progress, and bounded waiting.
   26. The compare and swap hardware instructions could be Interruptible.
   27. Incorrect use of semaphore operations might lead to deadlock.
   28. With direct Inter-process communication, the messages are sent to and received from mailboxes, or ports.
   29. Program execution and resource allocation are examples of operating-system services that provide functions that are helpful to the user.
   30. To prevent user programs from interfering with the proper operation of the system, the hardware has three modes: user mode, system mode, and kernel mode.
2. **Q2 [15 marks]** — Select an appropriate choice for each of the following sentences on the Bubble Sheet:
   31. Which one of the following is not true? a. The kernel is the program that constitutes the central core of the operating system b. The kernel is the first part of the operating system to load into memory during booting c. The kernel is made of various modules which cannot be loaded into the running operating system d. The kernel remains in the memory during the entire computer session
   32. A process can be terminated due to ______. a. normal exit b. fatal error c. killed by another process d. all of the mentioned
   33. The primary distinction between the short-term scheduler and the long-term scheduler is ______. a. The length of their queues b. The type of processes they schedule c. The frequency of their execution d. None of the mentioned
   34. In a multiprogramming environment ______. a. the processor executes more than one process at a time b. the programs are developed by more than one person c. more than one process resides in the memory d. a single user can execute many programs at the same time
   35. What is the purpose of a process control block (PCB)? a. To control the execution of a process by issuing commands to the CPU, memory, and I/O devices. b. To allocate and deallocate the resources needed by a process, such as memory, CPU time, and I/O devices. c. To store the information about the process state, program counter, CPU registers, and other attributes of a process. d. To communicate with other processes by sending and receiving messages.
   36. What is the difference between multiprogramming and time-sharing? a. Multiprogramming allows multiple processes to run concurrently on a single CPU, while time-sharing allows multiple users to share a single CPU. b. Multiprogramming allows multiple processes to run concurrently on a single CPU by switching among them, while time-sharing allows multiple processes to share a single CPU by using a timer interrupt. c. Multiprogramming allows multiple processes to run concurrently on multiple CPUs, while time-sharing allows multiple processes to run concurrently on a single CPU. d. Multiprogramming allows multiple processes to share a single CPU by using a timer interrupt, while time-sharing allows multiple processes to run concurrently on a single CPU by switching among them.
   37. What are the system calls used to create and terminate a process in UNIX? a. create() and terminate () b. fork() and exit() c. spawn() and kill() d. exec() and wait()
   38. What are the two models of Interprocess communication (IPC)? a. Shared memory and message passing b. Message queue and pipe c. Semaphore and mutex d. Signal and socket
   39. How can a semaphore be used to solve the producer-consumer problem? a. By using two semaphores: one to lock the buffer when the producer is writing and one to lock the buffer when the consumer is reading. b. By using one semaphore: to count the number of items in the buffer, and block the producer or the consumer when the buffer is full or empty. c. By using one semaphore: to signal the producer or the consumer when the buffer is ready for writing or reading. d. By using two semaphores: one to count the number of empty buffers, and one to count the number of full buffers.
   40. Which of the following is an advantage of using a graphical user interface (GUI) over a command-line interface (CLI)? a. A GUI is more portable and compatible than a CLI. b. A GUI is more efficient and faster than a CLI. c. A GUI is more intuitive and user-friendly than a CLI. d. A GUI is more powerful and flexible than a CLI.
   41. Which of the following is a process that loads the operating system into the main memory and starts its execution? a. System boot b. System generation c. System initialization d. System termination
   42. What is the main objective of CPU scheduling? a. To minimize CPU utilization b. To maximize turnaround time c. To balance the load among different processes d. To allocate CPU time according to some criteria
   43. What is the disadvantage of using the first-come, first-served (FCFS) scheduling algorithm? a. It may cause starvation, where low-priority processes never get the CPU b. It may cause the convoy effect, where short processes wait behind long processes c. It may cause thrashing, where processes switch between ready and waiting states frequently d. All of the above
   44. What is one reason to use a multilevel queue over a single queue for CPU scheduling? a. It allows processes to be grouped by priority, memory size, or other attributes b. It allows processes to move between queues based on their changing characteristics c. It allows processes to have different time quanta for round-robin scheduling d. It allows different scheduling algorithms to be used for different queues
   45. What is one challenge of scheduling processes in a multiprocessor system? a. Load balancing b. Processor affinity c. Cache coherence d. Synchronization
   46. What is the difference between preemptive and non-preemptive scheduling? a. Preemptive scheduling allows a process to be interrupted by the scheduler, while non-preemptive scheduling does not b. Preemptive scheduling requires a timer interrupt, while non-preemptive scheduling does not c. Preemptive scheduling is more responsive, while non-preemptive scheduling is more predictable d. All of the above
   47. What is the difference between logical address and physical address? a. Logical address is generated by the CPU, physical address is computed by the MMU b. Logical address is computed by the MMU, physical address is generated by the CPU c. Logical address is the address of a byte in memory, physical address is the address of a word in memory d. Logical address is the address of a word in memory, physical address is the address of a byte in memory
   48. What is the benefit of dynamic loading? a. It allows a program to be larger than the size of physical memory b. It allows a program to be executed without being completely loaded in memory c. It avoids internal fragmentation d. Both A and B
   49. What is the disadvantage of contiguous memory allocation? a. It causes internal fragmentation b. It causes external fragmentation c. It allows a program to be larger than the size of physical memory d. All of the mentioned
   50. What is the difference between global and local page replacement policies? a. Global policy selects a victim frame from the set of frames allocated to the process that caused the page fault, local policy selects a victim frame from the set of all frames b. Global policy selects a victim frame from the set of all frames, local policy selects a victim frame from the set of frames allocated to the process that caused the page fault c. Global policy selects a victim frame from the set of all frames, local policy selects a victim frame from the set of frames allocated to the process that caused the page fault [identical to b as printed, sic] d. Global policy selects a victim frame based on the local page reference string, local policy selects a victim frame based on the global page reference string
   51. What is the purpose of a translation look-aside buffer (TLB)? a. It caches the translations of physical addresses to logical addresses b. It caches the translations of segment numbers to page numbers c. It caches the translations of logical addresses to physical addresses d. It caches the translations of page numbers to segment numbers
   52. What is the difference between thrashing and swapping? a. Thrashing is the process of moving a process from memory to disk, and swapping is the process of moving a process from disk to memory b. Thrashing is the process of moving a process from disk to memory, and swapping is the process of moving a process from memory to disk c. Thrashing is the phenomenon of excessive page faults due to insufficient memory, and swapping is the technique of moving processes in and out of memory to increase multiprogramming level d. Thrashing is the technique of moving processes in and out of memory to increase multiprogramming level, and swapping is the phenomenon of excessive page faults due to insufficient memory
   53. What is the main advantage of virtual memory over contiguous memory allocation? a. It reduces external fragmentation. b. It reduces internal fragmentation. c. It allows programs to be larger than physical memory. d. It simplifies memory management.
   54. What is the difference between a valid bit and a dirty bit in a page table entry? a. Valid bit indicates whether the page is writable or not, dirty bit indicates whether the page is accessible or not b. Valid bit indicates whether the page is accessible or not, dirty bit indicates whether the page is writable or not c. Valid bit indicates whether the page has been modified or not, dirty bit indicates whether the page is in memory or not d. Valid bit indicates whether the page is in memory or not, dirty bit indicates whether the page has been modified or not
   55. What is the basic idea of demand paging? a. To replace a page that is no longer needed by the process. b. To bring a page into memory only when it is needed by the process. c. To allocate a fixed number of pages to each process. d. To divide the virtual address space into equal-sized pages.
   56. Which of the following page-replacement algorithms suffers from Belady's anomaly? a. LRU (Least Recently Used) b. LFU (Least Frequently Used) c. OPT (Optimal) d. FIFO (First-In, First-Out)
   57. What is the working set of a process? a. The set of pages that the process is currently using. b. The set of pages that the process will use in the future. c. The set of pages that the process has used in the past. d. The set of pages that the process may use at some point.
   58. Which of the following statements is correct regarding internal fragmentation? a. Internal fragmentation occurs when a process is allocated less memory than it needs b. Internal fragmentation occurs when a process is allocated more memory than it needs c. Internal fragmentation occurs when there is enough total memory, but it is not contiguous d. none of the above
   59. In the Zero capacity queue ______. a. the queue can store at least one message b. the sender blocks until the receiver receives the message c. the sender keeps sending and the messages don't wait in the queue d. None of the mentioned
   60. A process is selected from the ______ queue by the ______ scheduler, to be executed. a. blocked, short term b. wait, long term c. ready, short term d. ready, long term
3. **Q3 [15 marks]** — [Q3)] Select an appropriate result for each of the following problems on the Bubble Sheet:
   - Consider the following set of processes:

     | Process | Arrival Time | Burst Time | Priority |
     |---|---|---|---|
     | P1 | 0 | 5 | 2 |
     | P2 | 1 | 3 | 1 |
     | P3 | 2 | 8 | 4 |
     | P4 | 3 | 6 | 3 |

   61. What is the average waiting time for the process set if the first-come, first-served (FCFS) scheduling algorithm is used? a. 5.75 b. 6.75 c. 7.25 d. 8.25
   62. What is the average waiting time for the process set if the preemptive shortest-job-first (SJF) scheduling algorithm is used? a. 3 b. 4 c. 5 d. 6
   63. What is the average waiting time for the process set if the round-robin (RR) scheduling algorithm is used with a time quantum of 2? a. 5.25 b. 6.75 c. 8.25 d. 10.25
   64. What is the average waiting time for the process set if the nonpreemptive priority scheduling algorithm is used given that (a lower value means a higher priority)? a. 5.25 b. 6.75 c. 7.5 d. 8.25
   - Consider a system applying paging memory allocation such that the physical memory size is 64 KB partitioned into 16 frames:
   65. What is the size of each page in that system? a. 1 KB b. 2 KB c. 4 KB d. 8 KB
   66. How many bits are there for the offset in any logical address? a. 9 bits b. 12 bits c. 14 bits d. 16 bits
   67. What is the maximum number of pages any process can take in that system (assuming the kernel size is 12 KB)? a. 9 Pages b. 10 Pages c. 12 Pages d. 13 Pages
   - Giving the reference string 7,0,1,2,0,3,0,4,2,3,0,3,0,3,2,1,2,0,1,7,0,1 with 3 frames:
   68. LRU page replacement algorithm will result in ______ page faults. a. 6 b. 9 c. 12 d. 15
   69. FIFO page replacement algorithm will result in ______ page replacements. [sic] a. 6 b. 9 c. 12 d. 15
   70. Optimal page replacement algorithm will result in ______ page faults. a. 6 b. 9 c. 12 d. 15
4. **Q4 [6 Marks]** — What is the purpose of system calls? What is the purpose of system programs? Describe the three methods for passing parameters needed by system calls.
5. **Q5 [9 Marks]** — Illustrate by drawing only the process of logical to physical address translation in the case of: a. Contiguous Allocation b. Paging c. Segmentation
   - Closing line: "With Our Best Wishes".

## Final 2024 — `final/10- Final 2024 (1).pdf` (10 pages = cover + numbered pages 1–9, scan `f2024-01..10.png`)

- Cover (PDF p. 1): Cairo University — Faculty of Computers and Artificial Intelligence — **Final Exam**; Course Title: Operating Systems; Course Code: CS341 / SCS241; Semester: Fall 2024/2025; Instructors: Prof. Khaled Wassif, Dr. Samar Hesham; Date: 9 January 2025; Exam Duration: 2 Hours. Mark table: Question One — "Out of 30 / Answer in Bubble Sheet"; Question Two blank; a boxed `30` in a square; "Total Marks in Writing: ______"; an Arabic instructions box (same style as 2023 — summarized).
- Marks printed: **Question 1 Multiple Choice Questions [30 marks]** (60 MCQs); **Question two: Essay Questions [30 Marks]** — essay 1 [10 Marks], essay 2 [10 Marks], essay 3(a) [5 Marks], essay 3(b) [5 Marks]. No answer key exists.
- Scan notes: Q1 option text clipped at the right page margin in items 27 and 55; item 48 is printed with five labels a–e splitting the Progress sentence across b and c `[sic]`; item 34 prints "is uses" `[sic]`; item 37 runs on without punctuation `[sic]`.

1. **Question 1 Multiple Choice Questions [30 marks]** — Select an appropriate choice for each of the following sentences on the Bubble Sheet:
   1. What is the main objective of CPU scheduling? a) Minimize throughput b) Minimize waiting time c) Maximize CPU utilization d) Maximize turnaround time
   2. Which CPU scheduling algorithm can result in a "convoy effect"? a) SJF b) Round Robin c) FCFS d) Priority Scheduling
   3. What is the key advantage of the Shortest Job First (SJF) algorithm? a) Simplifies process execution b) Minimizes average waiting time c) Ensures equal priority for all processes d) Improves throughput for longer processes
   4. What scheduling algorithm is used in a time-sharing system? a) Priority scheduling b) Round Robin c) FCFS d) SJF
   5. What is the term for the time it takes for the dispatcher to stop one process and start another? a) Dispatch latency b) Turnaround time c) Waiting time d) Response time
   6. In Priority Scheduling, what solution is used to prevent starvation? a) Round Robin scheduling b) Aging c) Increasing time quantum d) None of the above
   7. In the Round Robin algorithm, what happens if the time quantum is too large? a) It behaves like SJF b) It behaves like FCFS c) Processes experience starvation d) CPU utilization decreases
   8. Which scheduling algorithm minimizes the response time for interactive users? a) SJF b) Round Robin c) FCFS d) Priority Scheduling
   9. What is the purpose of the base and limit registers in memory management? a) To protect user processes from each other b) To allocate memory dynamically c) To track external fragmentation d) To divide memory into frames
   10. Dynamic linking is particularly useful for: a) System calls b) Shared libraries c) Static allocation d) Contiguous memory allocation
   11. Paging avoids which type of memory fragmentation? a) Internal fragmentation b) External fragmentation c) Both internal and external d) Logical fragmentation
   12. In the dynamic storage-allocation problem, which strategy produces the smallest leftover holes? a) First-fit b) Best-fit c) Worst-fit d) both a and b
   13. Which memory management scheme divides memory into fixed-sized blocks? a) Segmentation b) Paging c) Contiguous allocation d) Dynamic partitioning
   14. What is a "hole" in contiguous memory allocation? a) A section of memory allocated to a process b) A section of unused memory c) A fragmented memory block d) Memory reserved for the operating system
   15. How is internal fragmentation calculated in paging systems? a) Difference between total memory and allocated memory b) Sum of unused space within allocated frames c) Memory lost due to external fragmentation d) None of the above
   16. What is the purpose of the relocation register in dynamic memory allocation? a) To adjust program code at runtime for relocation b) To store page numbers for paging c) To prevent external fragmentation d) To limit the size of logical addresses
   17. How does a translation lookaside buffer (TLB) improve paging performance? a) By storing frequently used pages in disk b) By caching recently translated page table entries c) By reducing internal fragmentation d) By increasing the size of the page table
   18. What is the primary difference between logical and physical address space? a) Logical addresses refer to main memory; physical addresses refer to virtual memory b) Logical addresses are generated by the CPU; physical addresses are used by memory hardware c) Logical addresses include I/O devices; physical addresses exclude them d) Logical addresses are fixed; physical addresses are dynamic
   19. What is a key advantage of dynamic loading? a) Faster memory access b) Reduced memory usage for unused routines c) Eliminates external fragmentation d) Simplifies memory allocation
   20. Dynamic linking defers the binding of addresses until: a) Compilation b) Loading c) Execution d) Swapping
   21. What is the "50-percent rule" in memory allocation? a) 50% of memory is always reserved for the OS b) External fragmentation leads to 50% memory loss c) 50% of allocated blocks result in fragmentation d) None of the above
   22. ______ indicates number of segments used by a process. a) Segment-table base register b) Table lookaside buffer c) Page table length register d) None of the answers
   23. ______ decreases memory needed to store each page table, but increases time needed to search the table when a page reference occurs a) Hierarchical paging b) Hashed page table c) Inverted page table d) All of the answers
   24. In demand paging, what happens if a page is not in memory? a) An exception is thrown b) The program terminates c) A page fault occurs d) The page is swapped in without interruption
   25. What is the main benefit of Copy-On-Write (COW)? a) Improved security b) Efficient memory usage during process creation c) Faster swapping d) Reduced process priority
   26. Which page replacement algorithm suffers from Belady's Anomaly? a) FIFO b) LRU c) Optimal d) Clock
   27. What is the "working set" model in memory management? a) A model for optimal frame allocation b) A set of pages that a process uses frequently c) A scheduling technique for real-time systems d) A method to reduce internal [option text ends at "internal" as printed]
   28. How does the "second chance" page replacement algorithm work? a) It removes the oldest page in memory b) It gives priority to modified pages c) It uses a reference bit to decide if a page gets a second chance d) It always replaces the least recently used page
   29. What is the purpose of the "swap space" in a virtual memory system? a) To store temporary files b) To back up main memory in case of power failure c) To hold pages that are not in main memory d) None of the answers
   30. In demand paging, what is a "lazy swapper"? a) A swapper that preloads all pages before execution b) A swapper that only swaps when memory is full c) A swapper that brings pages into memory only when needed d) A swapper that prioritizes large processes
   31. What is thrashing in a virtual memory system? a) Frequent swapping of processes in and out of memory b) Allocation of too many frames to a single process c) High CPU utilization with low memory usage d) Low CPU utilization due to excessive page fault
   32. What is the "effective access time" in demand paging? a) The time to retrieve a page from disk b) The average time to access memory considering page faults c) The time to swap a page into memory d) The time to execute a process from start to finish
   33. What is the primary difference between global and local page replacement algorithms? a) Global replacement selects from all frames; local replacement selects from a process's own frames b) Global replacement is faster; local replacement is more secure c) Global replacement works with segmentation; local replacement works with paging d) Global replacement uses the working set model; local replacement does not
   34. ______ is an improved algorithm that is uses [sic] reference bit and modify bit in concert a) Clock algorithm b) Second chance c) Enhanced second chance d) Enhanced clock algorithm
   35. Which of the following algorithms uses a circular buffer to approximate LRU? a) FIFO b) Clock c) Optimal d) Second chance
   36. How does Copy-On-Write (COW) improve process creation performance? a) By copying all memory pages at the time of process creation b) By sharing pages between parent and child processes until a write occurs c) By sharing pages between parent and child processes d) By reducing the size of the page table
   37. In the Proportional allocation the system allocates frames to a process according to its size assume that you have m=128 ,s1=30 , s2= 215 the allocated frames for process 1 and process 2 are? a) a1=16, a2=112 b) a1=17, a2=114 c) a1=18, a2= 112 d) a1=16, a2=114
   38. When several processes access the same data concurrently and the outcome of execution depends on a particular order in which the access takes place, is called? a) dynamic condition b) race condition c) essential condition d) critical condition
   39. In Unix, which system call creates the new process? a) new b) fork c) create d) none of the mentioned
   40. What is the main function of the command interpreter? a) to provide the interface between the API and application program b) to get and execute the next user-specified command c) to handle the files in the operating system d) none of the mentioned
   41. What is the waiting state of a process? a) when the process is scheduled to run after some execution b) when the process is unable to run until some tasks have been completed c) when the process is performing an I/O operation d) none of the mentioned
   42. A process stack does not contain ______ a) Function parameters b) Local variables c) Return addresses d) Global variables
   43. The primary distinction between the short-term scheduler and the long-term scheduler is the ______ a) Length of their queues b) Type of processes they schedule c) Frequency of their execution d) None of the mentioned
   44. What is the objective of multiprogramming? a) To have multiple programs waiting in a queue ready to run b) To minimize CPU utilization c) To maximize CPU utilization d) None of the mentioned
   45. If all processes are I/O bound, the ready queue will almost always be ______ and the short-term scheduler will have a ______ to do. a) full, little b) full, lot c) empty, little d) empty, lot
   46. Which of the following must be saved on a context switch between processes? a) Contents of registers b) Program counter c) Both (a) and (b) d) None of the mentioned
   47. What is the degree of multiprogramming? a) the number of processes executed per unit of time b) the number of processes in the ready queue c) the number of processes in the I/O queue d) the number of processes in memory
   48. Which of the following is NOT a requirement for solving the Critical-Section Problem? a) Mutual Exclusion – Only one process can be executed in its critical section at a time. b) Progress – If no process is in the critical c) section, any process requesting entry should be allowed to proceed. d) Bounded Waiting – A process should not wait indefinitely to enter its critical section. e) Priority Inversion – Lower-priority processes should always yield to higher-priority processes. [printed with labels a–e; the Progress sentence is split across b and c, sic]
   49. Which of the following two operations are provided by the IPC facility? a) write & send a message b) send & receive a message c) send & read a message d) receive & read a message
   50. In indirect communication between processes P and Q ______ a) there is another process R to pass the messages between P and Q b) there is another machine between the two processes to help communication c) there is a mailbox to help communication between P and Q d) none of the mentioned
   51. In the Zero capacity queue ______ a) the queue can store at least one message b) the sender blocks until the receiver receives the message c) the sender keeps sending and the messages don't wait in the queue d) none of the mentioned
   52. What is a client-side stub? a) transmits the message to the server-side stub to invoke a remote procedure b) packs the parameters into a form transmittable over the network c) locates the port on the server d) all the mentioned
   53. What is the full form of RMI? a) Remote Memory Installation b) Remote Memory Invocation c) Remote Method Invocation d) Remote Method Installation
   54. In the layered approach of Operating Systems ______ a) Bottom Layer (0) is the User interface b) Topmost Layer (N) is the User interface c) Bottom Layer (N) is the hardware d) Topmost Layer (N) is the hardware
   55. In the context of operating system design, what is the primary benefit of separating policy from mechanism? a) It simplifies the implementation of the operating system. b) It allows for maximum flexibility if policy decisions need to be changed later. c) It reduces the need for system calls. d) It improves the performance of the operat[illegible] system. [word clipped at right margin]
   56. Which of the following operating systems is an example of a hybrid system that combines multiple approaches to address performance, security, and usability needs? a) MAC OS b) Linux c) Windows d) All of the above
   - Passage printed before 57–58: "All processes share a semaphore variable mutex, initialized to 1. Each process must execute wait(mutex) before entering the critical section and signal(mutex) afterward."
   57. Suppose a process executes in the following manner: `signal(mutex); ..... critical section wait(mutex);` In this situation: a) a deadlock will occur b) processes will starve to enter the critical section c) several processes may be executing in their critical section d) all of the mentioned
   58. Suppose a process executes in the following manner: `wait(mutex); ..... critical section ..... wait(mutex);` In this situation: a. a deadlock will occur b. processes will starve to enter the critical section c. several processes may be executing in their critical section d. all of the mentioned
   59. In the Readers-Writers Problem, which of the following statements is true regarding the first variation of the problem? a) Writers are given priority over readers, and no reader is allowed to read while a writer is waiting. b) Readers are given priority over writers, and no writer is allowed to write while a reader is reading. c) Both readers and writers are given equal priority, and they can access the shared data simultaneously. d) Writers are given priority, but readers can still read if no writer is waiting.
   60. In the context of semaphore implementation, what is the primary disadvantage of using busy waiting? a) It increases the complexity of the code. b) It wastes CPU cycles while waiting for a resource to become available. c) It can lead to deadlock if not implemented correctly. d) It violates the bounded waiting requirement
2. **Question two: Essay Questions [30 Marks]**
   1. Selecting a CPU scheduling algorithm for a particular OS can be difficult. Briefly describe the different evaluation methods to select the suitable algorithm and show the advantages and disadvantages of using each method. **[10 Marks]**
   2. Illustrate by drawing only the process of logical to physical address translation in the case of: **[10 Marks]** a. Contiguous Allocation b. Paging c. Segmentation
   3. a) Consider the following set of processes with their arrival times and burst times: **[5 Marks]**

      | Process | Arrival Time | Burst Time |
      |---|---|---|
      | P1 | 0 | 6 |
      | P2 | 1 | 3 |
      | P3 | 2 | 8 |
      | P4 | 3 | 4 |

      Assume the time quantum for Round Robin scheduling is 3 units. Calculate average waiting time and turnaround time for each process.
      b. Giving the reference string 7,0,1,2,0,3,0,4,2,3,0,3,0,3,2,1,2,0,1,7,0,1 with 3 frames: calculate the number of page faults in case of i) LRU II)FIFO III)Optimal page replacement algorithms **[5 Marks]**
   - Closing line: "Good Luck".

## Historical duplicate scan — old `final/11- Final 2025.pdf` (excluded; not the new OS Final 2025)

- This section concerns the prior tracked file `final/11- Final 2025.pdf` (7 pages, scan `f2025-1..7.png`), which is no longer in the working tree. It was excluded from the site because it duplicated Final 2023. **It is not the separately supplied `final/OS Final 2025.pdf` transcribed below.**
- This file is **not usable as a stand-alone paper**: it has no cover page and its 7 pages are numbered "Page 2 of 8" through "Page 8 of 8" — i.e. it is the question portion of an 8-page paper in the same layout as Final 2023's pages 2–8. No institution, course code, semester, instructors, date or duration are present in the file.
- Page-by-page comparison against Final 2023 (`f2023-2..8.png`): **every printed item is word-for-word, number-for-number identical to Final 2023** — Q1 T/F statements 1–30; Q2 MCQs 31–60 with the same stems and options (including the duplicated options b/c at 50); Q3 problems 61–70 with the same process table (P1 0/5/2, P2 1/3/1, P3 2/8/4, P4 3/6/3), the same 64 KB / 16 frames paging data (65–67), and **the same reference string 7,0,1,2,0,3,0,4,2,3,0,3,0,3,2,1,2,0,1,7,0,1 with 3 frames** (68–70); Q4 [6 Marks] and Q5 [9 Marks] identical. Marks headers unchanged: Q1 [15 Marks], Q2 [15 Marks], Q3 [15 Marks], Q4 [6 Marks], Q5 [9 Marks].
- **Differences vs Final 2023 (the complete list):** (a) no cover page; (b) student handwritten annotations only — T/F letters beside Q1 statements (1 T, 2 F, 3 T, 4 F, 5 T, 6 T, 7 T, 8 T, 9 T, 10 T, 11 F, 12 F, 13 T, 14 F, 15 F, 16 T, 17 T, 18 T, 19 T, 20 T, 21 T, 22 F, 23 T, 24 F, 25 T, 26 F, 27 T, 28 F, 29 F, 30 F), circled MCQ choices (31 c, 32 d, 33 c, 34 c, 35 c, 37 b, 38 a, 39 d, 40 c, 41 a, 42 d, 43 b, 44 a, 45 a, 46 a, 47 a, 48 b, 49 b, 50 b/c, 51 c, 52 c, 53 c, 54 d, 55 b, 56 d, 57 a, 58 b, 59 b, 60 c, 61 a, 62 c, 63 d, 64 a, 65 c, 66 b, 67 d, 68 c, 69 c/d, 70 b), a boxed note "9.75 is The correct answer" beside Q3 item 63, a handwritten Q4 answer (system calls provide a programming interface for services; system programs provide a convenient environment for program development and execution; the three parameter-passing methods), and "Solved in Final 2024" written under Q5.
- **Changed items in the old duplicate scan: none.** In particular the reference string was **not** changed between Final 2023 and this file (both print the same 22-value string above; Final 2024 repeats it too). This historical duplicate is not a source for the newly supplied 2025 question bank; see the separate transcription below.

## OS Final 2025 — `final/OS Final 2025.pdf` (7 pages; included)

- The supplied paper begins “Attempt ALL Questions” and has no printed institution, course code, semester, date, duration, or instructors. The filename identifies it as OS Final 2025. The duration is not printed; the site record uses 120 minutes to match the other OS finals.
- No official answer key accompanied this paper. Independently worked, course-based explanations are stored with the question-bank items; they are not represented as an official key.
- Printed marks sum to 60: Q1 10, Q2 10, first printed Q3 5, second printed Q3 10, Q5 15, Q6 5, Q7 5. The paper prints two different questions as Q3 and contains no Q4 label.

1. **Q1 [10 Marks]** — Mark each statement with T or F on the Bubble Sheet:
   1. The reader-writer locks problem allows multiple writers to access a shared resource simultaneously.
   2. Demand Paging requires that the entire process be loaded into physical memory before execution can begin.
   3. Belady's Anomaly (the phenomenon where increasing the number of available frames increases the page-fault rate) is typically observed in the LRU page replacement algorithm.
   4. Load balancing is not necessary in systems with processor affinity.
   5. Base and Limit registers are primarily used to protect the memory space of one process from being illegally accessed by another process.
   6. Paging eliminates all forms of memory fragmentation.
   7. Round-Robin (RR) scheduling is a non-preemptive algorithm.
   8. Segmentation is primarily designed to eliminate external fragmentation.
   9. The Working Set Model is a strategy used to prevent thrashing.
   10. If the time quantum in RR is extremely large, the RR algorithm effectively becomes Shortest-Job-First (SJF).
   11. An OS performs two main functions: resource allocation and application development.
   12. The primary goal of a multilevel feedback queue is to separate processes according to their CPU burst characteristics.
   13. Preemptive SJF is also known as Shortest-Remaining-Time-First (SRTF).
   14. The Ready queue holds processes that are waiting for an I/O event to complete.
   15. Shared memory is generally a faster mechanism for Interprocess Communication (IPC) than message passing.
   16. The operating system's kernel is the only program running in privileged mode.
   17. Cascading termination means that when a parent process terminates, all its child processes must also terminate.
   18. The distinction between user mode and kernel mode is enforced by software alone.
   19. The trap instruction is used to switch the CPU from kernel mode to user mode.
   20. The critical section problem is the issue of allowing multiple processes to execute a shared code segment concurrently.

2. **Q2 [10 Marks]** — Select an appropriate choice for each of the following sentences on the Bubble Sheet:
   21. What is an interrupt? a. A user-generated command. b. A signal from a process to the OS. c. A hardware-generated signal that changes the flow of execution. d. A software error condition.
   22. What is the phenomenon where a process spends more time paging than executing? a. Multitasking. b. Thrashing. c. Context switching. d. Fragmentation.
   23. Which of the following is a mechanism that allows a process to request a service from the operating system kernel? a. System call. b. API call. c. System boot. d. Hardware interrupt.
   24. What is the purpose of a pipe in IPC? a. To allow two processes to share a region of memory. b. To broadcast a message to multiple processes. c. To synchronize two processes. d. To allow two processes to communicate in a producer-consumer fashion.
   25. A program in execution is called a: a. Program counter. b. Job. c. Process. d. Thread.
   26. The portion of the operating system that selects a process from the Ready queue and assigns the CPU to it is the: a. Dispatcher. b. Medium-term scheduler. c. Long-term scheduler. d. Process creator.
   27. In a preemptive scheduling environment, a process can be interrupted in the middle of its execution if: a. Its time slice expires. b. A higher-priority process arrives. c. It moves from running to waiting. d. All of the above (A and B are causes for preemption; C is a voluntary switch).
   28. Which technique can be used to prevent starvation in a priority-based scheduling system? a. Preemption. b. Time quantum. c. Aging. d. Context switching.
   29. The algorithm that estimates the length of the next CPU burst using exponential averaging is used to approximate the next burst in which scheduler? a. Shortest-Job-First (SJF). b. Round Robin. c. FCFS. d. Priority.
   30. What is a race condition? a. Two processes trying to access the CPU at the same time. b. A situation where the outcome of execution depends on the order of access to shared data. c. A deadlock situation between two or more processes. d. A starvation issue in the Ready queue.
   31. The Bounded-Buffer (Producer-Consumer) problem requires synchronization primitives to ensure: a. Only one producer and one consumer are running. b. The buffer size is always equal to the number of processes. c. That the producer is always faster than the consumer. d. Mutual exclusion when accessing the buffer and correct count management.
   32. What is the fundamental difference between a mutex lock and a binary semaphore? a. A binary semaphore is more efficient. b. A mutex can be used to count resources. c. A mutex has an ownership concept (only the locker can unlock it), while a binary semaphore does not. d. A binary semaphore only supports busy waiting.
   33. What memory management technique allows the physical address space of a process to be non-contiguous? a. Contiguous allocation. b. Paging. c. Swapping. d. Compaction.
   34. Which of the following is a drawback of the Best Fit memory allocation strategy? a. Produces the smallest leftover hole, contributing to greater external fragmentation. b. Always allocates a large block, leading to internal fragmentation. c. Slow search time as it checks all holes. d. Suffers from the convoy effect.
   35. Which of the following is an advantage of using a small page size? a. Smaller page table size. b. Reduced internal fragmentation. c. Faster address translation. d. Better TLB hit rate.
   36. The memory allocation strategy that allocates the largest available hole is: a. First Fit. b. Best Fit. c. Worst Fit. d. Next Fit.
   37. A Reentrant Code (or pure code) segment in a segmented system can be: a. Shared by multiple processes concurrently. b. Executed in user mode only. c. Shared only between the parent and child process. d. Modified by any process.
   38. If a process requires N pages and the frame size is F, the maximum internal fragmentation for the process is: a. N × F. b. F. c. F − 1 (the size of the page frame minus one byte). d. N × (F − 1).
   39. What is the main advantage of Virtual Memory? a. Elimination of all fragmentation. b. Faster CPU scheduling. c. Reduced number of system calls. d. Allows processes to execute even if they are only partially in main memory, enabling larger programs and more processes.
   40. What is the primary purpose of the Dirty Bit (or modified bit) in a page table entry? a. To indicate if the page has been referenced. b. To avoid writing an unmodified page back to the swap space during replacement. c. To check for memory protection violations. d. To indicate if the page is currently in memory.

3. **Q3 [5 Marks]** — A paging system uses a Translation Lookaside Buffer (TLB). Given: TLB hit ratio H = 90%, Time taken to access the TLB = 20 ns, Time taken to access main memory = 100 ns. Calculate the Effective Access Time (EAT) for a memory reference.

3. **Q3 [10 Marks]** — A process has access to 3 physical frames. The page reference string is:

   `7, 0, 1, 2, 0, 3, 0, 4, 2, 3, 0, 3, 2, 1, 2, 0, 1, 7, 0, 1`

   Fill in the table and calculate the total number of page faults using both the Least Recently Used (LRU) and First-In, First-Out (FIFO) page replacement algorithms. The paper provides rows for Frame 1, Frame 2, Frame 3 and “Fault?” under each algorithm, then asks for total LRU and FIFO page faults.

5. **Q5 [15 marks]** — Consider the following set of processes, the arrival time and the length of the CPU burst time given in milliseconds:

   | Process | Arrival Time (AT) | Burst Time (BT) | Priority |
   |---|---:|---:|---:|
   | P₁ | 0 | 8 | 4 |
   | P₂ | 1 | 4 | 1 |
   | P₃ | 2 | 2 | 3 |
   | P₄ | 3 | 1 | 2 |

   1. Write the four Gantt charts that illustrate the execution of these processes using the following scheduling algorithms: FCFS, preemptive SJF, non-preemptive priority (a smallest priority number implies a higher priority), and RR (quantum = 3). The Gantt chart (execution sequence) should follow this format example: P1(0-2) → P2(2-4) → P3(4-6).
   2. What is the Turnaround Time (TAT) of each process for each of the scheduling algorithms in part a?
   3. What is the Waiting Time (WT) of each process for each of the scheduling algorithms in part a?
   4. What are the average Turnaround Time and Waiting Time of each algorithm? Circle the algorithm results in the minimum average Turnaround Time and Waiting Time.

   The paper then prints answer lines for FCFS, “SJF (Non-preemptive),” “SRTF (preemptive SJF),” “Priority (Non-preemptive),” “Priority (preemptive),” and “Round Robin q=3),” followed by TAT and WT tables with those six algorithm columns. Thus the prose lists four, but the answer tables request six variants.

6. **Q6 [5 marks]** — Define the Critical-Section Problem and discuss the three essential requirements that any solution to this problem must satisfy to be considered valid.

7. **Q7 [5 marks]** — In the Bounded-Buffer problem, why is a binary semaphore (mutex) necessary even if we are already using counting semaphores to track empty and full slots?

- Closing line: “With Our Best Wishes”.
