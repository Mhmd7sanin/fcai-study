# CAO — Historical Exam Transcriptions (verbatim extraction)

> Source PDFs/scans live in `subjects/coa/exams/`. Transcribed for the question bank.
> Scan-only papers were read at ~110 DPI and visually verified. Total marks per question
> are reproduced exactly as printed. Where the printed paper has an evident typo it is
> marked `[sic]`.

## Final 2009 — `exams/final/2009.pdf` (1 page, scan)

- Header: Cairo University, Faculty of Computers & Information
- Subject: Computer Architecture and Organization — Subject Code: CS 322
- Examiner: Ahmed Shawky Moussa
- Semester: Fall 2009 — Saturday, January 16, 2010 — Duration: 2 hours
- Instructions: Open Book Exam (Books must be clean inside). Answers must be clearly readable.

1. **Question 1 [10 points]** — A program takes 5 hours to run on a regular computer. 40% of
   the program code is parallelizable. What is the maximum percentage of speedup possible if
   the program runs on an IBM Blue Gene computer with 1024 processors? Justify your answer.
2. **Question 2 [10 points]** — Give three reasons for why computer industry preferred
   multi-cycle processor implementation over single-cycle designs.
3. **Question 3 [10 points]** — Check Figure 5.24 on page 314. There are two adjacent MUXs on
   the upper right corner. Are they both needed or can we get rid of one or both of them?
   Justify your answer.
4. **Question 4 [15 points]** — Consider the code segment below:
   ```mips
   lw $3, 10($4)
   beq $3, $5, loop
   sw $9, 0($7)
   addiu $9, $5, 9
   loop: slt $1, $3, $5
   ```
   a. For this code to execute correctly assuming no hazards solutions are available, will
   there be any cycle(s) which must be stalled? Show details by completing the following
   table. You may add more columns or rows if you need to. **[6 marks]**
   b. How much better can hardware solutions alone improve the performance of this code?
   **[6 marks]**
   c. How much better can software solutions alone improve the performance of this code?
   **[3 marks]**
   (Answer table: rows `lw`, …; columns `C1 C2 C3 C4 C5 C6 C7`, with `IF ID EX MEM WB` for `lw`.)
5. **Question 5 [15 points]** — Consider the code segment above in Question 5 [sic — refers to
   the code in Question 4]:
   a. Translate the code into C.
   b. Translate the code into binary machine code for the MIPS R2000.
   c. Translate the code into decimal machine code for the MIPS R2000 splitting the fields of
   each instruction.
6. **Question 6 [5 points]** — How much time does it take to run the above code on your own
   computer?

## Final 2011 — `exams/final/2011.jpg` (1 page scan) AND `exams/final/2012.pdf` (identical paper)

- Header: Cairo University, Faculty of Computers & Information
- Subject: Computer Architecture and Organization — Subject Code: CS 322
- Examiner: Ahmed Shawky Moussa
- Semester: Fall 2011 — 10 January, 2012 — Duration: 2 hours
- Instructions: Open Book Exam (Books must have no hand writing). Answers must be clearly readable.
- **Duplicate note:** `2012.pdf` is the same Fall 2011 paper (same header date 10 January 2012).
  Both files are kept as originals; the question bank links to exam `final-2011` and notes the duplicate.

1. **Question 1 [10 points]** — Translate the following C code into Assembly Language of the
   MIPS processor:
   ```c
   for (i=0; i<n; i++)
     z[i] = z[i+1];
   ```
2. **Question 2 [10 points]** — Translate the code you generated in Question 1 into decimal
   code showing the fields of each instruction.
3. **Question 3 [10 points]** — Translate the code you generated in Question 2 into Binary
   Machine Language without field divisions.
4. **Question 4 [10 points]** — Extend the following timeline to show how the program will
   execute and the number of cycles it takes in a Single-Cycle Implementation of the Processor.
   (Table columns C1..C5, 3 rows.)
