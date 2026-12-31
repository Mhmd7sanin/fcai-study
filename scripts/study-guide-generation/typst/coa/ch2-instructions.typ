#import "../lib/guide.typ": *

#show: guide-doc.with(
  chapter-label: "Chapter 2",
  title: "Instructions: Language of the Computer",
  range: "Sections 2.1–2.14 (except 2.8, 2.9)",
  description: "From C statements to MIPS instructions and the 32-bit numbers the machine actually executes: operands, two's complement, instruction formats, decisions, addressing, synchronization, translation, and arrays versus pointers.",
  lectures: "Lectures 02–05 · Labs 3–5",
  exam-matters: "Every past paper contains a C-to-MIPS translation and a machine-code encoding question. The 2009, 2011, 2013, 2014, 2016 and 2017 finals and the 2026 midterm all asked you to split instructions into fields and produce decimal/binary machine code; 2011 and 2017 asked for full loop or procedure translations; 2017 Q2(c) asked directly about array versus pointer performance; and 2017 Q1(a)–(b) asked why a shift-left-2 sits on the branch-offset path. The worked examples in this guide follow the exact field-splitting layout those questions expect.",
)

// ---- Local drawing helpers (built only from the shared template palette) ----

#let flow-box(body, fill: white, stroke-color: g-accent) = block(
  width: 100%,
  inset: (x: 8pt, y: 5pt),
  radius: 2pt,
  stroke: 0.7pt + stroke-color,
  fill: fill,
)[#align(center)[#body]]

#let calc-chip(body, fill: white, stroke-color: g-accent) = box(
  inset: (x: 6pt, y: 3.5pt),
  radius: 2pt,
  stroke: 0.7pt + stroke-color,
  fill: fill,
)[#text(font: "DejaVu Sans Mono", size: 8pt, fill: g-ink)[#body]]

#let down-arrow(label) = align(center)[
  #text(size: 12pt, fill: g-muted)[↓]
  #if label != none [ #text(font: "DejaVu Sans", size: 7pt, fill: g-muted)[#label]]
]

#let tool-chip(name, note) = block(
  width: 100%,
  inset: (x: 6pt, y: 4pt),
  radius: 2pt,
  stroke: 0.8pt + g-rust,
  fill: g-warm,
)[
  #align(center)[
    #text(font: "DejaVu Sans", size: 8.2pt, weight: "bold", fill: g-rust)[#name] \
    #text(font: "DejaVu Sans", size: 6.4pt, fill: g-muted)[#note]
  ]
]

#let artifact(body, fill: white, stroke-color: g-accent) = block(
  width: 100%,
  inset: (x: 8pt, y: 5pt),
  radius: 2pt,
  stroke: 0.8pt + stroke-color,
  fill: fill,
)[#align(center)[#body]]

// ============================================================================
== 2.1 Introduction

#definition(title: "Instruction set")[
  The words of a computer's language are called *instructions*, and the vocabulary of commands understood by a given architecture is called its *instruction set* (also called its instruction set architecture, or ISA).
]

To command a computer's hardware you must speak its language. This chapter teaches that language top-down: we begin with a readable notation that looks like a restricted programming language, add one restriction at a time, and end with the 32-bit binary numbers the processor actually fetches from memory. The instruction set used throughout is *MIPS*, an elegant representative of the instruction sets designed since the 1980s. Real machines speak close dialects of the same language — ARMv7 is similar to MIPS, x86 dominates the PC and cloud, and ARMv8 extends ARMv7 to 64-bit addresses — because every computer is built from the same hardware technologies and must provide the same handful of basic operations: arithmetic, data movement, logic, and decisions. Once you learn one instruction set, picking up another is mostly vocabulary.

#keypoint[
  Two ideas make the whole chapter fit together. *Instructions are represented as numbers*, and *programs are stored in memory just like data*. Together they give the *stored-program concept*: memory can hold an editor's source code, its compiled machine code, the text being edited, and the compiler that produced the code — and the processor treats all of them as bit patterns. This is why a general-purpose computer can switch from accounting to writing a book simply by loading different numbers into memory.
]

Two design principles recur in every section and explain *why* MIPS looks the way it does:

+ *Simplicity favors regularity.* Fixed instruction length, fixed operand counts, and similar field positions make both hardware and decoding simpler.
+ *Smaller is faster.* A small register file is faster to access, and a 5-bit register field fits comfortably inside a 32-bit instruction.

A third principle — *good design demands good compromises* — appears in §2.5 when one fixed format turns out to be too restrictive.

#source-note[Source: §2.1–§2.7, pp. 62–95; §2.10–§2.14, pp. 111–144 (Patterson & Hennessy, 5th ed.).]

#exam-note[
  The lecturer's questions use the *MIPS R2000* (the 32-bit MIPS of this chapter) and often write registers in numbered form (`$9`, `$12`) rather than by name (`$t1`, `$t4`). Keep the register-number table in §2.5 handy: translating between `$t1` and `9` is needed in almost every machine-code question, including the 2026 midterm.
]

#exam-note[
  *Scope note.* Sections 2.8 (procedure calls) and 2.9 (system calls) are excluded from the CS331 syllabus, so `jal`/`jr` conventions, stack frames and system calls are not taught in depth here; they appear only where an in-scope section uses them in an example, and are flagged.
]

== 2.2 Operations of the Computer Hardware

Every computer must be able to perform arithmetic. In MIPS assembly language the notation

```
add a, b, c
```

instructs the computer to add the two variables `b` and `c` and place their sum in `a`. MIPS arithmetic is deliberately rigid: *each instruction performs exactly one operation and has exactly three operands* — two sources and one destination. To place the sum of four variables `b`, `c`, `d`, and `e` into `a`, one operation is not enough:

```
add a, b, c      # a = b + c
add a, a, d      # a = b + c + d
add a, a, e      # a = b + c + d + e
```

Three instructions are required because each instruction can add only two numbers. The text after `#` is a comment for humans and is ignored by the hardware; unlike C, every instruction occupies its own line and a comment runs to the end of the line.

Why insist on exactly three operands instead of allowing variable-length instructions with arbitrary operand counts? Because hardware for a variable number of operands is more complicated than hardware for a fixed number. This is the first design principle in action: *simplicity favors regularity*.

High-level languages hide this rigidity, but a compiler must respect it. When a C statement contains more than one operation, the compiler breaks it into a sequence of single-operation MIPS instructions and invents temporary variables to hold intermediate results.

#example(title: "Compiling C assignments into MIPS")[
  *Simple statements.* Given the C segment

  ```c
  a = b + c;
  d = a - e;
  ```

  a compiler produces two instructions, one per operation:

  ```
  add a, b, c      # a = b + c
  sub d, a, e      # d = a - e
  ```

  *A nested expression.* For

  ```c
  f = (g + h) - (i + j);
  ```

  the compiler cannot compute the whole right-hand side in one instruction. It creates two temporaries, `t0` and `t1`, computes the two parenthesised sums first, and then subtracts:

  ```
  add t0, g, h     # t0 = g + h
  add t1, i, j     # t1 = i + j
  sub f, t0, t1    # f = (g + h) - (i + j)
  ```

  Notice that the *order* of the instructions matters: both sums must exist before the subtraction can use them. The same three-instruction shape will appear again in §2.3 once the variables are assigned real registers.
]

#pitfall[
  Do not write a single MIPS instruction for a compound C expression, and do not put two assembly instructions on one line. One line = one operation; extra operations mean extra temporary registers. In exams, showing the temporaries explicitly is expected and earns the working marks.
]

== 2.3 Operands of the Computer Hardware

Unlike variables in a high-level language, the operands of MIPS arithmetic instructions are restricted: they must come from a limited number of special locations built directly into the hardware called *registers*. MIPS has 32 registers, each 32 bits wide. A group of 32 bits occurs so frequently that the architecture gives it a name.

#definition(title: "Word")[
  A *word* is the natural unit of access in a computer, usually 32 bits in MIPS, and corresponds to the size of a register in the MIPS architecture. MIPS registers are 32 bits wide; there are 32 of them.
]

Why only 32 registers? Two reasons pull in opposite directions. First, *smaller is faster*: a larger register file increases the distance electrical signals must travel and can lengthen the clock cycle. Second, instruction fields must encode registers: 32 registers need exactly 5 bits ($2^5 = 32$), whereas 64 registers would need 6 bits in every register field of every instruction. The designer balances the programmer's appetite for registers against these costs.

MIPS names registers with a dollar sign and a two-character mnemonic. For now, remember the two groups used for C variables and compiler temporaries:

- `$s0`–`$s7` are registers 16–23, conventionally used for variables that correspond to C variables.
- `$t0`–`$t7` are registers 8–15, used for temporary values created while compiling.
- `$zero` is register 0. It is hard-wired to the value 0 and cannot be changed; this small trick makes several useful operations (such as copying a register) fall out of existing instructions.
- `$at` is register 1, reserved for the assembler to handle large constants and pseudoinstructions (see §2.12).

=== Register operands

It is the compiler's job to associate program variables with registers. Revisiting the previous example, if `f`, `g`, `h`, `i`, and `j` are assigned to `$s0` through `$s4`, the compiled code is:

```
add $t0, $s1, $s2    # $t0 = g + h
add $t1, $s3, $s4    # $t1 = i + j
sub $s0, $t0, $t1    # f = (g + h) - (i + j)
```

=== Memory operands

Registers are fast but few, while C programs use arrays and structures with thousands of elements. Those composite data structures live in main memory, which holds billions of data elements. Because MIPS arithmetic instructions can operate *only* on registers, the instruction set includes *data transfer instructions* that copy data between memory and registers:

- *load* copies a word from memory into a register; the MIPS mnemonic is `lw` (load word).
- *store* copies a word from a register into memory; the MIPS mnemonic is `sw` (store word).

#definition(title: "Data transfer instruction")[
  A *data transfer instruction* is a command that moves data between memory and registers. Arithmetic instructions never access memory directly; a value must be loaded into a register, operated on, and (if it must persist) stored back.
]

A load or store instruction specifies a memory address as the sum of two pieces:

- a *base register*, which holds a starting address (for example, the base address of an array), and
- an *offset* stored inside the instruction, which selects an element relative to that base.

Thus `lw $t0, 8($s3)` means: read the word at byte address `$s3 + 8` and place it in `$t0`. The constant `8` is the offset and `$s3` is the base register. The same syntax is used by `sw`.

Memory is *byte addressed*: every address identifies an 8-bit byte, and consecutive bytes have consecutive addresses. Since a word has 4 bytes, consecutive *word* addresses differ by 4. MIPS words must start at addresses that are multiples of 4; this is called an *alignment restriction*. MIPS is also *big-endian* (the leftmost byte of a word holds the word's most significant bits), though endianness only matters if the same data is accessed both as a word and as individual bytes.

#example(title: "Compiling C when an operand lives in memory")[
  Assume `g` is in `$s1`, `h` is in `$s2`, and the base address of the word array `A` is in `$s3`.

  *One memory operand:*

  ```c
  g = h + A[8];
  ```

  The address of `A[8]` is base + `8 * 4` = base + 32 bytes. Load it into a temporary, then add:

  ```
  lw  $t0, 32($s3)     # $t0 = A[8]
  add $s1, $s2, $t0    # g = h + A[8]
  ```

  *Two memory operands:* the textbook first shows the simplified `lw $t0, 8($s3)`, then corrects it for byte addressing.

  ```c
  A[12] = h + A[8];
  ```

  requires a load, an add, and a store. The offset for `A[8]` is `8 * 4 = 32`; the offset for `A[12]` is `12 * 4 = 48`:

  ```
  lw  $t0, 32($s3)     # $t0 = A[8]
  add $t0, $s2, $t0    # $t0 = h + A[8]
  sw  $t0, 48($s3)     # A[12] = h + A[8]
  ```

  Both offsets are byte offsets. If the index were used unscaled (`8`, `12`), the program would touch `A[2]` and `A[3]` instead.
]

#pitfall[
  Forgetting the factor of 4 is the classic assembly error. For a `int` (word) array, the offset for `A[k]` is `4k`, normally computed as `sll` by 2 when `k` is in a register. Also check alignment: a valid word address is a multiple of 4.
]

#diagram(caption: [How `lw $t0, 32($s3)` computes its memory address. The 16-bit offset field is sign-extended and added to the base register; the sum is a byte address, so word element `A[8]` lies 32 bytes (not 8 bytes) from the base. The selected word is then loaded into the destination register named by `rt`.])[
  #text(font: "DejaVu Sans", size: 7.4pt, weight: "bold", fill: g-accent)[Machine instruction: `lw $t0, 32($s3)` (I-format)]
  #v(2pt)
  #field-row((("31–26", "35", 6), ("25–21", "19 = $s3", 5), ("20–16", "8 = $t0", 5), ("15–0", "32", 16)))
  #v(5pt)
  #down-arrow("decode fields")
  #grid(
    columns: (1fr, auto, 1fr),
    align: horizon,
    column-gutter: 6pt,
    [#flow-box[Base register `$s3` = `0x0000 1000`]],
    [#text(size: 14pt, fill: g-accent)[+]],
    [#flow-box[Offset field = 32 = `0x0000 0020` (sign-extended to 32 bits)]],
  )
  #v(3pt)
  #down-arrow("32-bit adder")
  #flow-box(fill: g-accent-soft)[Effective byte address = `0x0000 1000` + `0x0000 0020` = `0x0000 1020`]
  #v(3pt)
  #down-arrow("aligned word access")
  #grid(
    columns: (1fr, 1fr, 1fr, 1fr),
    column-gutter: 3pt,
    [#block(width: 100%, stroke: 0.6pt + g-rule, inset: 5pt, radius: 2pt)[#align(center)[#text(font: "DejaVu Sans Mono", size: 7.6pt)[0x1018 \ A[6]]]]],
    [#block(width: 100%, stroke: 0.6pt + g-rule, inset: 5pt, radius: 2pt)[#align(center)[#text(font: "DejaVu Sans Mono", size: 7.6pt)[0x101C \ A[7]]]]],
    [#block(width: 100%, stroke: 1.1pt + g-accent, fill: g-accent-soft, inset: 5pt, radius: 2pt)[#align(center)[#text(font: "DejaVu Sans Mono", size: 7.6pt, weight: "bold")[0x1020 \ A[8]]]]],
    [#block(width: 100%, stroke: 0.6pt + g-rule, inset: 5pt, radius: 2pt)[#align(center)[#text(font: "DejaVu Sans Mono", size: 7.6pt)[0x1024 \ A[9]]]]],
  )
  #v(3pt)
  #down-arrow("load word")
  #flow-box[Register `$t0` (field `rt` = 8) ← `Memory[0x0000 1020]`]
] <fig-memaddr>

Figure @fig-memaddr shows the complete calculation. The base register holds a byte address, and the offset is also measured in bytes. This is why an array index cannot be used directly as the offset.

=== Registers versus memory, and constant operands

Many programs have more variables than the machine has registers. The compiler keeps the most frequently used variables in registers and *spills* the rest to memory, using loads and stores to move them back and forth. Registers win on three counts: they are faster to access, they support arithmetic directly (two sources and one result in a single instruction), and they consume less energy. A data transfer instruction, by contrast, moves one value without operating on it.

#data-table(
  columns: (1fr, 1.25fr, 1.25fr),
  header: ("Aspect", "Register-register arithmetic (e.g. add, sub)", "Data transfer (e.g. lw, sw)"),
  rows: (
    ("Operands", "Two source registers, one destination register", "One register and one memory word (base register + offset)"),
    ("Operation performed", "Computes a new value", "Copies a value; no computation"),
    ("Memory access", "None", "Exactly the addressed word"),
    ("Speed and energy", "Fastest, lowest energy", "Slower; on-chip caches reduce but do not remove the cost"),
    ("Typical use", "All actual computation", "Loading variables/array elements; storing results; spilling registers"),
  ),
)

Constants appear in more than half of the arithmetic operations in real programs (for example, incrementing a loop index). Loading every constant from memory would waste an instruction and a memory access. MIPS therefore provides *immediate* forms in which one operand is a constant embedded in the instruction itself. The instruction `addi $s3, $s3, 4` adds 4 to `$s3` in one instruction, where the older approach needed `lw` (of a stored constant) followed by `add`. Likewise, `move $t0, $t1` is really `add $t0, $zero, $t1`: the constant-zero register turns `add` into a copy. This is the "make the common case fast" idea at work.

#exam-note[
  *2011 Q1, 2017 Q2, 2026 midterm part 1 Q1* all start from a short C snippet and expect MIPS. The marks come from three habits: (1) map every variable to a named register and state the mapping; (2) scale every array index by 4 before adding it to the base; (3) keep one operation per instruction. In the 2026 midterm Q1(a) the array base is in register 9 and you must modify the *third* element (`index 2`, byte offset 8) by adding register 12:
  `lw $t0, 8($9)` · `add $t0, $t0, $12` · `sw $t0, 8($9)` (with a temporary such as `$8`/`$t0`). The follow-up about multicore versus multiprocess ties into the synchronization ideas of §2.11.
]

== 2.4 Signed and Unsigned Numbers

Computers store numbers as patterns of bits. We number the bits of a 32-bit word from 0 (rightmost, the *least significant bit*) to 31 (leftmost, the *most significant bit*). A 32-bit word offers $2^32$ distinct patterns, so the natural *unsigned* interpretation assigns them the values 0 through $2^32 - 1$ (4,294,967,295), with bit `i` contributing $x_i times 2^i$. Unsigned numbers fit addresses and counts, which are never negative.

Real programs also need negative values. The naive fix — a separate sign bit, called *sign and magnitude* — has three problems: it is unclear where the sign bit belongs, addition needs an extra step to compute the sign, and there are two zeros (`+0` and `-0`). The representation every modern computer uses instead is *two's complement*.

#definition(title: "Two's complement")[
  In *two's complement*, a positive number has leading 0s and a negative number has leading 1s. Bit 31 is therefore the *sign bit*: 0 means non-negative, 1 means negative. The value of a 32-bit pattern is
  $ -x_31 dot 2^31 + x_30 dot 2^30 + dots.c + x_1 dot 2^1 + x_0 dot 2^0. $
  The range is $-2^31$ (`-2,147,483,648`) to $2^31 - 1$ (`2,147,483,647`). Negating a number means *invert every bit and add 1*: because $x + overline(x) = 2^32 - 1$, adding one gives $overline(x) + 1 = 2^32 - x = -x$ in 32-bit arithmetic.
]

#data-table(
  columns: (1.1fr, 1.15fr, 1.35fr, 0.85fr),
  header: ("Representation (32 bits)", "Range", "Zero(s)", "Sign test"),
  rows: (
    ("Unsigned", [0 to $2^32 - 1$ (4,294,967,295)], "One zero", "No sign bit"),
    ("Sign and magnitude", [$( -(2^31 - 1) )$ to $2^31 - 1$], "Two zeros (+0, -0)", "Bit 31"),
    ("One's complement", [$( -(2^31 - 1) )$ to $2^31 - 1$], "Two zeros (00…0, 11…1)", "Bit 31"),
    ("Two's complement", [$-2^31$ to $2^31 - 1$], "One zero", "Bit 31"),
  ),
)

A fourth scheme, *biased notation*, adds a fixed bias to every value so that all stored patterns are non-negative; its main use is floating-point exponents (Chapter 3), not integer arithmetic.