5. **Question 5 [10 points]** — Repeat Question 4 for a Multi-Cycle implementation.
6. **Question 6 [10 points]** — Repeat Question 5 for multi-cycle with pipelining assuming no
   performance optimization solutions but producing correct results.
7. **Question 7 [10 points]** — Did you encounter any hazards in Question 6? If you did,
   identify the hazard type in each case and show what hardware or software solutions can you
   use to provide better performance. If you did not identify any dependencies and explain why
   they did not pose a hazard.

## Final 2013 — `exams/final/2013.pdf` (2 pages, scan)

- Header: Faculty of Computers and Information, Cairo University
- Subject: Computer Architecture and Organization — CS 322
- Examiner: Ahmed Shawky Moussa
- Date: Sunday, December 30, 2012, 9 am — Duration: 2 Hours — Marks: out of 60
- Instructions: Open Book Exam (Books must have no hand writing). Answers must be clearly readable.

1. **Question 1 [15 points]** — A programmer was able to write 40% of his program code in
   parallel. If the program runs on a Blue Gene with 2048 processors.
   a. What is the limit of the speedup gained by the parallelization?
   b. What if we add one rack to the Blue Gene to have 4096 processors?
   c. What if the processors return to 2048 but the programmer parallelizes 60% of the code.
2. **Question 2 [10 points]** — You realized that 90% of your computer work is doing floating
   point arithmetic. A company proposes to make the floating point operations on your machine
   1000 times faster for making your machine 100 times the price of your system. Would you
   agree? Justify your answer.
3. **Question 3 [15 points]** — Consider the following parameters with units:
   `Ec` = execution time in cycles/program; `Es` = execution time in secs/program;
   `Ps` = performance rate in instructions/sec; `CT` = cycle time in sec/cycle;
   `CR` = clock rate in cycle/sec; `I` = instructions in instructions/program;
   `CPI` = average cycles per instruction in cycle/instruction.
   Complete the following formulas with the appropriate parameter or show that it is not
   possible using the supplied parameters:
   - `Es = ____ × CPI × CT`
   - `____ = I × CPI`
   - `Ps = ____ × CR`
4. **Question 4 [12 points]** — Encode the following instruction in machine code separating the
   coding of each field: `lw $V0, 4($V1)` (as printed: `$V0`, `$V1`).
5. **Question 5 [12 points]** — "When entering the function you may assume that:
   # a positive integer m is in $7
   # a positive integer n is in $8
   # a word aligned address of z[0] is in $9 (the dimension of array z is k > n)
   # and a word aligned address of s is in $10"
   Page 2 prints two versions of a MIPS function (the prompt sentence itself is not printed on
   the page; the function is to count elements `z[i] < m` and store the count in `s`).
   Version 1 (uses `$7` as loop-test temp, clobbering `m`; `slt $11,$5,$7`):
   ```mips
   funct:
     addi $2,$0,0      # initialize s to 0 (s in $2)
     addi $3,$0,0      # initialize i to 0 (i in $3)
     add  $4,$0,$9     # byte address of z[0] into $4
   again: slt $7,$3,$8 # true if i < n
     beq  $7,$0,endit  # branch to endit on false (i >= n)
     lw   $5,($4)      # load z[i] into $5
     slt  $11,$5,$7    # check if z[i] < m
     addu $2,$2,$11    # increment s by 1 if test satisfied
     addiu $4,$4,4     # address of z[i+1] into $4
     addi $3,$3,1      # i++
     j    again
   endit: jr $31       # return to caller
   ```
   Version 2 (uses `$13` for `m`; writes result to memory at `$10`):
   ```mips
   funct:
     addi $2,$0,0      # initialize s to 0 (s in $2)
     addi $3,$0,0      # initialize i to 0 (i in $3)
     add  $4,$0,$9     # byte address of z[0] into $4
   again: slt $7,$3,$8  # true if i < n
     beq  $7,$0,wha     # branch to wha on false (i >= n)
     lw   $5,($4)       # load z[i] into $5
     slt  $11,$5,$13    # check if z[i] < m
     addu $2,$2,$11     # increment $2 (s) by 1 if test satisfied
     addiu $4,$4,4      # address of z[i+1] into $4
     addi $3,$3,1       # i++
     j    again
   wha: sw  $2,($10)    # write result to s
     jr   $31           # return to caller
   ```
   Assumptions for Version 2 printed: `# a positive integer m is in $13`, `n` in `$8`,
   `# a word aligned address of z[0] is in $9 (the dimension of array z is k > n)`,
   `# and a word aligned address of s is in $10`.