Two's complement has one asymmetry: the bit pattern `1000 … 0000` represents $-2^31$, which has no positive counterpart. Every other bit pattern in the 32-bit circle has a matching positive and negative value. This does not cause trouble in practice, and it is far simpler for hardware than sign and magnitude. The sign bit also tells the hardware instantly whether a value is negative; overflow happens when the sign of the result is wrong (the leftmost retained bit disagrees with the infinite string of sign bits the number should have).

When a narrower value is placed into a 32-bit register, its sign must be preserved. *Sign extension* copies the most significant bit of the narrow value into all the new higher-order bits; positive numbers are filled with 0s, negative numbers with 1s. This is why the 16-bit immediate fields of `lw`, `sw`, `addi`, `beq` and `slti` can represent negative constants such as `-2` as well as positive ones. Loads follow the same rule: `lb` (load byte) sign-extends the byte, while `lbu` (load byte unsigned) fills the upper 24 bits with 0s.

#example(title: "Two's complement conversions and sign extension")[
  *(a) Binary to decimal.* What is `1111 1111 1111 1111 1111 1111 1111 1100` in two's complement? Invert the bits: `0000 … 0011` = 3. Add 1: 4. The original pattern is therefore `-4`.

  *(b) Negative decimal to binary.* Represent `-13` in 32 bits. Write `+13` = `0000 0000 0000 0000 0000 0000 0000 1101`, invert to `1111 1111 1111 1111 1111 1111 1111 0010`, then add 1:

  ```
    1111 1111 1111 1111 1111 1111 1111 0010
  +                                      1
  = 1111 1111 1111 1111 1111 1111 1111 0011   = -13 = 0xFFFFFFF3
  ```

  *(c) Sign extension.* The 16-bit pattern `1111 1111 1111 1110` has value `-2`. Its sign bit is 1, so fill the upper 16 bits with ones: `1111 1111 1111 1111 1111 1111 1111 1110` = `0xFFFFFFFE` = `-2`. The 16-bit pattern `0000 0000 0000 0010` has sign bit 0, so it becomes `0x00000002` = `+2`.

  *(d) Same bits, different value.* `0xFFFFFFFF` is `-1` as a signed two's complement number and `4,294,967,295` as an unsigned number. The bits are identical; only the interpretation differs. This is exactly the issue behind signed (`slt`) versus unsigned (`sltu`) comparison in §2.7.
]

#pitfall[
  Sign extension fills with the *sign bit*, not with zeros — zero extension is only for unsigned values and for `andi`/`ori` immediates. Also remember that a 16-bit immediate can hold `-32,768` to `+32,767`; a positive constant above 32,767 does not fit and needs `lui` + `ori` (§2.10).
]

#keypoint[
  For an $n$-bit two's complement number, negate by *invert + 1*, widen by *sign extension*, and detect negative by *bit $n-1$*. These three operations are used constantly in the datapath (Chapter 4) and in branch-offset arithmetic (§2.10).
]

== 2.5 Representing Instructions in the Computer

Instructions are kept in the computer as patterns of high and low signals — numbers. Each piece of an instruction (each *field*) is itself a number, and placing the fields side by side forms the instruction. The numeric version of instructions is called *machine language*, and a sequence of such instructions is *machine code*; assembly language is the human-readable symbolic form. Because each instruction is exactly 32 bits long — the same size as a data word — the same regularity that simplified arithmetic also simplifies fetching and decoding. To avoid writing long binary strings, MIPS programmers use hexadecimal: one hex digit stands for four bits, so eight hex digits represent one 32-bit instruction.

#definition(title: "Instruction format")[
  The layout of an instruction — how its 32 bits are divided into named *fields* — is called the *instruction format*. Every MIPS instruction is 32 bits long, but there are three formats: *R-format* for register-register operations, *I-format* for immediates, loads, stores and branches, and *J-format* for jumps.
]

=== Register numbers and the R-format

Registers are referred to by number inside an instruction, so the assembler must map names to numbers. The complete MIPS register map is worth memorizing for encoding questions:

#data-table(
  columns: (1fr, auto, 1fr, auto),
  header: ("Register name", "Number", "Register name", "Number"),
  rows: (
    ("$zero", "0", "$s0–$s7", "16–23"),
    ("$at (reserved for assembler)", "1", "$t8–$t9", "24–25"),
    ("$v0–$v1 (value/return)", "2–3", "$k0–$k1 (kernel)", "26–27"),
    ("$a0–$a3 (arguments)", "4–7", "$gp (global pointer)", "28"),
    ("$t0–$t7 (temporaries)", "8–15", "$sp (stack pointer)", "29"),
    ("", "", "$fp (frame pointer)", "30"),
    ("", "", "$ra (return address)", "31"),
  ),
)

The R-format divides the word into six fields:

- `op` (6 bits): the basic operation, traditionally called the *opcode*. For every R-format instruction it is `000000`.
- `rs` (5 bits): the first source register.
- `rt` (5 bits): the second source register.
- `rd` (5 bits): the destination register that receives the result.
- `shamt` (5 bits): the shift amount, used only by shift instructions; it is 0 otherwise.
- `funct` (6 bits): the function code that selects the exact operation when `op = 000000`.

For example, the instruction `add $t0, $s1, $s2` uses `$s1` = 17, `$s2` = 18, and `$t0` = 8, so its fields are:

#data-table(
  columns: (auto, 1fr, 1fr, 1fr, 1fr, 1fr, 1fr),
  header: ("add $t0, $s1, $s2", "op (6)", "rs (5)", "rt (5)", "rd (5)", "shamt (5)", "funct (6)"),
  rows: (
    ("Decimal", "0", "17", "18", "8", "0", "32"),
    ("Binary", "000000", "10001", "10010", "01000", "00000", "100000"),
  ),
)

The first field (0) and last field (32) together tell the hardware this is an `add`; the three middle fields name the two sources and the destination. The fifth field is unused and set to 0. `sub` has the same `op` (0) and `funct` 34; `and` has 36 and `or` has 37.

=== I-format and the compromise on formats

The R-format cannot handle a load such as `lw $t0, 32($s3)`: the instruction must name two registers *and* a 16-bit constant, which will not fit in the 5-bit fields left over. If a load's offset were limited to 5 bits (0–31), it could address only 32 bytes, far too little for selecting array elements. This is the conflict between keeping all instructions the same length and keeping a single instruction format, and it leads to the third design principle: *good design demands good compromises*.

The compromise is to keep every instruction 32 bits long while allowing a second format, the *I-format*: `op` (6), `rs` (5), `rt` (5), and a 16-bit *address/immediate* field. For immediate and data transfer instructions, the 16-bit field holds a constant or offset. The first 16 bits have the same sizes and names as in R-format, which keeps decoding simple; the 16-bit field is exactly the size of the R-format's last three fields combined. The opcode values distinguish the formats. For `lw`, `rs` is the base register and `rt` is the destination register (the meaning of `rt` is "the other register": source for arithmetic, destination for loads, source for stores and branches).

#diagram(caption: [The three MIPS instruction formats. Every instruction is 32 bits. R-format divides the low 16 bits into `rd`, `shamt` and `funct`; I-format uses those same 16 bits as one address/immediate field; J-format uses 26 bits for a target address. Field widths are shown in bits.])[
  #text(font: "DejaVu Sans", size: 7.6pt, weight: "bold", fill: g-accent)[R-format — register-register operations (`add`, `sub`, `and`, `or`, `slt`, `sll`, `srl`)]
  #v(2pt)
  #field-row((("31–26 · 6", "op", 6), ("25–21 · 5", "rs", 5), ("20–16 · 5", "rt", 5), ("15–11 · 5", "rd", 5), ("10–6 · 5", "shamt", 5), ("5–0 · 6", "funct", 6)))
  #v(7pt)
  #text(font: "DejaVu Sans", size: 7.6pt, weight: "bold", fill: g-accent)[I-format — immediate, load/store and branch (`addi`, `lw`, `sw`, `beq`, `bne`, `slti`)]
  #v(2pt)
  #field-row((("31–26 · 6", "op", 6), ("25–21 · 5", "rs", 5), ("20–16 · 5", "rt", 5), ("15–0 · 16", "address / immediate", 16)))
  #v(7pt)
  #text(font: "DejaVu Sans", size: 7.6pt, weight: "bold", fill: g-accent)[J-format — unconditional jump (`j`, `jal`)]
  #v(2pt)
  #field-row((("31–26 · 6", "op", 6), ("25–0 · 26", "target address", 26)))
  #v(5pt)
  #text(size: 8.4pt)[The first 16 bits of R- and I-format have identical names and widths. The opcode field selects the format: `op = 0` means "look at `funct`" (R-format), while other opcodes identify I- and J-format instructions.]
] <fig-formats>

Figure @fig-formats compares the three layouts. Read left to right, the first 16 bits of R- and I-format line up field for field, and the only difference is how the remaining 16 bits are cut up.

#data-table(
  columns: (0.8fr, 1.7fr, 1.5fr, 1.1fr),
  header: ("Format", "Fields (left to right)", "Used by", "Last field meaning"),
  rows: (
    ("R", "op[6] rs[5] rt[5] rd[5] shamt[5] funct[6]", "add, sub, and, or, slt, sll, srl", "funct selects the operation"),
    ("I", "op[6] rs[5] rt[5] imm[16]", "addi, slti, lw, sw, beq, bne, andi, ori, lui", "16-bit signed constant/offset; 16-bit address for branches"),
    ("J", "op[6] target[26]", "j (opcode 2), jal (opcode 3)", "26-bit word address (becomes 28 bits after shift)"),
  ),
)

=== Reference encoding table

Every instruction is identified by its opcode and (for R-format) its function code. Learn the common ones by heart; they are the first thing you write when splitting fields.

#data-table(
  columns: (0.9fr, 0.55fr, 0.55fr, 0.65fr, 2.35fr),
  header: ("Instruction", "Format", "op (dec)", "funct (dec)", "Field roles / meaning"),
  rows: (
    ("add", "R", "0", "32", "rd = rs + rt"),
    ("sub", "R", "0", "34", "rd = rs - rt"),
    ("and", "R", "0", "36", "rd = rs AND rt"),
    ("or", "R", "0", "37", "rd = rs OR rt"),
    ("slt", "R", "0", "42", "rd = 1 if rs < rt (signed), else 0"),
    ("sltu", "R", "0", "43", "rd = 1 if rs < rt (unsigned), else 0"),
    ("sll", "R", "0", "0", "rd = rt << shamt (rs = 0)"),
    ("srl", "R", "0", "2", "rd = rt >> shamt (rs = 0)"),
    ("addi", "I", "8", "n.a.", "rt = rs + sign-extended immediate"),
    ("slti", "I", "10", "n.a.", "rt = 1 if rs < immediate (signed), else 0"),
    ("sltiu", "I", "11", "n.a.", "rt = 1 if rs < immediate (unsigned), else 0"),
    ("andi", "I", "12", "n.a.", "rt = rs AND zero-extended immediate"),
    ("ori", "I", "13", "n.a.", "rt = rs OR zero-extended immediate"),
    ("lui", "I", "15", "n.a.", "rt = immediate << 16 (upper half loaded)"),
    ("lw", "I", "35", "n.a.", "rt = Memory[rs + sign-extended offset]"),
    ("sw", "I", "43", "n.a.", "Memory[rs + sign-extended offset] = rt"),
    ("beq", "I", "4", "n.a.", "if rs == rt go to PC + 4 + offset*4"),
    ("bne", "I", "5", "n.a.", "if rs != rt go to PC + 4 + offset*4"),
    ("j", "J", "2", "n.a.", "go to {(PC+4)[31:28], target, 00}"),
  ),
)

#example(title: "Encoding `lw $t0, 4($t1)` — the exact field-splitting method")[
  The examination's standard method is: *write the template, fill every field in decimal, then expand each field to its exact binary width.*

  1. *Format:* `lw` is I-format: `op | rs | rt | address`. The base register goes in `rs`, the destination in `rt`.
  2. *Register numbers:* `$t1` = 9 → `rs = 9`; `$t0` = 8 → `rt = 8`.
  3. *Opcode and offset:* `lw` has `op = 35`; offset = 4.
  4. *Decimal fields:* `35 | 9 | 8 | 4` (I-format has no `rd`, `shamt` or `funct`).
  5. *Binary fields, with widths 6 / 5 / 5 / 16:*

  #data-table(
    columns: (auto, 1fr, 1fr, 1fr, 1.4fr),
    header: ("`lw $t0, 4($t1)`", "op (6)", "rs (5)", "rt (5)", "address (16)"),
    rows: (
      ("Decimal", "35", "9", "8", "4"),
      ("Binary", "100011", "01001", "01000", "0000000000000100"),
    ),
  )

  6. *Concatenate and group into hex (optional but useful):*
     `100011 01001 01000 0000000000000100` = `1000 1101 0010 1000 0000 0000 0000 0100` = `0x8D280004`.
]

#example(title: "Encoding an R-format instruction and decoding one")[
  *(a) `add $t0, $s1, $s2` as a full 32-bit pattern.* Fields: `op = 0`, `rs = 17`, `rt = 18`, `rd = 8`, `shamt = 0`, `funct = 32`. Binary:

  ```
  000000 10001 10010 01000 00000 100000
  = 0000 0010 0011 0010 0100 0000 0010 0000
  = 0x02324020
  ```

  *(b) Decoding `0x00AF8020`* (textbook p. 118). First expand to binary, then cut it using the widths 6/5/5/5/5/6:

  ```
  000000 00101 01111 10000 00000 100000
  op=0   rs=5  rt=15  rd=16  shamt=0 funct=32
  ```

  `op = 0` says R-format; `funct = 32` says `add`; register 5 is `$a1`, 15 is `$t7`, and 16 is `$s0`. The instruction is `add $s0, $a1, $t7`.
]

#exam-note[
  *Decimal/binary machine-code questions:* 2009 Q5(b)–(c), 2011 Q2–Q3, 2013 Q4, 2014 Q3, 2016 Q3, and 2026 midterm part 1 Q3. They all use the same split. For the 2013 Q4 instruction `lw $V0, 4($V1)` (the paper prints uppercase; these are the named registers `$v0` = 2 and `$v1` = 3):
  * fields `op | rs | rt | address` = `35 | 3 | 2 | 4`;
  * binary `100011 00011 00010 0000000000000100` = `0x8C620004`.

  The 2011 paper asks for decimal code *showing the fields of each instruction* (Q2) and then binary *without field divisions* (Q3); the safest habit is to draw a field table like the one above for every instruction, then concatenate for the binary answer. Expand pseudoinstructions first (`move $rd, $rs` → `add $rd, $zero, $rs`) and never invent an encoding for a pseudoinstruction.
]

#pitfall[
  Four errors dominate machine-code answers: (1) using register *names* or wrong numbers (`$t0` is 8, not 0); (2) putting a 16-bit offset in the wrong field or writing `rd`/`funct` for an I-format instruction; (3) dropping leading zeros, which changes the field widths; (4) forgetting that `rt` is the *destination* of `lw` but a *source* of `sw`/`beq`/`bne`. Also note that `addi` sign-extends its immediate, while `andi`/`ori` zero-extend.
]

== 2.6 Logical Operations

Computer hardware operates on full words, but programs often need to work on individual bits or small packed fields (flags, characters, bit masks). *Logical operations* manipulate bits within a word and are the tools compilers use to pack and unpack fields.

*Shifts* move every bit of a word left or right and fill the vacated positions with 0s. The MIPS instructions are *shift left logical* (`sll`) and *shift right logical* (`srl`); both use the R-format, with the shift distance held in the 5-bit `shamt` field. Shifting left by $i$ bits multiplies an unsigned bit pattern by $2^i$ (just as shifting a decimal number by $i$ digits multiplies by $10^i$): the value 9 (`…1001`) shifted left by 4 becomes `…1001 0000` = 144 = $9 times 16$. Shifts are therefore the standard cheap way to multiply or divide by powers of two, and `sll` by 2 is how MIPS multiplies an array index by 4.

*AND*, *OR*, and *NOR* are bit-by-bit operations: AND leaves a 1 only where *both* operands have a 1; OR leaves a 1 where *either* operand has a 1; NOR (NOT OR) leaves a 1 only where both operands are 0. An AND with a chosen bit pattern called a *mask* forces selected bits to 0 (conceals them) and passes the rest through unchanged; OR with a mask forces selected bits to 1 and is used to insert a field into a word of zeros. MIPS implements NOT as `nor` with `$zero` as one operand, since `nor A, 0` = NOT(A). There is no immediate NOR because its main use is inverting a single register.

#data-table(
  columns: (1.2fr, 0.7fr, 0.8fr, 1.5fr, 1.3fr),
  header: ("Operation", "C operator", "Java operator", "MIPS instruction", "How to read it"),
  rows: (
    ("Shift left", "<<", "<<", "sll", "rd = rt << shamt"),
    ("Shift right", ">>", ">>>", "srl", "rd = rt >> shamt"),
    ("Bit-by-bit AND", "&", "&", "and, andi", "1 only if both bits are 1"),
    ("Bit-by-bit OR", "|", "|", "or, ori", "1 if either bit is 1"),
    ("Bit-by-bit NOT", "~", "~", "nor (with $zero)", "invert every bit"),
  ),
)

The immediate forms `andi` and `ori` put 0s into the upper 16 bits of the word (zero extension), unlike `addi`, which sign-extends its immediate. This distinction matters when you use logical operations on values with bit 15 set.

#example(title: "Logical operations worked on bit patterns")[
  Let `$t1 = 0000 0000 0000 0000 0011 1100 0000 0000` (`0x00003C00`) and `$t2 = 0000 0000 0000 0000 0000 1101 1100 0000` (`0x00000DC0`). Then:

  ```
  and $t0, $t1, $t2   # $t0 = 0000 ... 0000 1100 0000 0000 = 0x00000C00
  or  $t0, $t1, $t2   # $t0 = 0000 ... 0011 1101 1100 0000 = 0x00003DC0
  nor $t0, $t1, $t3   # with $t3 = 0: $t0 = ~($t1) = 1111 ... 1100 0011 1111 1111 = 0xFFFFC3FF
  ```

  Encoding `sll $t2, $s0, 4` (3 operands plus the shift amount): `op = 0`, `rs = 0` (unused), `rt = 16` (`$s0`), `rd = 10` (`$t2`), `shamt = 4`, `funct = 0`. In decimal fields: `0 | 0 | 16 | 10 | 4 | 0`. Notice that for shifts `rt` is the *source* and `rd` is the *destination*, the reverse of the intuition some students carry over from `add`.
]

#pitfall[
  `sll`/`srl` are R-format instructions whose `op` is 0 and whose `funct` is 0/2; the shift distance is in `shamt`, not in the immediate field. Do not confuse `sll` (funct 0) with `add` (op 0, funct 32) when splitting fields.
]

== 2.7 Instructions for Making Decisions

What separates a computer from a calculator is its ability to make decisions: execute one instruction sequence or another depending on data. MIPS provides two *conditional branch* instructions, each testing two registers and naming a label:

- `beq register1, register2, L1` — *branch if equal*: go to `L1` if the two register values are equal.
- `bne register1, register2, L1` — *branch if not equal*: go to `L1` if they differ.

An unconditional branch is called a *jump*, written `j Exit`. Together these are enough to compile every `if`, `while`, and `for` statement.

=== Compiling if-then-else

A compiler usually tests the *opposite* of the C condition and branches over the `then` part. In the following example, `f`, `g`, `h`, `i`, `j` are in `$s0`–`$s4`:

```c
if (i == j) f = g + h; else f = g - h;
```