## Final 2014 — `exams/final/2014.pdf` (1 page, scan)

- Header: Faculty of Computers and Information, Cairo University — Final Exam
- Department: Computer Science — Course: Computer Architecture and Organization — CS 322
- Examiner: Ahmed Shawky Moussa — Date: Sunday, 5 January 2014 — Duration: 2 hours — Total Marks: 60
- Instructions: Open Book Exam (Books must have no hand writing). Answers must be clearly readable.

1. **Question 1 [15 marks]**
   a. Write a program in a high-level language to demonstrate the effect of exploiting the
   concept of locality on performance. **[10 marks]**
   b. Which programming language did you use? What type(s) of locality does it exploit and how?
   **[5 marks]**
2. **Question 2 [15 marks]** — Write an assembly language program for the MIPS R2000 that
   defines 2 functions in addition to the main function. The 2 functions are as follows:
   a. `is_small` — a function that takes 1 input parameter which is a letter and returns 1 if the
   letter is small and 0 otherwise. (ASCII of the letters a–z is 97–122) **[5 marks]**
   b. `count_small_letters` — a function that counts the number of small letters in a given
   string. It takes 1 parameter, the address of the string. The function MUST call the `is_small`
   function to determine if each letter is small or not. **[10 marks]**
3. **Question 3 [10 marks]** — Select any sequence of 3–5 instructions in Question 2 and
   translate into machine code.
4. **Question 4 [20 marks]**
   a. Show how the instructions of Question 3 would run on a single cycle implementation of the
   R2000 **[5 marks]**
   b. Show how they would run on a multi cycle implementation (no pipelining) **[5 marks]**
   c. Show how they would run on a pipelined multi cycle implementation **[5 marks]**
   d. Show how they would run on a pipelined multi cycle implementation with best performance
   **[5 marks]**
5. **Question 5 [5 marks]** — A 64-bit address system uses a direct-mapped cache capable of
   storing 1 MB of data. If the block size is 4 words, what is the real size of the cache?

## Final 2016 — `exams/final/2016.pdf` (1 page, scan)

- Header: Cairo University, Faculty of Computers and Information — Final Exam
- Department: CS — Course: Computer Architecture and Organization — CS322
- Instructor: Ahmed Shawky Moussa — Date: December 12th, 2016 — Duration: 2 hours — Total Marks: 60
- Instructions: Open Book Exam (Books must have no hand writing). Answers must be clearly readable.

1. **Question 1 [30 marks]** — Write a program in the R2000 Assembly Language which includes
   3 different types of pipeline hazards. **[10 marks]** Identify all the hazards in the code
   with their types. **[10 marks]** Select one hazard of each type and define software and
   hardware solutions. **[10 marks]**
2. **Question 2 [20 marks]** — Your computer has 2 MB of cache memory. What is the actual cache
   size if you have a 64-bit system using a direct-mapped cache with 4-words block size?
   **[10 marks]** What if the same cache was on a 32-bit addressing system? **[10 marks]**
3. **Question 3 [20 marks]** — Write and explain a C or C++ program that demonstrates the
   concept of locality. **[10 marks]** Translate the program to Assembly Language for the R2000
   processor. **[5 marks]** Translate the program to machine code separating the fields of
   every instruction. **[5 marks]**

## Final 2017 — `exams/final/2017.jpg` (1 page scan)

- Header: Cairo University, Faculty of Computers and Information — Final Exam
- Department: CS — Course: Computer Architecture and Organization — CS322
- Instructor: Ahmed Shawky Moussa — Date: January 11th, 2017 — Duration: 2 hours — Total Marks: 60
- Instructions: Open Book Exam (Books must have no hand writing). Answers must be clearly readable.