```
      bne  $s3, $s4, Else      # if i != j, go to Else
      add  $s0, $s1, $s2       # f = g + h (then part)
      j    Exit                # skip the else part
Else: sub  $s0, $s1, $s2       # f = g - h (else part)
Exit:
```

If the test used `beq` to jump to the then part, an extra jump would be needed after it; reversing the condition saves one instruction on the fall-through path. Labels such as `Else` and `Exit` are resolved by the assembler, not the programmer.

=== Loops and comparisons

A `while` loop repeats a test and body. The textbook example `while (save[i] == k) i += 1;` with `i` in `$s3`, `k` in `$s5`, and the base of `save` in `$s6` compiles as:

```
Loop: sll  $t1, $s3, 2        # $t1 = i * 4 (byte offset)
      add  $t1, $t1, $s6      # $t1 = &save[i]
      lw   $t0, 0($t1)        # $t0 = save[i]
      bne  $t0, $s5, Exit     # leave loop if save[i] != k
      addi $s3, $s3, 1        # i = i + 1
      j    Loop               # repeat the test
Exit:
```

A sequence of instructions without branches, except possibly at the end, and without branch targets, except possibly at the beginning, is called a *basic block*. The loop body (`addi` plus the branch) is a basic block; compilers break programs into basic blocks as an early step in optimization.

To test ordering (`<`, `<=`, `>`, `>=`), MIPS compares two registers and records the Boolean result in a third register with *set on less than*:

```
slt  $t0, $s3, $s4     # $t0 = 1 if $s3 < $s4 (signed), else 0
slti $t0, $s2, 10      # $t0 = 1 if $s2 < 10 (signed constant), else 0
```

The comparison is then turned into a branch with `beq`/`bne` against `$zero` (for example, `bne $t0, $zero, L1` branches if `$t0 != 0`). There is no hardware *branch on less than* in MIPS because comparing and branching in one instruction would lengthen the clock cycle or take extra cycles; two simple instructions are faster in practice.

#diagram(caption: [Control flow of the exam loop `for (i = 0; i < n; i++) z[i] = z[i + 1];`. The test sits at the top (`Loop`), the branch leaves to `Exit` when the condition is false, and the unconditional jump at the bottom is the back edge that repeats the loop.])[
  #flow-box[Initialise: `move $s0, $zero` — i = 0]
  #down-arrow("enter test")
  #flow-box(fill: g-accent-soft)[
    *Test — label `Loop`:* `slt $t0, $s0, $s1` sets `$t0 = 1` if `i < n` \
    `beq $t0, $zero, Exit` — if `$t0 = 0`, leave the loop
  ]
  #down-arrow("fall through only when i < n (t0 = 1)")
  #flow-box[
    *Body:* `sll $t1, $s0, 2` → `$t1 = i*4` \
    `add $t1, $s2, $t1` → `$t1 = &z[i]` \
    `lw $t2, 4($t1)` → `$t2 = z[i+1]` \
    `sw $t2, 0($t1)` → `z[i] = z[i+1]`
  ]
  #down-arrow("update")
  #flow-box[*Update:* `addi $s0, $s0, 1` — i++]
  #down-arrow("fall through")
  #flow-box(fill: g-warm, stroke-color: g-rust)[*Back edge:* `j Loop` — jump unconditionally to the test (↺)]
  #v(2pt)
  #text(size: 8pt, fill: g-muted)[Branch outcome: condition true (`$t0 = 1`) → fall through into the body; condition false (`$t0 = 0`) → `beq` transfers control to `Exit`, the first instruction after the loop.]
] <fig-loop>

Figure @fig-loop shows the structure shared by every compiled loop: initialisation, a test at the top, a body, an update, and a back edge. The `while` loop above follows the same shape with the test first and `j Loop` at the end.

#example(title: "Exam-style translation: `for (i = 0; i < n; i++) z[i] = z[i + 1];`")[
  *Register map:* `i` → `$s0`, `n` → `$s1`, base address of `z` → `$s2`; `$t0`–`$t2` are temporaries.

  ```
          move $s0, $zero        # i = 0
  Loop:   slt  $t0, $s0, $s1     # $t0 = 1 if i < n, else 0
          beq  $t0, $zero, Exit  # if i >= n, leave the loop
          sll  $t1, $s0, 2       # $t1 = i * 4 (byte offset)
          add  $t1, $s2, $t1     # $t1 = address of z[i]
          lw   $t2, 4($t1)       # $t2 = z[i + 1] (next word = +4 bytes)
          sw   $t2, 0($t1)       # z[i] = z[i + 1]
          addi $s0, $s0, 1       # i = i + 1
          j    Loop              # repeat test
  Exit:
  ```

  Why each piece exists: the loop condition `i < n` cannot be a single `beq`/`bne`, so `slt` produces a 0/1 flag and `beq` tests it against `$zero`; `sll` scales the index from words to bytes; the read of `z[i+1]` is at offset 4 from `&z[i]`; and the `j` closes the loop. Note that `move` is a pseudoinstruction; to encode this loop you must first expand `move $s0, $zero` into `add $s0, $zero, $zero` (R-format, `op = 0`, `rs = 0`, `rt = 0`, `rd = 16`, `shamt = 0`, `funct = 32`).
]

=== Signed versus unsigned comparison and bounds checks

MIPS provides two versions of set-on-less-than: `slt`/`slti` treat operands as signed two's complement numbers, while `sltu`/`sltiu` treat them as unsigned. Consider `$s0 = 1111 … 1111` and `$s1 = 0000 … 0001`: as signed values `$s0` is -1 and `$s1` is 1, so `slt $t0, $s0, $s1` sets `$t0 = 1`; as unsigned values `$s0` is 4,294,967,295 and `$s1` is 1, so `sltu $t1, $s0, $s1` sets `$t1 = 0`.

This dual meaning gives a neat bounds check. A negative signed index such as -1 looks like a very large unsigned number (`0xFFFFFFFF`). Thus one unsigned comparison tests both `x < 0` and `x >= length`: `sltu $t0, $s1, $t2` sets `$t0 = 0` if `$s1` is negative or at least `$t2`; `beq $t0, $zero, IndexOutOfBounds` then branches on either failure.

The C comparisons `blt`, `bgt`, `ble`, `bge` are *pseudoinstructions*: the assembler expands each into a `slt`/`sltu` followed by a branch, or an immediate form. A `switch` statement can be compiled either as a chain of `if-then-else` tests or, when the cases are dense, as a *jump address table*: an array of code addresses indexed by the case value. MIPS jumps to the selected address from a register with `jr` (jump register), a single R-format instruction.

#pitfall[
  Three loop-translation mistakes cost marks: (1) forgetting to reverse the condition at the top (writing `beq` to exit when the loop should continue); (2) omitting the back edge (`j Loop`) or placing the label on the wrong instruction; (3) forgetting to scale the index by 4 or to add the base register. Also check the loop's zero-trip behaviour: a top-tested loop must be able to skip the body entirely when `n = 0`.
]

#exam-note[
  *Translating C loops into MIPS* is the single most repeated exam task: 2011 Q1 (`for` loop over `z`), 2016 Q3 (translate a locality program), 2017 Q2(a) (`increment1`/`increment2`), and 2026 midterm part 1 Q1. Use the four-part template — initialise, test with `slt` + `beq`, body with scaled addresses, update + `j` back — and state the register allocation. In 2014 Q2 the paper also asks for procedures with calls; the calling convention belongs to §2.8 (outside this course's scope) and is not derived here.
]

== 2.10 MIPS Addressing for 32-Bit Immediates and Addresses

Section 2.5 showed that a 16-bit immediate cannot hold every constant or address, and that branches and jumps need a way to name a target without spending 32 bits on it. This section completes the encoding story: 32-bit constants, PC-relative branches, pseudodirect jumps, and the five *addressing modes* of MIPS.

=== Loading 32-bit constants: lui

Most constants fit in 16 bits, but sometimes a program needs a full 32-bit value such as a memory address or a bit mask. MIPS provides *load upper immediate* (`lui`, opcode 15 = `001111`): it copies its 16-bit immediate into bits 31–16 of the destination register and fills bits 15–0 with zeros. A second instruction fills the lower half. Because `ori` zero-extends its immediate, `lui` followed by `ori` builds any 32-bit value without disturbing the upper half.

#example(title: "Loading the 32-bit constant 0x003D0900 into $s0")[
  Split the constant into its two halves: the upper 16 bits are `0x003D` = 61, the lower 16 bits are `0x0900` = 2304.

  ```
  lui $s0, 61           # $s0 = 0x003D0000
  ori $s0, $s0, 2304    # $s0 = 0x003D0900
  ```

  Fields for `lui $s0, 61`: I-format with `rs = 0` (`$zero`, unused), `rt = 16` (`$s0`), immediate 61 = `0x003D`:

  ```
  001111 00000 10000 0000 0000 0011 1101  = 0x3C10003D
  ```

  Fields for `ori $s0, $s0, 2304`: op 13, `rs = 16`, `rt = 16`, immediate `0x0900`:

  ```
  001101 10000 10000 0000 1001 0000 0000  = 0x36100900
  ```

  For comparison, the textbook's `lui $t0, 255` is `001111 00000 01000 0000 0000 1111 1111` = `0x3C0800FF`. If a programmer writes a 32-bit constant directly, the assembler may construct it using the reserved register `$at` (register 1, the *assembler temporary*) as the scratch register.
]

=== Branch addressing: PC-relative

Conditional branches use I-format. `beq` and `bne` need two registers plus a destination, so the destination is stored as an offset from the program counter. By the time the branch executes, the PC has already been incremented by 4 to point to the *next* instruction; the 16-bit signed field counts *words* from that next instruction:

$ "target address" = ("PC" + 4) + "offset" times 4 $