1. **Question 1 [8 marks]** (as printed; sub-parts each say 8 marks)
   (a) Why does the processor have a shift left 2 between the sign extended 32 bits and the
   adder connected to the PC? **[8 marks]**
   (b) Is this component necessary? If Yes, can you suggest another solution? If No, how can
   we remove it? **[8 marks]**
2. **Question 2 [24 marks]** — Below are 2 versions of a procedure to increment the contents
   of an array:
   ```c
   increment1(int array[], int size)
   { int i;
     for (i = 0; i < size; i++)
       array[i] = array[i] + 1;
   }
   increment2(int *array, int size)
   { int *i;
     for(i = &array[0]; i < &array[size]; i++)
       *i = *i + 1;
   }
   ```
   (a) Translate both into assembly code for the MIPS R2000. **[8 marks]**
   (b) Translate both into machine code for the same processor. **[8 marks]**
   (c) Should we expect different performance? Explain your answer. **[8 marks]**
3. **Question 3 [24 marks]** — If we have 3 different implementations of a processor as
   follows: P1 has a clock rate of 3 GHz and average CPI of 1.5, P2 has clock rate of 2.5 GHz
   and a CPI of 1, and P3 has clock rate of 4 GHz and a CPI of 2.2:
   (a) In terms of number of instructions per second, what is the fastest and slowest
   processor? **[8 marks]**
   (b) If all the 3 execute a program in a 10 seconds time, find the number of cycles and
   number of instructions for each. **[8 marks]**
   (c) If we try to reduce the execution time by 30% by increasing the CPI 20%, what clock
   rate should we have? **[8 marks]**
4. **Question 4 [8 marks]** — Write 2 versions of a small C or C++ program to demonstrate how
   you may use concept(s) you learned in the course to enhance your programming. Explain the
   concept(s) and how it or they affect the program.

## Midterm 2026 Part 1 — `exams/midterm/Midterm 2026(part1).pdf` (JPEG image, 1 page)

- Header: Cairo University, Faculty of Computing and AI — Midterm Exam
- Department: CS — Course: Computer Architecture and Organization — Course Code: CS331
- Instructor: Ahmed Shawky Moussa — Date: November 14th, 2026 — Duration: 1 hours — Total Marks: 20
- Instructions: Open Book Exam (Books must have no hand writing).

1. **Question 1 [6 marks]**
   a. On a multicore system a program needs to modify the 3rd element of an array by adding
   the content of register 12 to it. The address of the array is in register 9. Write the
   code with comments to implement this part on the MIPS R2000 processor. **[3 marks]**
   b. If the system is not multicore but the program is multi-processes, would the
   implementation be different? Explain your answer **[3 marks]**
2. **Question 2 [6 marks]** — Write a C program equivalent to the program in Question 1.
3. **Question 3 [6 marks]** — Translate the Assembly code of Question 1 to Machine Code for
   the MIPS R2000.
4. **Question 4 [4 marks]** — A program runs in 20 seconds. Upon rewriting or recompiling the
   program we could reduce the number of machine instructions by 40%. When we ran it on the
   same computer it executed in 16.8 seconds. Explain how that happened.

## Midterm 2026 Part 2 — `exams/midterm/Midterm 2026(part2).pdf` (text PDF, 1 page)

- Header: Cairo University — Faculty of Computing and AI
- Title: Computer Architecture and Organization | Midterm Exam 2

1. **Question 1 [6 marks]** — In the single-cycle implementation of a processor, can we use
   one memory instead of two? Justify your answer.
2. **Question 2 [8 marks]** — If the 9-bit control input of the processor is set to (290)10,
   what does that tell you about the instruction being executed? Explain your answer.
3. **Question 3 [8 marks]** — Write an assembly language program for the MIPS R2000 that takes
   2 input numbers as the sides of a rectangle and produces the area and circumference of the
   rectangle.