where `PC` is the address of the branch instruction. This is called *PC-relative addressing*, and every MIPS conditional branch uses it. Counting in words stretches the reach of the field: a signed 16-bit offset covers $-2^15$ to $2^15 - 1$ words, about ±128 KB of code, which is far more than most loops and `if` statements need (about half of all branches in SPEC programs jump within a few instructions).

#example(title: "Encoding the textbook while-loop: branch offset and jump target")[
  The `while (save[i] == k) i += 1;` loop from §2.7, placed starting at byte address 80000, assembles to the following six instructions. The field columns give the decimal values in the order required by each format.

  #data-table(
    columns: (0.62fr, 1.6fr, 1.55fr, 0.95fr),
    header: ("Address", "Instruction", "Decimal fields", "32-bit hex"),
    rows: (
      ("80000", "sll $t1, $s3, 2", "0 | 0 | 19 | 9 | 2 | 0 (R)", "0x00134880"),
      ("80004", "add $t1, $t1, $s6", "0 | 9 | 22 | 9 | 0 | 32 (R)", "0x01364820"),
      ("80008", "lw $t0, 0($t1)", "35 | 9 | 8 | 0 (I)", "0x8D280000"),
      ("80012", "bne $t0, $s5, Exit", "5 | 8 | 21 | 2 (I)", "0x15150002"),
      ("80016", "addi $s3, $s3, 1", "8 | 19 | 19 | 1 (I)", "0x22730001"),
      ("80020", "j Loop", "2 | 20000 (J)", "0x08004E20"),
    ),
  )

  *Branch offset (80012).* The instruction after `bne` is at 80016. The label `Exit` is the next instruction, at 80024. The offset is

  `(80024 - 80016) / 4 = 8 / 4 = 2` words, so the 16-bit field is `0000 0000 0000 0010`.

  So `bne` encodes as `000101 01000 10101 0000000000000010` = `0x15150002`. Notice the offset is relative to 80016, not to the branch's own address 80012.

  *Jump target (80020).* The label `Loop` is at byte address 80000. The 26-bit J-format field stores a word address:

  `80000 / 4 = 20000` = `0x004E20`, so the 26-bit field is `00000000000100111000100000`.

  The opcode of `j` is 2 (`000010`), so `j Loop` = `000010 00000000000100111000100000` = `0x08004E20`. To recover the byte address, concatenate the upper 4 bits of `PC + 4` (here `0000`), the 26-bit field, and two zero bits: `0000` + `00000000000100111000100000` + `00` = `0x00013880` = 80,000.
]

=== Jump addressing: pseudodirect

Unconditional jumps use J-format: a 6-bit opcode (`j` = 2, `jal` = 3) and a 26-bit *address* field. Because every instruction is word-aligned, the low two bits of a code address are always `00`; the J-format does not store them, so its 26-bit word address actually spans 28 bits of byte address. The top 4 bits of the 32-bit target are taken from `PC + 4`:

$ "target" = "upper 4 bits of" ("PC" + 4) quad "concatenated with" quad "field" times 4. $

This is called *pseudodirect addressing*. It means a `j` can reach only within the current 256 MB region (the one defined by the top 4 bits of the PC); the loader and linker must avoid placing a program across such a boundary, otherwise the assembler/loader replaces the jump with a sequence that loads the full address into a register. (The textbook elaborates on this on p. 114.)

=== Branching far away

A conditional branch can reach only about ±128 KB. When a `beq` or `bne` target is farther than the 16-bit word offset can express, the assembler rewrites

```
beq $s0, $s1, L1
```

by inverting the condition and inserting an unconditional jump that has plenty of range:

```
bne  $s0, $s1, L2
j    L1
L2:
```

If `$s0 == $s1`, the branch is not taken, control falls through to `j L1` and reaches the distant label. If the registers differ, `bne` jumps over the `j` to `L2`, and the original fall-through path continues. The hardware only ever executes real instructions; the expansion is a software convenience supplied by the assembler.

=== The five addressing modes

Every MIPS operand is located in one of five ways. The textbook's Figure 2.18 shows all five; the table below summarizes them.

#data-table(
  columns: (1.05fr, 1.6fr, 2.1fr),
  header: ("Mode", "Example instruction", "Where the operand comes from"),
  rows: (
    ("1. Immediate", "addi $t0, $t1, 4", "The 16-bit field inside the instruction itself (sign-extended)"),
    ("2. Register", "add $t0, $t1, $t2", "A register named by a 5-bit field"),
    ("3. Base / displacement", "lw $t0, 32($s3)", "Memory at address (base register + 16-bit signed offset)"),
    ("4. PC-relative", "beq $t0, $t1, L", "Instruction address = (PC + 4) + offset × 4"),
    ("5. Pseudodirect", "j Loop", "Instruction address = upper(PC + 4) || field × 4"),
  ),
)

One instruction can use more than one mode: `addi` uses immediate addressing for one source and register addressing for the other; `lw` uses base addressing (register base plus displacement). The example in §2.5 that decoded `0x00AF8020` is the reverse process: hex → binary → examine `op` (bits 31–26) → 0 means R-format → split 6/5/5/5/5/6 → map register numbers to names → `add $s0, $a1, $t7`.

#exam-note[
  *2017 Q1(a)–(b)* asks why a shift-left-2 sits between the sign-extended 32-bit branch offset and the adder connected to the PC, whether the component is necessary, and what alternative exists. The answer is the word-versus-byte distinction: the 16-bit field of `beq`/`bne` stores a *word* offset because instructions are word-aligned, while the PC and its adder work in *byte* addresses, so shifting left by 2 multiplies the offset by 4 and converts words to bytes. Without it the processor would branch to the wrong place. The component is not strictly necessary: an architecture could store byte offsets directly, but then the always-zero low two bits would be wasted and the field would need two extra bits (or the reach would shrink by a factor of four) to preserve the same range.
]

#pitfall[
  In branch and jump questions, always compute the offset from the *next* instruction (`PC + 4`), not from the branch itself, and divide by 4 for branches. For `j`, divide the target byte address by 4 to get the 26-bit field. Do not confuse `lui` (opcode 15) with `ori` (opcode 13): `lui` puts its immediate in the upper half and clears the lower half, while `ori` inserts the lower 16 bits.
]

== 2.11 Parallelism and Instructions: Synchronization

Multicore processors run several instruction streams at once, and cooperating programs (threads or processes) often share memory. When two threads access the same memory location and at least one of them writes, without coordination, the result can depend on the exact timing of the two streams. This is a *data race*. The programmer needs *synchronization* to guarantee *mutual exclusion*: only one processor may read-modify-write the shared location at a time.

The hardware provides an *atomic* read-modify-write primitive — one that cannot be interrupted or interleaved with another processor's access. MIPS builds this from a pair of instructions:

- `ll` (*load linked*) loads a word from memory into a register and remembers the address for the link.
- `sc` (*store conditional*) stores a register into that address *only if* the location has not been written since the `ll`. It writes 1 into the register named as its store-data operand if the store succeeds, and 0 if it fails.

The textbook's atomic exchange of the value 1 with the memory word addressed by `$s1` is:

```
again: addi $t0, $zero, 1     # value to store (reloaded each try)
       ll   $t1, 0($s1)       # load linked: $t1 = memory[$s1]
       sc   $t0, 0($s1)       # store conditional: memory[$s1] = 1
       beq  $t0, $zero, again # $t0 = 1 on success, 0 on failure
       add  $s4, $zero, $t1   # $s4 = old value from memory
```

If any other processor writes the location — or the processor is switched out — between `ll` and `sc`, the `sc` fails: it leaves memory unchanged and returns 0, so `beq` jumps back and the sequence retries. When it succeeds, `$s4` holds the old value and memory holds 1, with no possibility that another processor observed an intermediate state. This mechanism works for multicore systems and for multiple processes on a single processor; in the single-processor case the `sc` also fails on a context switch, which is what prevents interference from another process. The load-linked/store-conditional pair can also implement other primitives such as atomic compare-and-swap or fetch-and-increment.

Two practical rules from the textbook: keep the interval between `ll` and `sc` short, and put only register-register instructions between them (a memory instruction in that window risks repeated page faults and even deadlock). 

#exam-note[
  The 2026 midterm part 1 Q1(b) asks whether the array-modification code changes if the machine is *not* multicore but the program is *multi-process*. The array update instructions themselves do not change: a single core still executes one instruction at a time. What changes is the reason for synchronization — on multiple cores two threads truly run at once, so a shared read-modify-write needs an atomic primitive (`ll`/`sc`) or a lock; on one core, interleaved processes still need protection for shared data (a `sc` fails on a context switch), while private arrays need no atomic instructions.
]

== 2.12 Translating and Starting a Program

A C program on disk is only a text file until several software tools transform it into a running process. The textbook describes four logical steps — *compiler*, *assembler*, *linker*, *loader* — shown in Figure @fig-pipeline. Real systems sometimes combine or skip steps (some compilers emit object files directly, and "linking loaders" merge the last two steps), but the four-step model explains where each piece of a program's final memory image comes from.

#diagram(caption: [The C translation hierarchy. The compiler turns C source into assembly (`.s`), the assembler turns assembly into an object file (`.o`), the linker combines object files and library routines into an executable, and the loader places the executable in memory and starts it.])[
  #grid(
    columns: (1fr, auto, 1fr, auto, 1fr, auto, 1fr),
    align: horizon,
    column-gutter: 3pt,
    [
      #tool-chip("Compiler", "C source → assembly")
      #v(3pt)
      #artifact[`prog.c` → `prog.s`]
    ],
    [#align(center)[#text(size: 12pt, fill: g-muted)[→]]],
    [
      #tool-chip("Assembler", "assembly → machine code")
      #v(3pt)
      #artifact[`prog.o` object file]
    ],
    [#align(center)[#text(size: 12pt, fill: g-muted)[→]]],
    [
      #tool-chip("Linker", "join object files + libraries")
      #v(3pt)
      #artifact[`a.out` executable]
    ],
    [#align(center)[#text(size: 12pt, fill: g-muted)[→]]],
    [
      #tool-chip("Loader", "place in memory and start")
      #v(3pt)
      #artifact[program in memory]
    ],
  )
  #v(4pt)
  #text(size: 8pt, fill: g-muted)[The input to each stage is the artifact produced by the stage before it. The loader is part of the operating system and runs when you launch the executable.]
] <fig-pipeline>

=== Compiler

The compiler translates each C statement into a sequence of assembly-language instructions for the target architecture, just as in §2.2–§2.7: it allocates registers to variables, turns expressions into arithmetic instructions, and turns control flow into branches and labels. Its output is still symbolic (register names, labels, pseudoinstructions).

=== Assembler

The assembler translates assembly language into machine language. It converts mnemonics and register names into their numeric encodings, resolves labels into addresses (building a *symbol table* that lists labels and their addresses), and handles *pseudoinstructions* — assembly conveniences that the hardware does not implement. The textbook's examples of pseudoinstruction expansion are summarized below.

#data-table(
  columns: (1.35fr, 1.65fr, 1.75fr),
  header: ("Pseudoinstruction", "Real instruction(s) emitted", "Why"),
  rows: (
    ("move $t0, $t1", "add $t0, $zero, $t1", "Copy via the hard-wired zero register"),
    ("blt $s0, $s1, L", "slt $at, $s0, $s1 / bne $at, $zero, L", "Assembler temporary $at holds the comparison bit; bgt/ble/bge work the same way"),
    ("beq with far label", "bne rs, rt, L2 / j L1 / L2:", "Invert the condition and jump; extends branch range"),
    ("li $s0, 0x003D0900", "lui $s0, 61 / ori $s0, $s0, 2304", "Build a 32-bit constant in two halves"),
  ),
)

The assembler's output is an *object file*, whose six pieces the textbook lists: the *object file header* (sizes and positions of the other pieces), the *text segment* (machine code), the *static data segment* (data placed at fixed locations in the object), the *relocation information* (instructions whose addresses depend on where the module is loaded), the *symbol table* (remaining labels), and *debugging information*. Because the assembler does not yet know where the module will live in memory, addresses of external labels and data remain to be fixed by the linker.

=== Linker

The *linker* combines several object files and library routines into one executable. It performs three tasks:

+ *Place the modules* in memory according to the target machine's conventions (for MIPS, text typically starts at `0x00400000` and static data at `0x10000000`).
+ *Determine the addresses* of every data item and every instruction label after placement.
+ *Patch all references* — branch offsets, jump fields, and data addresses — using the relocation information and symbol table.

#example(title: "Linking two modules: placement and patching")[
  Suppose procedure A (text size `0x100` bytes, data size `0x20` bytes) and procedure B are linked. The text segment starts at `0x00400000` and the static data segment at `0x10000000`, so:

  - A's text is at `0x00400000`; B's text starts at `0x00400000 + 0x100` = `0x00400100`.
  - A's data is at `0x10000000`; B's data starts at `0x10000000 + 0x20` = `0x10000020`.
  - The global pointer `$gp` is initialized to `0x10008000` (32 KB past the start of data), so data words are reached with signed 16-bit offsets relative to `$gp`: `lw $a0, 0x8000($gp)` addresses `0x10008000 + (-0x8000)` = `0x10000000`, and `sw $a1, 0x8020($gp)` addresses `0x10000020`. (The 16-bit offset `0x8000` is negative as a signed number; that is why `$gp` sits at the middle of the 64 KB global window.)

  A `jal` to B at address `0x00400100` uses J-format and therefore stores the word address in its 26-bit field: `0x00400100 / 4` = `0x00100040`. The `jal` instruction at `0x00400004` is patched from `jal 0` to `jal 0x00400100`, encoded as opcode 3 followed by `0x00100040`.
]

=== Loader

The *loader* is the operating-system program that turns the executable on disk into a running process. On UNIX-like systems it: (1) reads the executable header to learn the text and data sizes; (2) creates an address space; (3) copies instructions and data into memory; (4) copies parameters onto the stack; (5) initializes registers and sets `$sp` to the first free stack location; and (6) jumps to a start-up routine that calls `main` and, when `main` returns, exits with a system call.

=== Dynamically linked libraries and Java

The traditional *statically linked* approach copies library routines into the executable before the program runs. It is fast to call, but the library version is frozen into the file and every routine the program might call is loaded even if it never executes. *Dynamically linked libraries* (DLLs) delay linking until run time. The first DLL design still linked every routine that might be called; *lazy procedure linkage* links a routine only on its first call, using an extra level of indirection (a dummy entry with an indirect jump). The first call is slower because it runs the dynamic linker, but later calls go directly, so DLLs save space and allow library updates without re-linking.

Java compiles to *Java bytecode*, a compact intermediate instruction set, which a *Java Virtual Machine* (JVM) interprets at run time. This gives portability but costs roughly a factor of 10 in performance compared with traditionally compiled C. A *just-in-time* (JIT) compiler profiles the running program and compiles the "hot" methods to native machine code, saving the result for later runs; in the textbook's benchmark, JIT compilation made Java about 2.1 times faster than unoptimized C and within a factor of 1.13 of the best optimized C.

== 2.13 A C Sort Example to Put It All Together

The textbook now assembles nearly everything in the chapter into a translation of two C procedures: `swap` and the bubble-sort routine `sort`.

```c
void swap(int v[], int k)
{
    int temp;
    temp = v[k];
    v[k] = v[k+1];
    v[k+1] = temp;
}
```

The compiler's job has three parts: *allocate registers* to the variables (parameters `v` and `k` arrive in `$a0` and `$a1`; indices and temporaries go into `$t` registers), *generate the code for the procedure body*, and *preserve registers across the call* if the procedure uses registers that the caller expects to keep.

=== The swap procedure

The C body is four memory operations on two adjacent words. Since `v[k]` is at byte address `v + 4k`, the compiled code computes the address once and then uses offsets 0 and 4:

```
swap:  sll  $t1, $a1, 2        # $t1 = k * 4
       add  $t1, $a0, $t1      # $t1 = address of v[k]
       lw   $t0, 0($t1)        # $t0 = v[k]
       lw   $t2, 4($t1)        # $t2 = v[k+1]
       sw   $t2, 0($t1)        # v[k] = v[k+1]
       sw   $t0, 4($t1)        # v[k+1] = old v[k]
       jr   $ra                # return to caller
```

The final `jr $ra` returns to the caller by jumping to the address saved in register 31; the mechanics of `jal`/`jr` are procedure-call material (§2.8, outside this course's scope). Notice that `swap` can do its whole job with temporary registers `$t0`–`$t2`, so it does not need to save any registers on the stack.

=== The sort procedure

`sort` calls `swap`, so its register plan is more careful. The parameters `v` and `n` arrive in `$a0` and `$a1`, but the call to `swap` needs those same registers for its own arguments. The compiler therefore copies `$a0` to `$s2` and `$a1` to `$s3` at the start, and uses `$s0` for `i` and `$s1` for `j`. Because it uses saved registers `$s0`–`$s3` and must remember the return address `$ra`, the procedure begins with a five-register prologue:

```
addi $sp, $sp, -20        # make room for 5 registers on the stack
sw   $ra, 16($sp)         # save return address
sw   $s3, 12($sp)         # save $s3 (n)
sw   $s2,  8($sp)         # save $s2 (v)
sw   $s1,  4($sp)         # save $s1 (j)
sw   $s0,  0($sp)         # save $s0 (i)
```

The heart of the bubble sort is the pair of nested loops. The outer loop advances `i` from 0 while `i < n`; the inner loop walks `j` down from `i - 1` while `j >= 0` and `v[j] > v[j+1]`, calling `swap(v, j)` for each out-of-order pair. The compiled inner loop from the textbook (with the procedure-call instructions shown for completeness) is:

```
          addi $s1, $s0, -1    # j = i - 1
for2tst:  slti $t0, $s1, 0     # $t0 = 1 if j < 0
          bne  $t0, $zero, exit2
          sll  $t1, $s1, 2     # $t1 = j * 4
          add  $t2, $s2, $t1   # $t2 = &v[j]
          lw   $t3, 0($t2)     # $t3 = v[j]
          lw   $t4, 4($t2)     # $t4 = v[j+1]
          slt  $t0, $t4, $t3   # $t0 = 1 if v[j+1] < v[j]
          beq  $t0, $zero, exit2
          move $a0, $s2        # first argument of swap: v
          move $a1, $s1        # second argument: j
          jal  swap            # swap(v, j)
          addi $s1, $s1, -1    # j = j - 1
          j    for2tst         # repeat inner test
exit2:    addi $s0, $s0, 1     # i = i + 1
          j    for1tst         # repeat outer test
```

The outer loop is the familiar pattern: `for1tst: slt $t0, $s0, $s3` followed by `beq $t0, $zero, exit1`; the epilogue labelled `exit1` restores the five saved registers and returns with `jr $ra`. The textbook notes that the nine lines of C for `sort` became 35 lines of MIPS assembly — a concrete measure of how much detail a high-level language hides.

=== What the compiler optimization numbers say

The textbook then compares the sort program under different compiler optimization levels and in Java (Figures 2.28 and 2.29). Two lessons matter for exams:

- *Time is the only accurate measure of performance.* Unoptimized code had the best CPI, and one optimization level had the lowest instruction count, yet the most optimized version (`O3`, including procedure integration) was fastest. A lower CPI or instruction count alone does not guarantee a faster program.
- *Algorithm and translation strategy can matter more than small code tweaks.* JIT compilation makes Java 2.1 times faster than unoptimized C and closes to within a factor of 1.13 of the best optimized C. Procedure inlining — copying `swap`'s body into `sort` instead of calling it — avoids four instructions here, but enlarges the code if `swap` is called from many places and may hurt the cache. A better algorithm (Quicksort instead of Bubble Sort) is worth up to three orders of magnitude in the textbook's benchmark.

#source-note[Source for §2.10–§2.13: textbook pp. 111–140. The compiler-optimization and sort-performance remarks come from the textbook's Figures 2.28–2.29 discussion (pp. 139–141).]

== 2.14 Arrays versus Pointers

C lets the same task be written with array indices or with pointers. The textbook compares two procedures that set every element of an integer array to zero:

```c
void clear1(int array[], int size)        void clear2(int *array, int size)
{                                         {
    int i;                                    int *p;
    for (i = 0; i < size; i += 1)             for (p = &array[0]; p < &array[size]; p = p + 1)
        array[i] = 0;                             *p = 0;
}                                         }
```

In `clear1`, the index `i` counts from 0 to `size - 1`; `array[i]` means `*(array + i)`, so the compiler must multiply `i` by 4 and add it to the base address *every time through the loop*. In `clear2`, `p` is a pointer to an `int`; incrementing `p` by 1 means advancing to the next `int`, which the compiler translates into adding 4 to the pointer, and `*p = 0` is a single store through that pointer.

=== The array version, clear1

With `array` in `$a0`, `size` in `$a1`, and `i` in `$t0`, the compiler produces:

```
          move $t0, $zero         # i = 0
loop1:    sll  $t1, $t0, 2        # $t1 = i * 4
          add  $t2, $a0, $t1      # $t2 = address of array[i]
          sw   $zero, 0($t2)      # array[i] = 0
          addi $t0, $t0, 1        # i = i + 1
          slt  $t3, $t0, $a1      # $t3 = (i < size)
          bne  $t3, $zero, loop1  # if (i < size) go to loop1
```

Every iteration runs six instructions in the loop body: the `sll` multiplies the index by 4, the `add` forms the address, the `sw` stores zero, and `addi`/`slt`/`bne` update and test the index.

=== The pointer version, clear2

With `array` in `$a0`, `size` in `$a1`, and `p` in `$t0`, the textbook first writes the straightforward pointer loop, then moves the invariant end-of-array calculation outside the loop:

```
          move $t0, $a0           # p = address of array[0]
          sll  $t1, $a1, 2        # $t1 = size * 4
          add  $t2, $a0, $t1      # $t2 = address of array[size]
loop2:    sw   $zero, 0($t0)      # Memory[p] = 0
          addi $t0, $t0, 4        # p = p + 4 (next integer)
          slt  $t3, $t0, $t2      # $t3 = (p < &array[size])
          bne  $t3, $zero, loop2  # if (p < end) go to loop2
```

The loop body is now only four instructions: `sw`, `addi`, `slt`, `bne`. Two optimizations made the difference. *Strength reduction* replaces the `sll` (multiply by 4) and `add` (base + offset) with one `addi $t0, $t0, 4` that advances the pointer directly. *Induction variable elimination* removes the index `i`: the pointer `p` itself is the loop variable, and the end address `&array[size]` is computed once before the loop instead of on every iteration. As the textbook puts it, the pointer version hoists the scaling shift and the array-bound addition outside the loop, reducing the instructions executed per iteration from 6 to 4.

#data-table(
  columns: (1.1fr, 1.55fr, 1.55fr),
  header: ("Aspect", "Array version (clear1)", "Pointer version (clear2)"),
  rows: (
    ("Loop variable", "Integer index i, starts at 0", "Pointer p, starts at &array[0]"),
    ("Address each iteration", "sll i by 2, then add base: two instructions", "Already in p; increment p by 4: one instruction"),
    ("Loop bound", "i < size, compared every iteration", "p < &array[size]; end address computed once before the loop"),
    ("Instructions per iteration", "6 (sll, add, sw, addi, slt, bne)", "4 (sw, addi, slt, bne)"),
    ("Readability", "Direct match to the mathematical index", "Closer to how memory is walked; slightly trickier to read"),
    ("Assumptions", "Works when size > 0; bounds must be respected", "Same assumptions; pointer must stay inside the array"),
  ),
)

#exam-note[
  *2017 Q2* gives `increment1(int array[], int size)` and `increment2(int *array, int size)` and asks you to (a) translate both to MIPS R2000, (b) translate both to machine code, and (c) explain whether to expect different performance. For (c), the expected answer is *yes, the pointer version should be faster*: it uses strength reduction (a pointer increment `addi ..., 4` instead of computing `i * 4 + base` each iteration) and hoists the loop-bound calculation out of the loop, so its loop body is shorter (the textbook's clear example drops from 6 to 4 instructions per iteration). Both versions execute the same number of memory stores; the saving is in address arithmetic and loop overhead. Mention that compilers can apply similar optimizations automatically, so the gap may shrink.
]

== Exam focus

Every past paper under this course pairs a *C-to-MIPS translation* with a *machine-code encoding* of the resulting instructions, and several add a conceptual part on performance or the datapath. Use this section as a revision map.

#data-table(
  columns: (1.15fr, 1.0fr, 1.65fr, 1.4fr),
  header: ("Exam theme", "Sections", "Where it appeared", "What to practise"),
  rows: (
    ("Translate C to MIPS", "2.2–2.3, 2.7, 2.14", "2011 Q1; 2016 Q3; 2017 Q2(a); 2026 midterm p1 Q1(a)", "Register map; scale array indices by 4; slt + branch loop template; one operation per instruction"),
    ("Decimal/binary machine code", "2.5, 2.6, 2.10", "2009 Q5; 2011 Q2–Q3; 2013 Q4; 2014 Q3; 2016 Q3; 2026 midterm p1 Q3", "Split fields in decimal, then to exact binary widths; expand pseudoinstructions first"),
    ("Array vs pointer performance", "2.14", "2017 Q2(c)", "6 vs 4 instructions per iteration; strength reduction; hoisting the bound"),
    ("Branch offset hardware", "2.7, 2.10", "2017 Q1(a)–(b)", "Offset in words, PC already at PC+4, shift-left-2 converts to bytes"),
    ("Synchronization", "2.11", "2026 midterm p1 Q1(b)", "Multicore vs multiprocess; ll/sc retry loop; atomic exchange"),
    ("Translation pipeline", "2.12", "Supports every translation question", "Compiler → assembler → linker → loader; pseudoinstruction expansions before encoding"),
  ),
)

=== The field-splitting recipe

Use the same six steps for every machine-code question, whether the paper asks for decimal fields or a final binary/hex answer.

+ *Remove pseudoinstructions.* Replace `move $rd, $rs` with `add $rd, $zero, $rs`; replace `li` with `lui` + `ori` for large constants; replace `blt`/`bgt`/`ble`/`bge` with `slt` + `bne`/`beq`.
+ *Identify the format* from the instruction: R-format for `add`, `sub`, `and`, `or`, `slt`, `sll`, `srl`; I-format for `addi`, `slti`, `andi`, `ori`, `lui`, `lw`, `sw`, `beq`, `bne`; J-format for `j` (and `jal`).
+ *Fill the fields in decimal.* R: `op | rs | rt | rd | shamt | funct`. I: `op | rs | rt | address/immediate`. J: `op | target`. Remember for loads/stores `rs` is the base and `rt` the destination/source; for shifts `rs = 0`, `rt` is the source, `rd` the destination, and the shift amount goes in `shamt`.
+ *Convert each field to its exact binary width* using the opcode/funct table in §2.5: R = 6/5/5/5/5/6, I = 6/5/5/16, J = 6/26. Keep leading zeros.
+ *Concatenate* left to right to get the 32-bit machine instruction. If the question asks for fields, stop here and show the field divisions; if it asks for binary without divisions, join the groups.
+ *Group into nibbles for hex* (optional sanity check): `100011 01001 01000 0000000000000100` → `1000 1101 0010 1000 0000 0000 0000 0100` → `0x8D280004`.

#exam-note[
  *Worked pattern from the 2013 final, Q4:* encode `lw $V0, 4($V1)`. Uppercase names are the named registers `$v0` = 2 and `$v1` = 3. I-format fields: `op = 35` (`100011`), `rs = 3` (`00011`), `rt = 2` (`00010`), `address = 4` (`0000000000000100`). Concatenation: `100011 00011 00010 0000000000000100` = `0x8C620004`.

  *Worked pattern from the 2026 midterm, part 1:* modify the third element of an array (base in register 9) by adding register 12. The third element is index 2, byte offset 8:
  `lw $t0, 8($9)` → `add $t0, $t0, $12` → `sw $t0, 8($9)` (where `$t0` = register 8). The `lw`/`sw` fields are `35 | 9 | 8 | 8` and `43 | 9 | 8 | 8`; the `add` fields are `0 | 8 | 12 | 8 | 0 | 32`. Use the same fields for the machine-code part.
]

=== Common traps checklist

- *Off-by-one on array elements:* element `k` lives at byte offset `4k`; the "third element" is offset 8, not 12.
- *Wrong register numbers:* `$t0`–`$t7` = 8–15, `$s0`–`$s7` = 16–23, `$a0`–`$a3` = 4–7, `$v0`–`$v1` = 2–3, `$zero` = 0.
- *Branch direction:* a loop tests the *opposite* condition to exit; `beq $t0, $zero, exit` leaves when the `slt` result is 0.
- *Branch offset:* `(target − (branch address + 4)) / 4`; jumps store `target / 4`.
- *Immediate extension:* `addi`, `slti`, `lw`, `sw`, branches sign-extend; `andi`, `ori` zero-extend; `lui` fills the upper half.
- *Shifts:* shift amount in `shamt` (bits 10–6), `op = 0`, `rs = 00000`, `funct` 0 for `sll` / 2 for `srl`.
- *Performance answers:* name the mechanism (strength reduction, hoisting) and quantify it (6 → 4 instructions per iteration).
- *Reduced instruction count does not guarantee lower time:* CPI and clock rate also matter.
