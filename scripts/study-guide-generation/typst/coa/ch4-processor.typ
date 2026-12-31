#import "../lib/guide.typ": *

#show: guide-doc.with(
  chapter-label: "Chapter 4",
  title: "The Processor",
  range: "Sections 4.1–4.10",
  description: "How a processor is built from combinational and state elements: the single-cycle datapath and its control, the five-stage pipeline, forwarding and stalls, branch hazards, exceptions, and instruction-level parallelism.",
  lectures: "Lectures 06–11",
  exam-matters: "Pipeline timing tables and stall counting dominate this chapter: 2009 Q4 (lw/beq/sw/addiu/slt cycle table plus hardware and software improvements), 2011 Q4–Q7 (single-cycle, multi-cycle, pipelined timelines and hazard fixes) and 2014 Q4 (single-cycle, multi-cycle, pipelined, best pipelined) ask you to draw and count stages. 2016 Q1 asks for a program containing all three hazard types, their identification, and hardware/software fixes; 2011 Q7 and 2009 Q4(b)–(c) do the same for a given code sequence. Control is examined through the 9-bit control word in Midterm 2026 Part 2 Q2: the input (290)₁₀ decodes to an R-format instruction. Midterm 2026 Part 2 Q1 asks why a single-cycle machine needs two memories, 2017 Q1(a)–(b) asks why a shift-left-2 sits on the branch-offset path, 2009 Q2 asks why multi-cycle designs replaced single-cycle ones, and 2009 Q3 asks whether adjacent MUXes in the datapath are both needed. Every worked example below is written in the form those questions expect.",
)

// This chapter is long; a slightly denser body keeps the guide within the 16–24 page target
// without touching the shared template.
#set text(size: 9.6pt)
#set par(leading: 0.62em, spacing: 0.82em)

// ---- Local helpers (palette and components from lib/guide.typ only) ----

#let dpbox(title, sub: "", fill: white, stroke-color: g-accent, w: auto) = box(
  width: w,
  inset: (x: 4pt, y: 4pt),
  radius: 2pt,
  stroke: 0.75pt + stroke-color,
  fill: fill,
)[
  #align(center)[
    #text(font: "DejaVu Sans", size: 7.1pt, weight: "bold", fill: g-ink)[#title]
    #if sub != "" [\ #text(font: "DejaVu Sans", size: 6pt, fill: g-muted)[#sub]]
  ]
]

#let parrow(body, color: g-accent, size: 8pt) = align(center + horizon)[
  #text(font: "DejaVu Sans", size: size, fill: color)[#body]
]

#let pchip(name, fill: g-accent-soft, c: g-accent) = box(
  inset: (x: 3.2pt, y: 2.3pt),
  radius: 1.5pt,
  stroke: 0.6pt + c,
  fill: fill,
)[#text(font: "DejaVu Sans", size: 6.7pt, weight: "bold", fill: c)[#name]]

#let stallchip(name) = pchip(name, fill: g-warm, c: g-rust)
#let flushchip(name) = pchip(name, fill: rgb("#f1eee8"), c: g-muted)

#let i(s) = raw(s)

// Pipeline timing table: first column names the instruction, the rest are chips.
#let ptable(header, rows, first: 82pt) = {
  let n = header.len() - 1
  show table.cell: set text(size: 6.8pt)
  table(
    columns: (first,) + (1fr,) * n,
    align: (col, row) => if col == 0 { left + horizon } else { center + horizon },
    stroke: 0.45pt + g-rule,
    inset: (x: 2.2pt, y: 2.8pt),
    fill: (col, row) => if row == 0 { g-accent-soft } else if col == 0 { rgb("#faf7f2") } else { white },
    table.header(..header.map(h => text(font: "DejaVu Sans", size: 6.5pt, weight: "bold", fill: g-accent, h))),
    ..rows.flatten().map(c => c),
  )
}

// ---- 4.1 ----

== 4.1 Introduction

A processor implements an instruction set in two cooperating halves. The *datapath* contains the elements that hold and transform data: the program counter (PC), instruction and data memories, the register file, the ALU, adders, and multiplexors. The *control* is the logic that reads the opcode and tells the datapath which elements to use and how. The two must be designed together: adding a feature to the datapath almost always adds a control line, and a control line is useless unless the datapath has a multiplexor or write enable for it to drive.

The chapter builds a MIPS processor in stages. The working subset is deliberately small, which keeps every wire visible, but it is large enough to show every mechanism that matters in a real CPU: arithmetic, memory access, branches, and (in §4.9–§4.10) exceptions and parallelism.

#data-table(
  columns: (1fr, 1.6fr, 0.9fr, 2.1fr),
  header: ("Instruction class", "Instructions in the subset", "Opcode", "What it forces the datapath to do"),
  rows: (
    ("R-format", "add, sub, AND, OR, slt", "0", "Read two registers, operate with the ALU function given by the funct field, write one register"),
    ("Data transfer", "lw, sw", "35, 43", "Sign-extend a 16-bit offset, add it to a base register, read or write data memory"),
    ("Conditional branch", "beq", "4", "Compare two registers, add a shifted offset to PC + 4, choose the next PC"),
    ("Unconditional jump", "j (added in §4.4)", "2", "Replace the low 28 bits of PC with a 26-bit field shifted left by 2"),
  ),
)

Every design in this chapter executes the same instructions with the same result. What changes is *how the work is spread over time*. The fundamental performance identity is

$ "CPU time" = "Instruction count" times "CPI" times "Clock cycle time" $

and each implementation scheme makes a different bargain among the three factors. A single-cycle design minimizes CPI (exactly 1) at the cost of a long clock period. A multi-cycle design shortens the clock and lets different instructions take different numbers of cycles, so CPI rises above 1. A pipelined design keeps the short clock *and* drives CPI back toward 1 by overlapping instructions. These are not three unrelated processors; they are three points on the same trade-off curve, and the exam repeatedly asks you to place a given program on that curve.

#data-table(
  columns: (1fr, 1.15fr, 1.15fr, 1.2fr),
  header: ("Scheme", "Clock cycle is set by", "CPI (ideal)", "Where the idea is examined"),
  rows: (
    ("Single-cycle", "The longest instruction (lw, 800 ps in the textbook's timing model)", "1", "2011 Q4, 2014 Q4(a), Midterm 2026 Part 2 Q1 and Q2"),
    ("Multi-cycle", "The slowest single step, such as one memory access or one ALU operation (200 ps)", "> 1 (3–5 depending on instruction)", "2009 Q2, 2011 Q5, 2014 Q4(b)"),
    ("Pipelined", "The slowest pipeline stage (about 200 ps), plus overhead", "→ 1 in ideal conditions", "2009 Q4, 2011 Q6–Q7, 2014 Q4(c)–(d)"),
  ),
)

#definition(title: "Datapath and control")[
  The *datapath* is the collection of state elements (PC, register file, memories, pipeline registers) and combinational elements (ALUs, adders, multiplexors) through which data flows. The *control unit* takes the instruction's opcode (and, for branches, the ALU's Zero flag) and produces the write enables and multiplexor selects that steer data for that instruction. A datapath without control performs nothing; control without a datapath has nothing to steer.
]

#keypoint[
  The single-cycle design is the conceptual foundation, not a practical endpoint. Because one clock must accommodate the slowest instruction, every instruction pays the cost of `lw`; the textbook calls this the opposite of "make the common case fast". Pipelining is introduced precisely to keep the single-cycle CPI of 1 while cutting the clock period down to a single stage.
]

#source-note[Source: §4.1, pp. 244–247; §4.4, pp. 259–271; §4.5, pp. 272–285 (Patterson & Hennessy, 5th ed.). Multi-cycle implementation is not developed in the 5th edition; its treatment here follows the lecture treatment and the 2009–2014 exam questions.]

// ---- 4.2 ----

== 4.2 Logic Design Conventions

The datapath mixes two kinds of logic, and almost every exam mistake in this chapter comes from confusing them.

#definition(title: "Combinational versus state elements")[
  A *combinational element* (AND gate, ALU, adder, multiplexor, sign-extender) produces outputs that depend only on its current inputs; it has no memory. A *state element* (register, register file, memory, PC) stores information across clock cycles. Its output is available from the start of the cycle, and its contents change only at a clock edge.
]

The clock is a square wave with a fixed period. The processor uses *edge-triggered* clocking: all state elements update on the same active edge, which for this book is the rising edge. Between two edges, combinational logic settles; at the edge, the results are captured. A state element is *asserted* when its control signal is high and *deasserted* when it is low.

#data-table(
  columns: (1.1fr, 0.95fr, 1.4fr, 1.4fr),
  header: ("Element", "Kind", "Inputs", "Outputs / when it updates"),
  rows: (
    ("PC", "State", "Next PC value, clock", "Current instruction address; updated on the rising edge"),
    ("Instruction memory", "State (read-only in use)", "Address", "32-bit instruction at that address; combinational read"),
    ("Register file", "State", "Two 5-bit read register numbers, one 5-bit write register number, write data, RegWrite", "Two 32-bit read values (combinational); write on the edge when RegWrite = 1"),
    ("Data memory", "State", "Address, write data, MemRead, MemWrite", "Read data (combinational); memory write on the edge when MemWrite = 1"),
    ("ALU", "Combinational", "Two 32-bit operands, 4-bit ALU control", "32-bit result and the Zero flag"),
    ("Adder / sign-extend / MUX / shift-left-2", "Combinational", "Data inputs and selects", "Computed output; no storage"),
    ("Pipeline register", "State", "Value and control bits from the previous stage", "Holds them for one cycle; updates on every edge unless stalled"),
  ),
)

Two rules follow from the edge-triggered model and are used constantly in later sections:

- *Only state elements have clock inputs.* A multiplexor or ALU is not "executed" by the clock; it simply settles during the cycle whenever its inputs are valid.
- *A combinational loop is illegal.* If the output of a combinational block fed back to its own input without an intervening state element, the circuit could oscillate or settle to an undefined value. The rule "no combinational feedback within one clock cycle" is why a single-port memory cannot be both read and written at two different addresses in the same cycle, and why the register file is specified as write-on-edge, read-combinational.

The register file has two read ports and one write port, 32 registers of 32 bits (5-bit numbers), and `$zero` (register 0) is hard-wired to zero. Because reads are combinational and writes happen on the edge, the file can be read and written in the same cycle; in the pipelined processor (§4.6–§4.7) writes occur in the *first half* of the cycle and reads in the *second half*, so an instruction can read a value being written back in that same cycle — which makes some apparently dangerous sequences hazard-free.

#pitfall[
  Do not call an ALU or a multiplexor a state element just because it appears inside the processor. Ask the test question: *does its output persist after its inputs disappear?* Only registers, memories, the PC, and pipeline registers pass that test.
]

#source-note[Source: §4.2, pp. 248–250.]

// ---- 4.3 ----

== 4.3 Building a Datapath

A datapath is built one instruction class at a time. For each class we ask which existing elements it can reuse and what new elements (and connections) it needs. Afterwards the pieces are merged into one datapath with multiplexors choosing between them. This incremental method is exactly how the exam expects you to justify every new block and MUX.

=== R-format instructions

An R-format instruction such as `add $1, $2, $3` must fetch the instruction, read two registers, run the ALU, and write the result back. The minimal datapath is:

- a *PC* holding the address of the current instruction;
- an *instruction memory* addressed by the PC, delivering a 32-bit instruction;
- a *register file* that reads the two source registers named by `rs` (bits 25–21) and `rt` (bits 20–16);
- an *ALU* that operates on those two values and is told which function to perform;
- the destination register number from `rd` (bits 15–11), and a write enable so the result is stored only when the instruction should write.

The PC must advance to the next sequential instruction. Since every MIPS instruction is 4 bytes long and memory is byte addressed, the next address is PC + 4. That requires a *dedicated adder*: it works in parallel with the rest of the datapath and must not steal the main ALU, which is busy computing the instruction's result.

=== Load and store instructions

`lw $rt, offset($rs)` needs everything R-format needs, plus: (1) the 16-bit offset must be sign-extended to 32 bits; (2) the ALU adds the base register to that offset instead of reading the second register; (3) the resulting sum addresses *data memory*, which is read for `lw` or written for `sw`; (4) for `lw`, the value returning from memory, not the ALU result, must be written to the register file, and the destination register is `rt`, not `rd`.

These differences are exactly where multiplexors appear. A 2:1 MUX before the ALU's second input selects between the register value (R-format) and the sign-extended offset (load/store); its select line is `ALUSrc`. A 2:1 MUX before the register file's write-data port selects between the ALU result and the data-memory output; its select line is `MemtoReg`. A third 2:1 MUX before the write-register port selects the destination register number between `rt` (loads) and `rd` (R-format); its select line is `RegDst`. Store instructions have no destination register, so `RegDst` and `MemtoReg` are don't-cares for `sw`.

=== Branch instructions

`beq $rs, $rt, offset` tests whether two registers are equal and, if so, replaces the PC with the branch target. Two things must happen in parallel with the ALU's equality test. First, the target address must be computed: it is PC + 4 plus the sign-extended offset shifted left by 2 (the offset field counts *words*, not bytes). The shift is free hardware: routing the sign-extended value with two zero bits appended at the low end is just wiring, as the textbook stresses. The constant 4 is reached by adding the offset to PC + 4 rather than to PC, which is why the instruction-set definition says branch offsets are relative to the *following* instruction. A second dedicated adder performs this sum.

Second, the PC must choose between the sequential address (PC + 4) and the branch target. A fourth MUX with select `PCSrc` makes that choice. The condition comes from the ALU: it subtracts the two registers, and its `Zero` output is 1 when they are equal. The control unit generates a `Branch` signal that is ANDed with `Zero` to produce `PCSrc`. When the branch is not taken the MUX passes PC + 4; when it is taken it passes the branch target.

=== The jump instruction

`j target` (opcode 2) supplies a 26-bit address field. The datapath shifts it left by 2 (word-to-byte conversion) and concatenates it with the high four bits of PC + 4 to form the 32-bit jump target. The existing PC MUX gains a third data input, and the control unit adds a `Jump` select. Because the chapter's 9-bit control word (described in §4.4) is defined for the eight-instruction subset without `j`, the examples in this guide keep `j` outside that encoding.

=== Merging into one datapath

Combining the pieces produces the single-cycle datapath summarized in @fig-datapath. Every instruction uses the same PC, instruction memory, register file, and ALU; the three instruction-specific MUXes (`ALUSrc`, `MemtoReg`, `RegDst`) plus the PC-source MUX (`PCSrc`) let each instruction class take only the path it needs. The single-cycle datapath therefore contains two memories: an *instruction memory* (read during fetch, never written by the program) and a *data memory* (read or written during load/store). They could share one memory only if the machine had at most one access per cycle; a single-cycle `lw` needs both an instruction fetch and a data read in the *same* cycle. That structural requirement is the answer to Midterm 2026 Part 2 Q1, explained further in §4.4.

#diagram(caption: [Single-cycle datapath overview. The main chain (top) carries every instruction through PC, instruction memory, register file, ALU, data memory and the write-back MUX; the ALU-source MUX chooses between a register and the sign-extended immediate. The lower rows show the PC-update hardware (PC + 4, the branch adder and the PC-source MUX), the register-number selection (RegDst) and the control unit whose 9 bits are tabulated in §4.4. Pipeline registers are absent: the whole instruction completes within one clock period.])[
  #grid(
    columns: (1fr,),
    row-gutter: 5pt,
    block(width: 100%, inset: (x: 6pt, y: 4pt), radius: 2pt, stroke: 0.7pt + g-accent, fill: g-accent-soft)[
      #align(center)[
        #text(font: "DejaVu Sans", size: 7pt, weight: "bold", fill: g-accent)[Control unit] \
        #text(size: 6.6pt)[6-bit opcode → RegDst · ALUSrc · MemtoReg · RegWrite · MemRead · MemWrite · Branch + ALUOp (2 bits); PCSrc = Branch ∧ Zero]
      ]
    ],
    grid(
      columns: (auto, 1fr, auto, 1fr, auto, 1fr, auto, 1fr, auto, 1fr, auto, 1fr, auto),
      align: horizon,
      row-gutter: 2pt,
      dpbox("PC", sub: "32-bit state", w: 40pt),
      parrow("→", size: 11pt),
      dpbox("Instruction memory", sub: "read-only, comb. read", w: 68pt),
      parrow("→", size: 11pt),
      dpbox("Registers", sub: "2 read ports; write on edge", w: 66pt),
      parrow("→", size: 11pt),
      dpbox("MUX", sub: "ALUSrc", w: 40pt, fill: g-warm, stroke-color: g-rust),
      parrow("→", size: 11pt),
      dpbox("ALU", sub: "4-bit control; Zero out", w: 62pt),
      parrow("→", size: 11pt),
      dpbox("Data memory", sub: "MemRead / MemWrite", w: 64pt),
      parrow("→", size: 11pt),
      dpbox("MUX", sub: "MemtoReg", w: 44pt, fill: g-warm, stroke-color: g-rust),
    ),
    align(right)[
      #text(font: "DejaVu Sans", size: 6.8pt, fill: g-accent)[
        ◀── write-back path: MemtoReg MUX output → Registers write-data port (written on clock edge);
        write register = `rd` or `rt`, chosen by the RegDst MUX (not drawn as a separate box)
      ]
    ],
    grid(
      columns: (auto, 1fr, auto, 1fr, auto),
      align: horizon,
      column-gutter: 6pt,
      text(font: "DejaVu Sans", size: 6.8pt, fill: g-muted)[PC + 4 adder → next sequential PC],
      dpbox("MUX", sub: "PCSrc = Branch ∧ Zero", w: 92pt, fill: g-warm, stroke-color: g-rust),
      text(font: "DejaVu Sans", size: 6.8pt, fill: g-muted)[writes PC on clock edge],
      [],
      text(font: "DejaVu Sans", size: 6.8pt, fill: g-muted)[sign-extend 16 → 32 · Shift left 2 · branch adder (with PC + 4) → branch target],
    ),
  )
] <fig-datapath>

#data-table(
  columns: (1.05fr, 1.05fr, 1.05fr, 1fr, 1fr),
  header: ("Instruction", "Instruction memory", "Register file", "ALU", "Data memory"),
  rows: (
    ("R-format (add, sub, and, or, slt)", "Fetch instruction", "Read rs, rt; write rd", "Operation selected by funct (ALUOp = 10)", "Not used"),
    ("lw", "Fetch instruction", "Read base rs; write rt", "rs + sign-extended offset", "Read at computed address"),
    ("sw", "Fetch instruction", "Read base rs and value rt", "rs + sign-extended offset", "Write rt at computed address"),
    ("beq", "Fetch instruction", "Read rs, rt", "Subtract to test equality (Zero flag)", "Not used"),
    ("j", "Fetch instruction", "Not used", "Not used (PC + 4 still computed)", "Not used"),
  ),
)

#exam-note[
  *2017 Q1(a)–(b) — the shift-left-2 on the branch path.* The offset stored in a branch instruction is a *word* offset; PC + 4 is a *byte* address. Shifting the sign-extended offset left by 2 multiplies it by 4, converting words to bytes and increasing the reachable range by a factor of 4 (a signed 16-bit offset covers ±32K words = ±128 KB instead of ±32 KB). It costs no hardware because it is only wiring: the 32-bit result is formed by appending `00` to the low end. Can it be removed? Only by changing the instruction-set contract: either the compiler/assembler stores a byte offset in the 16-bit field (which removes the wires but shrinks branch reach fourfold), or the processor shifts using the main ALU (an extra cycle or a wasted ALU pass). The clean answer to "is it necessary?" is: *the function is necessary, the hardware is free; keep it.*
]

#exam-note[
  *Midterm 2026 Part 2 Q1 — one memory or two?* In a single-cycle implementation you cannot use one memory for both instructions and data: `lw` and `sw` must fetch the instruction (instruction memory) and read or write the data word (data memory) in the same clock cycle, and a single memory has only one address port and can perform one access at a time. Using one memory would either create a structural hazard that forces `lw`/`sw` to take two cycles (leaving the single-cycle model), or require a two-port memory that is really two memories behind one interface. Real processors use separate instruction and data caches for the same reason.
]

#exam-note[
  *2009 Q3 — two adjacent MUXes in the datapath figure.* A MUX is needed only where different sources share one wire at different times. Two MUXes *in series* collapse into one wider MUX (two 2:1 → one 4:1, with the two select bits as the combined select); a MUX whose unused input is never selected can be simplified away, and two MUXes selecting the same source under the same condition are redundant. MUXes feeding *different* destinations (e.g. write-data vs. write-register-number) cannot merge. Exam method: name the two MUXes, list each input per instruction class, and test whether one wider MUX or no MUX reproduces the behavior. (The exam's Figure 5.24 is from an older edition; the reasoning matters, not the number.)
]

#pitfall[
  Three classic datapath errors. (1) Using the PC instead of PC + 4 as the base of a branch target — MIPS branch offsets are relative to the following instruction. (2) Forgetting that the branch adder is a *second* adder; the ALU is simultaneously computing the equality test. (3) Treating `RegDst` as needed for `sw` — stores write no register, so its value is a don't-care.
]

#source-note[Source: §4.3, pp. 251–258; branch shift-left-2 and adder, p. 254–255; jump datapath, §4.4.]

// ---- 4.4 ----

== 4.4 A Simple Implementation Scheme

With the datapath fixed, designing the processor means designing its control. The textbook uses *two-level decoding*: a main control unit looks only at the 6-bit opcode and produces a small set of control signals plus a 2-bit code called `ALUOp`; a small ALU control unit then combines `ALUOp` with the 6-bit `funct` field to produce the 4-bit ALU operation. Two small decoders are faster and smaller than one large decoder that inspects all 32 bits.

=== ALU control

The ALU accepts six functions on its 4-bit control input. Only five are used by the chapter's subset: AND (`0000`), OR (`0001`), add (`0010`), subtract (`0110`), and set on less than (`0111`). NOR (`1100`) is present for instructions outside the subset. `ALUOp` tells the ALU control how to choose:

#data-table(
  columns: (0.55fr, 1.5fr, 0.9fr, 0.95fr, 0.75fr),
  header: ("ALUOp", "Meaning", "funct field", "ALU action", "ALU control"),
  rows: (
    ("00", "Always add (load/store address)", "XXXXXX (don't care)", "add", "0010"),
    ("01", "Always subtract (branch equality)", "XXXXXX (don't care)", "subtract", "0110"),
    ("10", "Use the funct field", "100000 (add)", "add", "0010"),
    ("10", "", "100010 (subtract)", "subtract", "0110"),
    ("10", "", "100100 (AND)", "AND", "0000"),
    ("10", "", "100101 (OR)", "OR", "0001"),
    ("10", "", "101010 (set on less than)", "slt", "0111"),
  ),
)

For `lw`, `sw` and `addiu`, `ALUOp` is `00` and the ALU adds the base register to the sign-extended offset. For `beq`, `ALUOp` is `01` and the ALU subtracts so that its `Zero` output reports equality. For every R-format instruction, `ALUOp` is `10` and the 6-bit `funct` field picks the operation. When `ALUOp` is `00` or `01`, the `funct` bits are ignored, which is why the table marks them as don't-cares.

=== The main control unit and its nine control bits

The main control unit produces seven single-bit signals and two `ALUOp` bits. The seven signals, written in the order used throughout this guide, are `RegDst`, `ALUSrc`, `MemtoReg`, `RegWrite`, `MemRead`, `MemWrite` and `Branch`; some lecture notes list the seventh as `PCSrc`. Both descriptions are equivalent: the control unit itself outputs `Branch`, and a separate AND gate computes `PCSrc = Branch ∧ Zero` because the ALU's `Zero` result is not known when the opcode is decoded. Packing the seven single-bit lines and the two `ALUOp` bits in the *exam's fixed order* (most significant bit first) gives the 9-bit control word:

#keypoint[
  *9-bit control word, MSB → LSB:* `RegDst` (bit 8) · `ALUSrc` (bit 7) · `MemtoReg` (bit 6) · `RegWrite` (bit 5) · `MemRead` (bit 4) · `MemWrite` (bit 3) · `Branch` (bit 2) · `ALUOp1` (bit 1) · `ALUOp0` (bit 0). The `Branch` bit is the "may branch" signal; the PC MUX actually switches only when `Branch ∧ Zero` is 1. This is the ordering used by the 2026 midterm and by Figure 4.18 of the textbook.
]

#data-table(
  columns: (0.9fr, 0.52fr, 0.52fr, 0.55fr, 0.55fr, 0.55fr, 0.55fr, 0.52fr, 0.5fr, 0.5fr, 0.85fr),
  header: ("Instruction", "RegDst", "ALUSrc", "MemtoReg", "RegWrite", "MemRead", "MemWrite", "Branch", "ALUOp1", "ALUOp0", "9-bit word"),
  rows: (
    ("R-format", "1", "0", "0", "1", "0", "0", "0", "1", "0", "100100010"),
    ("lw", "0", "1", "1", "1", "1", "0", "0", "0", "0", "011110000"),
    ("sw", "X", "1", "X", "0", "0", "1", "0", "0", "0", "010001000"),
    ("beq", "X", "0", "X", "0", "0", "0", "1", "0", "1", "000000101"),
  ),
)

Reading the table row by row is the safest way to learn it:

- `RegDst`: 1 selects `rd` (bits 15–11) as the write register, 0 selects `rt` (bits 20–16). It matters only when `RegWrite` is 1, so it is a don't-care for `sw` and `beq`.
- `ALUSrc`: 1 selects the sign-extended 16-bit immediate as the second ALU operand, 0 selects the second register read value. R-format and `beq` use 0; loads and stores use 1.
- `MemtoReg`: 1 sends the data-memory output to the register file, 0 sends the ALU result. It is 1 only for `lw`; it is a don't-care whenever `RegWrite = 0`.
- `RegWrite`: 1 enables a register write (R-format and `lw`); 0 for `sw` and `beq`.
- `MemRead`: 1 reads data memory; only `lw` asserts it.
- `MemWrite`: 1 writes data memory; only `sw` asserts it.
- `Branch`: 1 identifies a conditional branch so the AND gate may assert `PCSrc`. It is not the same thing as "the branch is taken": `PCSrc` becomes 1 only if `Branch = 1` *and* the ALU's `Zero = 1`.
- `ALUOp`: 00 = add (loads, stores, immediate add), 01 = subtract (branch), 10 = take the operation from `funct` (R-format).

#pitfall[
  Two entries in the table are the usual sources of lost marks. First, `lw` has `MemRead = 1` and `RegDst = 0` (the destination is `rt`). Second, `PCSrc` is *not* one of the nine bits — the bit is `Branch`, and `PCSrc` is derived by ANDing `Branch` with `Zero`. Writing `PCSrc = 1` for `beq` in the word would be wrong because whether the branch is taken depends on the run-time data.
]

=== Worked example: control signals for the four instruction classes

#example(title: "Single-cycle control — lw, sw, beq and R-format")[
  Decode the 9-bit word for one representative of each class. The opcode fields are: R-format `000000`, `lw` `100011` (35), `sw` `101011` (43), `beq` `000100` (4). Take the concrete instructions `add $1, $2, $3` (op = 0, funct = `100000`), `lw $3, 10($4)` (op = 35), `sw $9, 0($7)` (op = 43), and `beq $3, $5, loop` (op = 4).

  #data-table(
    columns: (1.15fr, 1.5fr, 1.15fr, 0.9fr, 1.7fr),
    header: ("Instruction", "Opcode", "9-bit word (MSB→LSB)", "Decimal", "Why the bits are set this way"),
    rows: (
        ("`add $1, $2, $3`", "000000", "100100010", "290", "RegDst=1 (rd), RegWrite=1 (write ALU result), ALUSrc=0 (rt), MemtoReg=0 (ALU), ALUOp=10 (funct)"),
        ("`lw $3, 10($4)`", "100011", "011110000", "240", "ALUSrc=1 (offset), RegWrite=1, MemtoReg=1 (memory data), MemRead=1, RegDst=0 (rt); ALUOp=00 (add address)"),
        ("`sw $9, 0($7)`", "101011", "010001000", "136", "ALUSrc=1, MemWrite=1; RegWrite=0 so RegDst and MemtoReg are X (shown as 0); ALUOp=00"),
        ("`beq $3, $5, loop`", "000100", "000000101", "5", "Branch=1, ALUOp=01 (subtract); all writes 0 and RegDst/MemtoReg X (shown as 0); ALUSrc=0"),
    ),
  )

  The decimal column is obtained by treating the 9-bit pattern as a binary number (first bit weight 256). The values for `sw` and `beq` depend on the arbitrary choice of 0 for the don't-care bits; `add` and `lw` have no don't-care bits, so their words (290 and 240) are unique. Note that the *opcode* drives this decoder: the register numbers and the `funct` field never enter the main control unit. `funct` goes only to the ALU control unit, which is why all R-format instructions share the same 9-bit main-control word.
]

=== Worked example: decoding the exam's (290)₁₀ control input

#example(title: "Midterm 2026 Part 2 Q2 — the 9-bit input is (290)₁₀")[
  *Step 1 — convert to 9-bit binary.* $290 = 256 + 32 + 2 = 2^8 + 2^5 + 2^1$, so in 9 bits

  $ 290_((10)) = 1\,0\,0\,1\,0\,0\,0\,1\,0_((2)). $

  *Step 2 — cut the word into fields* using the fixed order `RegDst | ALUSrc | MemtoReg | RegWrite | MemRead | MemWrite | Branch | ALUOp1 ALUOp0`:

  #data-table(
    columns: (1.1fr, 0.62fr, 0.62fr, 0.7fr, 0.68fr, 0.62fr, 0.68fr, 0.55fr, 0.85fr),
    header: ("Field", "RegDst", "ALUSrc", "MemtoReg", "RegWrite", "MemRead", "MemWrite", "Branch", "ALUOp1 ALUOp0"),
    rows: (
      ("Bit position", "8", "7", "6", "5", "4", "3", "2", "1 0"),
      ("Bit value", "1", "0", "0", "1", "0", "0", "0", "1 0"),
    ),
  )

  *Step 3 — interpret each field.* `RegWrite = 1` says the instruction writes a register. `MemRead = 0` and `MemWrite = 0` say it does not touch data memory. `Branch = 0` says it is not a conditional branch. `ALUSrc = 0` says the second ALU operand comes from register `rt`, not from an immediate. `RegDst = 1` says the destination register is `rd`. `MemtoReg = 0` says the value written back comes from the ALU, not from memory. `ALUOp = 10` says the ALU operation is selected by the instruction's `funct` field.

  *Conclusion.* The instruction is an *R-format* instruction (`add`, `sub`, `and`, `or` or `slt`). The 9-bit word alone cannot say which R-format operation it is: the opcode is 0 and `ALUOp = 10` hands the choice to the `funct` bits inside the instruction. It is not `lw` (would need `MemRead = 1`, `ALUSrc = 1`, `MemtoReg = 1`, `RegDst = 0`), not `sw` (would need `MemWrite = 1`, `RegWrite = 0`), and not `beq` (would need `Branch = 1`, `ALUOp = 01`).
]

=== Walking through a single-cycle `lw`

A quick trace fixes the datapath in mind. `lw $3, 10($4)` at address 100 (decimal) runs entirely within one 800 ps cycle. The PC outputs 100 to instruction memory, which returns the 32-bit instruction; bits 25–21 (`$4`) and 20–16 (`$3`) address the register file, while the 16-bit offset 10 is sign-extended. `RegDst = 0` selects `rt` (`$3`) as the write register; `ALUSrc = 1` sends the extended offset to the ALU, controlled by `0010` (add), producing address `R[$4] + 10`. `MemRead = 1` reads data memory there; `MemtoReg = 1` selects that data and `RegWrite = 1` writes it into `$3` on the rising edge. In parallel the PC adder computes 104 and, since `Branch = 0`, the PC MUX selects it. Every unit in the figure is used in this fixed order, and the clock must fit the whole chain.

=== Why the single-cycle clock is wasteful

The textbook models five component delays: instruction memory 200 ps, register read 100 ps, ALU 200 ps, data memory 200 ps, register write 100 ps. Summing the units each instruction actually traverses gives the table below (the same data as Figure 4.26 of the text). The clock period must accommodate the slowest instruction, `lw`, at 800 ps.

#data-table(
  columns: (1.2fr, 0.75fr, 0.75fr, 0.75fr, 0.65fr, 0.65fr, 0.8fr),
  header: ("Instruction", "Instr. fetch", "Reg. read", "ALU", "Data mem.", "Reg. write", "Total time"),
  rows: (
    ("lw", "200 ps", "100 ps", "200 ps", "200 ps", "100 ps", "800 ps"),
    ("sw", "200 ps", "100 ps", "200 ps", "200 ps", "—", "700 ps"),
    ("R-format (add, sub, and, or, slt)", "200 ps", "100 ps", "200 ps", "—", "100 ps", "600 ps"),
    ("beq", "200 ps", "100 ps", "200 ps", "—", "—", "500 ps"),
  ),
)

#exam-note[
  *Single-cycle performance.* With the clock fixed at 800 ps, a 100-instruction program of 20 `lw`, 10 `sw`, 50 R-format and 20 `beq` takes $100 times 800 = 80,000$ ps = 80 ns, although the instructions' own critical paths sum to only $20(800) + 10(700) + 50(600) + 20(500) = 63,000$ ps — about 21% is wasted waiting for slow instructions' clock. The fix is to change the timing model (multi-cycle, then pipelining), not to speed up one component.
]

=== Multi-cycle implementation and the 2009 Q2 rationale

The single-cycle design pays for `lw` on every instruction. The multi-cycle alternative breaks each instruction into a sequence of shorter steps, one per clock cycle, using temporary registers to hold values between steps. Each step uses at most one major functional unit (a memory access or an ALU operation), so the clock period shrinks from the full-instruction delay to roughly the delay of one unit. A hardwired or microprogrammed finite-state machine (a *step counter* plus control logic) sequences the steps and ends each instruction after the number of cycles it actually needs.

#exam-note[
  *2009 Q2 — three reasons the industry preferred multi-cycle over single-cycle designs.* (1) *Shorter clock cycle:* no instruction has to propagate through every functional unit in one cycle; the cycle is limited by one step (for example, 200 ps for a memory access or an ALU operation, versus 800 ps for the whole `lw`). (2) *Variable cycles per instruction:* each instruction uses only the cycles it needs — `beq` can finish in three steps while `lw` needs five — instead of every instruction being stretched to the worst-case instruction's period, so short/common instructions are not penalised. (3) *Hardware reuse:* the same memory can be used for instruction fetch in one cycle and data access in another, and the same ALU can compute PC + 4, a branch target, a memory address, or an arithmetic result in different cycles, so the processor needs fewer adders and memories. Extra credit points often add: the step-by-step structure makes complex instructions (e.g., multiply, divide) practical to implement and the control can be designed as a regular FSM. The price is CPI > 1 (each instruction takes several cycles), temporary registers and more complex control, and the gain is not automatic — with the textbook's ideal delays, a 200 ps multi-cycle clock would make `lw` take $5 times 200 = 1000$ ps, slower than the single-cycle 800 ps. Pipelining later keeps the short multi-cycle clock *and* overlaps the steps so the throughput improves without the latency penalty of sequential multi-cycle execution.
]

The exam's phrasing asks only for the reasons, so answer with the three headings above and one sentence of explanation each. Keep the trade-off in mind for comparison questions: multi-cycle lowers the clock period and hardware cost but raises CPI; it is a stepping stone, not the final answer.

#source-note[Source: §4.4, pp. 259–271 (ALU control Figure 4.12, main control Figure 4.18, timing Figure 4.26). The multi-cycle implementation is not part of the 5th edition's Chapter 4; the rationale above is the standard lecture/exam treatment used in 2009 Q2.]

// ---- 4.5 ----

== 4.5 An Overview of Pipelining

Pipelining is the same trick as the multi-cycle idea, with one crucial change: instead of waiting for one instruction to finish all its steps before starting the next, the processor starts a new instruction every cycle and lets different instructions occupy different stages at the same time. The textbook's laundry analogy makes the distinction clear: one person washing, drying, folding and putting away four loads sequentially needs 8 hours; with four machines (washer, dryer, folder, putter-away) working on different loads simultaneously, the same four loads finish in 3.5 hours. The single load still passes through all four steps; what improves is the *rate* at which loads finish.

#definition(title: "Throughput and latency")[
  *Latency* is the time from the start to the completion of one instruction. *Throughput* is the number of instructions completed per unit time (equivalently, the average time between completions). Pipelining improves throughput dramatically while leaving latency roughly unchanged — and in real designs it slightly increases latency because pipeline registers add delay. An exam answer that claims "pipelining makes each instruction execute faster" is wrong; it makes instructions *finish more often*.
]

=== The five MIPS stages

The MIPS pipeline divides the datapath into five stages, each separated from the next by a pipeline register that captures the stage's results on the rising clock edge. @fig-pipeline shows the organization; the table lists what each stage does and which hardware it uses.

#data-table(
  columns: (0.55fr, 1.1fr, 2.2fr, 0.9fr, 0.9fr),
  header: ("Stage", "Name", "Work performed", "Main hardware", "Delay in example"),
  rows: (
    ("IF", "Instruction fetch", "Send PC to instruction memory; latch instruction; compute PC + 4", "PC, instruction memory, adder", "200 ps"),
    ("ID", "Instruction decode / register read", "Decode opcode; read two registers; sign-extend the 16-bit immediate; compute branch target if needed", "Register file, sign-extend, control logic", "100 ps"),
    ("EX", "Execute / address calculation", "ALU operates on register values or immediate; branch equality comparison; branch target add", "ALU, branch adder", "200 ps"),
    ("MEM", "Memory access", "Read data memory for lw; write data memory for sw; otherwise pass the ALU result through", "Data memory", "200 ps"),
    ("WB", "Write back", "Write ALU result or memory data into the destination register", "Register file write port", "100 ps"),
  ),
)

#diagram(caption: [The five-stage pipeline. Instructions move left to right, one stage per clock cycle, and four pipeline registers (IF/ID, ID/EX, EX/MEM, MEM/WB) hold the intermediate data and control bits between stages. Control signals are grouped by the stage that consumes them and travel with the instruction. Because every stage shares one clock, the cycle time is set by the slowest stage (200 ps here), not by the 100 ps register stages.])[
  #grid(
    columns: (1fr,),
    row-gutter: 7pt,
    text(font: "DejaVu Sans", size: 6.8pt, fill: g-muted)[Every stage advances one step per rising clock edge; data flows IF → ID → EX → MEM → WB],
    grid(
      columns: (56pt, 36pt, 56pt, 36pt, 56pt, 36pt, 56pt, 36pt, 56pt),
      column-gutter: 4pt,
      align: horizon,
      dpbox("IF", sub: "fetch; PC + 4", w: 56pt, fill: g-accent-soft),
      dpbox("IF/ID", sub: "register", w: 36pt, fill: g-warm, stroke-color: g-rust),
      dpbox("ID", sub: "decode; read regs; extend", w: 56pt, fill: g-accent-soft),
      dpbox("ID/EX", sub: "register", w: 36pt, fill: g-warm, stroke-color: g-rust),
      dpbox("EX", sub: "ALU; branch target", w: 56pt, fill: g-accent-soft),
      dpbox("EX/MEM", sub: "register", w: 36pt, fill: g-warm, stroke-color: g-rust),
      dpbox("MEM", sub: "data memory", w: 56pt, fill: g-accent-soft),
      dpbox("MEM/WB", sub: "register", w: 36pt, fill: g-warm, stroke-color: g-rust),
      dpbox("WB", sub: "write register", w: 56pt, fill: g-accent-soft),
    ),
    grid(
      columns: (1fr, 1fr, 1fr),
      column-gutter: 5pt,
      block(width: 100%, inset: 4pt, radius: 2pt, stroke: 0.6pt + g-rule, fill: white)[
        #text(font: "DejaVu Sans", size: 6.5pt, weight: "bold", fill: g-accent)[Consumed in EX] \
        #text(size: 6.5pt)[RegDst · ALUOp1 · ALUOp0 · ALUSrc]
      ],
      block(width: 100%, inset: 4pt, radius: 2pt, stroke: 0.6pt + g-rule, fill: white)[
        #text(font: "DejaVu Sans", size: 6.5pt, weight: "bold", fill: g-accent)[Consumed in MEM] \
        #text(size: 6.5pt)[Branch · MemRead · MemWrite]
      ],
      block(width: 100%, inset: 4pt, radius: 2pt, stroke: 0.6pt + g-rule, fill: white)[
        #text(font: "DejaVu Sans", size: 6.5pt, weight: "bold", fill: g-accent)[Consumed in WB] \
        #text(size: 6.5pt)[MemtoReg · RegWrite]
      ],
    ),
    text(size: 6.6pt)[Data carried along: the fetched instruction and PC + 4 (IF/ID) → register values, sign-extended immediate, rs/rt/rd and PC + 4 (ID/EX) → ALU result, store data and destination register number (EX/MEM) → memory data or ALU result plus the destination register number (MEM/WB). Each register also carries the control bits not yet consumed.],
  )
] <fig-pipeline>

The clock period is set by the slowest stage. In the textbook's timing model memory access and ALU operations take 200 ps while a register read or write takes 100 ps, so the pipeline clock period is 200 ps. The 100 ps stages are padded with idle time. A golden rule follows: *a pipeline runs at the speed of its slowest stage*, and the textbook's ideal speed-up formula assumes perfectly balanced stages:

$ "Time between instructions"_"pipelined" approx ("Time between instructions"_"nonpipelined") / "Number of pipeline stages" $

A five-stage pipeline could in the ideal case approach a fivefold speed-up, but the example's unbalanced stages limit it to $800 \/ 200 = 4$ times.

=== Worked example: three loads, single-cycle versus pipelined

#example(title: "Time for three `lw` instructions")[
  Use the delays above. In the single-cycle processor each `lw` occupies 800 ps and only one instruction runs at a time, so the first instruction finishes at 800 ps and the third at $3 times 800 = 2400$ ps. In the pipelined processor the clock is 200 ps and every `lw` passes through five stages (1000 ps latency), but the next `lw` enters IF one cycle after the previous one:

  #ptable(
    ("`lw` sequence", "C1", "C2", "C3", "C4", "C5", "C6", "C7"),
    (
      ([#i("lw #1")], pchip("IF"), pchip("ID"), pchip("EX"), pchip("MEM"), pchip("WB"), [], []),
      ([#i("lw #2")], [], pchip("IF"), pchip("ID"), pchip("EX"), pchip("MEM"), pchip("WB"), []),
      ([#i("lw #3")], [], [], pchip("IF"), pchip("ID"), pchip("EX"), pchip("MEM"), pchip("WB")),
    ),
  )

  The first instruction still takes five cycles (1000 ps at 200 ps per cycle). The time between the start of the first and the start of the fourth instruction is $3 times 200 = 600$ ps instead of $3 times 800 = 2400$ ps — the textbook's fourfold comparison. The third instruction completes at the end of C7, i.e. $7 times 200 = 1400$ ps, versus 2400 ps for the same three instructions without pipelining (a speed-up of 1.71 for this tiny program). For $N$ instructions the non-pipelined time is $800 N$ ps and the pipelined time is $200(N + 4) = 200 N + 800$ ps; the speed-up $800 N \/ (200 N + 800)$ approaches 4 as $N$ grows (3.85 for $N = 100$) but equals 4 only in the limit. The four extra cycles are the pipeline fill (and drain at the end), which matters more as programs get shorter.
]

=== What makes an instruction set pipeline-friendly

MIPS was designed with pipelining in mind. The textbook lists the properties that make the five stages fit together cleanly:

- *All instructions are 32 bits*, so IF always fetches one word and the PC advances by 4.
- *Few instruction formats with registers in fixed fields* (Chapter 2), so ID can read the register file before decoding finishes.
- *Memory operands occur only in loads and stores*, so one MEM stage serves data accesses without blocking the ALU.
- *Operands are naturally aligned*, so a 32-bit access never needs two memory cycles.

These are the architectural features that let a five-stage pipeline approach one instruction per cycle. A variable-length instruction set such as x86 needs extra decode-and-queue stages (and often more complex scheduling) before similar overlap is possible.

=== Pipeline hazards in one page

A *hazard* is any situation in which the next instruction cannot execute in its designated clock cycle. The textbook distinguishes three kinds, summarized here and handled in detail in §4.7–§4.9:

#data-table(
  columns: (0.85fr, 1.5fr, 2.1fr, 1.7fr),
  header: ("Hazard", "What goes wrong", "MIPS example", "Typical solution"),
  rows: (
    ("Structural", "Two instructions in the same cycle need the same hardware resource", "One shared memory would be needed by `lw` for fetch and data in the same cycle; a register file with one write port would be overloaded by two instructions finishing together", "Duplicate the resource (split instruction and data memories, add register-file ports); or stall"),
    ("Data", "An instruction needs a result that a previous instruction has not yet produced", "`add $1, $2, $3` followed immediately by `sub $4, $1, $5` reads `$1` before the add writes it back", "Forwarding (bypassing) from later pipeline registers; load-use hazard detection + one stall; compiler scheduling"),
    ("Control (branch)", "The processor does not know which instruction to fetch next until a branch is resolved", "`beq` needs the register comparison; instructions fetched after it may be wrong if the branch is taken", "Stall until resolved; predict not taken and flush; move branch decision to ID; branch prediction; delayed branch"),
  ),
)

Pipelining therefore trades one problem for another. It multiplies the number of instructions that are in flight at once, so events that never mattered in a single-cycle processor — a dependence on the previous instruction's result, a branch, an exception — become visible. The rest of the chapter is largely about resolving these hazards without giving up the throughput.

=== Comparing the three implementation schemes

#data-table(
  columns: (1fr, 1.25fr, 1.25fr, 1.35fr),
  header: ("Property", "Single-cycle", "Multi-cycle (lecture/exam treatment)", "Pipelined (5 stages)"),
  rows: (
    ("Clock period bound by", "Longest instruction: lw, 800 ps in the timing model", "One step: ~200 ps (memory or ALU)", "Slowest stage: ~200 ps plus pipeline-register overhead"),
    ("CPI", "Exactly 1", "> 1 and varies: typically 3–5 cycles for the instruction classes", "Ideal 1; actual 1 plus stall/flush cycles"),
    ("Single-instruction latency", "800 ps for every instruction", "Varies with the instruction (e.g. 3–5 cycles)", "Up to 5 cycles (~1000 ps in the model); roughly unchanged or slightly worse than single-cycle"),
    ("Throughput", "One instruction per 800 ps", "One instruction per (cycles × 200 ps); better for short instructions", "One instruction per 200 ps in steady state; speed-up approaches 4 here"),
    ("Hardware", "Two memories (instr. + data), three adders/ALUs, no pipeline registers", "One memory and one ALU reused across steps; temporary registers; FSM control", "Resources per stage, four pipeline registers (IF/ID 64, ID/EX 128, EX/MEM 97, MEM/WB 64 bits at first, +5 bits each later), forwarding and hazard units"),
    ("Control", "Single combinational 9-bit decoder + ALU control", "Finite-state machine with step counter", "Same 9 control bits, grouped by stage and pipelined; plus hazard detection and forwarding control"),
    ("Hazards", "None between instructions; structural hazard avoided by two memories", "None between instructions (one instruction completes before the next begins)", "Structural (resource conflicts), data (RAW, load-use), control (branches), exceptions"),
    ("Best suited to", "Teaching, very simple/low-performance controllers", "Area-constrained or complex-instruction designs; historical stepping stone", "Every modern general-purpose processor; extended with deeper pipelines and multiple issue (§4.10)"),
  ),
)

#exam-note[
  *Pipeline tables: 2009 Q4, 2011 Q4–Q7, 2014 Q4.* Rows are instructions, columns clock cycles. (1) *Single-cycle:* one column per instruction, the whole instruction in one cell; cycles = instruction count. (2) *Multi-cycle, non-pipelined:* each instruction gets its own consecutive cycles (fetch, decode, execute, memory, write-back as needed) with no overlap. (3) *Pipelined:* stagger rows one column right, writing IF, ID, EX, MEM, WB consecutively; mark a stall as a bubble in EX (repeated/held row) and a flushed instruction as a bubble at the cycle the branch is decided. (4) *"Best performance"* (2014 Q4(d)) adds forwarding, load-use detection and branch handling; report cycles from first IF to last WB and CPI = cycles ÷ instructions.
]

#pitfall[
  Three traps in pipeline timing questions. (1) *Latency versus throughput:* pipelining does not reduce the five-stage latency of a single instruction; it increases the number of instructions completed per unit time. (2) *Ideal versus actual speed-up:* the fivefold figure assumes perfectly balanced stages; the textbook example gives at most fourfold because the 100 ps stages are padded to 200 ps, and hazards reduce it further. (3) *Clock period:* the cycle is the *maximum* stage delay, never the average or the sum.
]

#source-note[Source: §4.5, pp. 272–285 (laundry analogy, Figures 4.25–4.29, pipeline requirements, hazards preview).]

// ---- 4.6 ----

== 4.6 Pipelined Datapath and Control

To turn @fig-datapath into a pipeline, cut the single-cycle datapath at four points and place a *pipeline register* at each cut: IF/ID between fetch and decode, ID/EX between decode and execute, EX/MEM between execute and memory, and MEM/WB between memory and write-back. The registers are state elements clocked on the same rising edge, so on every cycle each stage reads the values the previous stage produced on the last edge. No stage may look "forward" into an earlier stage: the instruction now in IF is not the one now in ID. Consequently, everything a later stage will need — data, control bits, and register numbers — must be copied into the pipeline register and travel with its instruction.

#data-table(
  columns: (0.65fr, 0.65fr, 1.55fr, 2.2fr),
  header: ("Register", "Width (textbook)", "Data it carries", "Why it must be carried"),
  rows: (
    ("IF/ID", "64 bits", "32-bit fetched instruction + 32-bit PC + 4", "ID must decode the instruction and keep PC + 4 for branch targets and later address work"),
    ("ID/EX", "128 bits (plus control, rs, rt)", "PC + 4, two register read values, sign-extended immediate, rs/rt/rd, control bits for EX/MEM/WB", "EX needs operands, the immediate, register numbers for forwarding, and the control bits for all later stages"),
    ("EX/MEM", "97 bits (plus control, rd/rt)", "ALU result, store data (the value read from rt), destination register number, MEM/WB control bits", "MEM needs the address or ALU result, store data, and the control signals MemRead, MemWrite, Branch; WB bits ride along"),
    ("MEM/WB", "64 bits (plus control, destination register)", "Memory read data or ALU result, destination register number, WB control bits", "WB needs the value to write and the register number to write it into; only MemtoReg and RegWrite remain"),
  ),
)

The textbook's basic widths (IF/ID 64, ID/EX 128, EX/MEM 97, MEM/WB 64) grow as the chapter proceeds. Control lines add 9 bits in ID and pass down the last three registers (4 consumed in EX, 3 in MEM, 2 in WB). The 5-bit destination register number must travel to MEM/WB so WB knows *which* instruction writes, adding 5 bits to the last three (133, 102, 69); `rs` and `rt` also travel into ID/EX for the forwarding unit.

=== Control signals travel with the instruction

The 9 control bits are produced once, in ID, by the main control unit. They are then grouped by the stage that will consume them and copied into ID/EX along with the instruction's data. @fig-pipeline shows the grouping:

- *EX group (4 bits):* `RegDst`, `ALUOp1`, `ALUOp0`, `ALUSrc`. `ALUSrc` selects the second ALU operand; the ALU control unit turns `ALUOp` plus the 6-bit `funct` into the 4-bit ALU operation; `RegDst` selects the destination register number. The `RegDst` choice and ALU result are passed on in EX/MEM.
- *MEM group (3 bits):* `Branch`, `MemRead`, `MemWrite`. These are used only during the MEM stage (the branch decision may also use the `Zero` flag from EX, passed along in EX/MEM). The remaining bits are passed on to MEM/WB.
- *WB group (2 bits):* `MemtoReg`, `RegWrite`. `MemtoReg` selects between the data-memory value and the ALU result; `RegWrite` enables the register-file write.

The destination register number follows the same route as the result: it is written in ID/EX, EX/MEM and MEM/WB so that at WB the number matches the data being written. This is the fix shown in textbook Figure 4.41: in a naive pipelined load, taking the destination register number from IF/ID at WB would write the load's data into whichever later instruction happens to be in ID at that moment.

=== Worked example: following five instructions through the pipeline

#example(title: "A hazard-free five-instruction pipeline table")[
  Consider the textbook's sequence:
  ```
  lw  $10, 20($1)
  sub $11, $2, $3
  add $12, $4, $5
  lw  $13, 24($1)
  add $14, $5, $6
  ```
  None of the instructions writes a register that a later one reads before write-back, so no stalls are needed. Filling the pipeline table (rows = instructions, columns = clock cycles) gives:

  #ptable(
    ("Instruction", "C1", "C2", "C3", "C4", "C5", "C6", "C7", "C8", "C9"),
    (
      ([#i("lw  $10, 20($1)")], pchip("IF"), pchip("ID"), pchip("EX"), pchip("MEM"), pchip("WB"), [], [], [], []),
      ([#i("sub $11, $2, $3")], [], pchip("IF"), pchip("ID"), pchip("EX"), pchip("MEM"), pchip("WB"), [], [], []),
      ([#i("add $12, $4, $5")], [], [], pchip("IF"), pchip("ID"), pchip("EX"), pchip("MEM"), pchip("WB"), [], []),
      ([#i("lw  $13, 24($1)")], [], [], [], pchip("IF"), pchip("ID"), pchip("EX"), pchip("MEM"), pchip("WB"), []),
      ([#i("add $14, $5, $6")], [], [], [], [], pchip("IF"), pchip("ID"), pchip("EX"), pchip("MEM"), pchip("WB")),
    ),
  )

  Read the table column by column: in cycle C4, `lw $10` is in MEM (reading data memory), `sub` is in EX (using the ALU), `add $12` is in ID (reading registers), and `lw $13` is in IF (fetching). In cycle C5 all five stages are busy — the steady state. In C7 the instruction in WB is `add $12, $4, $5`, so the register file writes register 12 during C7; the write-register number that reaches the WB stage is the one that travelled through EX/MEM and MEM/WB with this instruction, not the `rd` field of whatever is in ID during C7. The sequence takes 9 clock cycles for 5 instructions (5 cycles of fill/drain overhead plus 4 steady-state cycles): 9 cycles, not 5, because the pipeline is not full until C5. With a 200 ps clock that is 1800 ps, versus the 5 × one-instruction times of a single-cycle or multi-cycle implementation.
]

=== Reading pipeline figures

The textbook uses two complementary pictures. A *multiple-clock-cycle diagram* is a table like the one above (rows = instructions, columns = clock cycles, cells = stages); use it whenever a question gives a grid of C1…Cn columns (2009 Q4, 2011 Q4–Q7, 2014 Q4). A *single-clock-cycle diagram* draws the datapath once and highlights the active units and pipeline registers in one cycle (textbook Figures 4.37–4.43); use it for "what is in register X during cycle Y?" questions. Converting between them is a common exam task.

#pitfall[
  The most common pipeline-diagram mistakes: (1) letting an instruction skip a stage or leaving the five columns unaligned; (2) showing two instructions writing the same register in the same cycle (in a legal in-order table only one instruction is in WB per cycle); (3) claiming a stage "reads" a value that is still sitting in IF/ID; (4) forgetting that `sw` and `beq` occupy five cycles too, even though they write no register.
]

#exam-note[
  *Control in the pipeline (Midterm 2026 Part 2 Q2, extended).* If you are asked not just what the 9-bit word means but *where* each bit is used, answer with the three groups: EX uses `RegDst`, `ALUOp1`, `ALUOp0`, `ALUSrc`; MEM uses `Branch`, `MemRead`, `MemWrite`; WB uses `MemtoReg`, `RegWrite`. In the pipelined datapath those bits are stored in ID/EX, then the unused ones are forwarded to EX/MEM and MEM/WB so that each stage receives its own bits in the right cycle.
]

#source-note[Source: §4.6, pp. 286–302 (pipeline registers, Figures 4.35–4.51).]

// ---- 4.7 ----

== 4.7 Data Hazards: Forwarding versus Stalling

A *data dependence* exists when an instruction needs a value produced by an earlier instruction. In the five-stage pipeline a dependence becomes a *data hazard* when the consumer needs the value in a stage that runs before the producer has made the value available. The dependency itself is a property of the program; the hazard is a property of the pipeline timing. That distinction matters: several dependences in a program turn out not to be hazards at all because the value is available in time.

In the pipelined datapath a register value becomes available at different points. The ALU result is computed during EX and is sitting in the EX/MEM pipeline register in the following cycle. By the next cycle it is in MEM/WB. The loaded value from memory is only available at the end of MEM, so it is in MEM/WB during the cycle after MEM. Meanwhile the register file is read in ID. Thus a consumer can obtain the value: (a) from the register file in ID if the producer has already written it back, (b) by *forwarding* (bypassing) the value from EX/MEM or MEM/WB directly to the ALU inputs in EX, or (c) not at all in the next cycle if the producer is a load — in that case one stall is unavoidable.

=== Forwarding paths and the forwarding unit

Forwarding adds two 3:1 multiplexors in the EX stage, one in front of each ALU operand. The multiplexor outputs are called `ForwardA` and `ForwardB`, each controlled by two bits:

#data-table(
  columns: (0.7fr, 1.5fr, 2.2fr),
  header: ("ForwardA / ForwardB", "Source", "When it applies"),
  rows: (
    ("00", "The value read from the register file, carried in ID/EX", "Default: the producer wrote back in time or there is no dependence"),
    ("10", "The result held in EX/MEM (the immediately preceding instruction)", "EX hazard: the producer is now in the MEM stage"),
    ("01", "The result held in MEM/WB (the instruction two places earlier)", "MEM hazard: the producer is now in the WB stage"),
  ),
)

@fig-forwarding sketches the two multiplexors and the forwarding unit. The forwarding unit compares the source register numbers of the instruction currently in EX (`ID/EX.RegisterRs` and `ID/EX.RegisterRt`) against the destination register numbers of the two older instructions that are still in the pipeline (`EX/MEM.RegisterRd` and `MEM/WB.RegisterRd`). Because it uses the destination numbers that travel with each instruction, it works for R-format results, load results (forwarded from MEM/WB) and `addiu` results alike.

#diagram(caption: [Forwarding paths in the EX stage. Each ALU input has a 3:1 multiplexor. Code 00 selects the register-file value that came down in ID/EX; code 10 selects the result from EX/MEM (the producer is one instruction older, currently in MEM); code 01 selects the result from MEM/WB (the producer is two instructions older, currently in WB). The bottom panel lists the forwarding unit's inputs, outputs and match rules; the EX/MEM match has priority over the MEM/WB match so that the newest value wins.])[
  #let srcbox(t, s, mark) = dpbox(t, sub: s, w: 116pt, fill: white, stroke-color: if mark == "10" { g-rust } else if mark == "01" { g-green } else { g-accent })
  #let ar(mark, color) = align(center + horizon)[#text(font: "DejaVu Sans", size: 7pt, weight: "bold", fill: color)[#mark]]
  #grid(
    columns: (1fr,),
    row-gutter: 6pt,
    // Lane A
    table(
      columns: (118pt, 64pt, 108pt, 42pt, 92pt),
      align: horizon,
      inset: (x: 2pt, y: 2.5pt),
      stroke: none,
      srcbox("EX/MEM", "ALU result (forwarding code 10)", "10"), ar("─── 10 ──▶", g-rust), table.cell(rowspan: 3, align: horizon + center, dpbox("MUX A", sub: "3:1 · select = ForwardA", w: 108pt, fill: g-warm, stroke-color: g-rust)), [], [],
      srcbox("ID/EX", "register-file value (code 00)", "00"), ar("─── 00 ──▶", g-accent), [], ar("──▶", g-accent), dpbox("ALU input A", sub: "operand value", w: 92pt, fill: g-accent-soft),
      srcbox("MEM/WB", "result / loaded data (code 01)", "01"), ar("─── 01 ──▶", g-green), [], [],
    ),
    // Lane B
    table(
      columns: (92pt, 42pt, 108pt, 64pt, 118pt),
      align: horizon,
      inset: (x: 2pt, y: 2.5pt),
      stroke: none,
      dpbox("ALU input B", sub: "operand value", w: 92pt, fill: g-accent-soft), ar("◀──", g-accent), table.cell(rowspan: 3, align: horizon + center, dpbox("MUX B", sub: "3:1 · select = ForwardB", w: 108pt, fill: g-warm, stroke-color: g-rust)), ar("◀── 10 ───", g-rust), srcbox("EX/MEM", "ALU result (forwarding code 10)", "10"),
      [], [], [], ar("◀── 00 ───", g-accent), srcbox("ID/EX", "register-file value (code 00)", "00"),
      [], [], [], ar("◀── 01 ───", g-green), srcbox("MEM/WB", "result / loaded data (code 01)", "01"),
    ),
    // Forwarding unit
    block(width: 100%, inset: (x: 7pt, y: 5pt), radius: 2pt, stroke: 0.7pt + g-accent, fill: g-accent-soft)[
      #text(font: "DejaVu Sans", size: 7pt, weight: "bold", fill: g-accent)[Forwarding unit (in EX)] \
      #text(size: 6.8pt)[*Inputs:* EX/MEM.RegWrite, EX/MEM.RegisterRd, MEM/WB.RegWrite, MEM/WB.RegisterRd, ID/EX.RegisterRs, ID/EX.RegisterRt. *Outputs:* ForwardA[1:0] and ForwardB[1:0] drive the two 3:1 MUX select lines. A destination of register 0 (`$zero`) is never forwarded (`RegisterRd ≠ 0` guard). EX/MEM match → 10 has priority; if no EX match, a MEM/WB match → 01; otherwise 00.]
    ],
  )
] <fig-forwarding>

The textbook states the control logic exactly as follows (shown for `ForwardA`; `ForwardB` is identical with `RegisterRt` in place of `RegisterRs`):

```
EX hazard (the producer is in EX/MEM):
if (EX/MEM.RegWrite and (EX/MEM.RegisterRd ≠ 0)
    and (EX/MEM.RegisterRd = ID/EX.RegisterRs)) ForwardA = 10

MEM hazard (the producer is in MEM/WB):
if (MEM/WB.RegWrite and (MEM/WB.RegisterRd ≠ 0)
    and not(EX/MEM.RegWrite and (EX/MEM.RegisterRd ≠ 0)
             and (EX/MEM.RegisterRd = ID/EX.RegisterRs))
    and (MEM/WB.RegisterRd = ID/EX.RegisterRs)) ForwardA = 01
```

The `not(...)` clause in the MEM condition is the *double data hazard* fix. It says: if the newer instruction in EX/MEM also writes this source register, do not forward the older value from MEM/WB; the EX/MEM value is the most recent one and must win. Without this clause, a sequence that writes the same register twice would forward a stale result.

#keypoint[
  Forwarding is not "always choose the pipeline register". It is a three-way choice with a priority: register file (00) unless the immediately preceding instruction writes one of my sources (10), otherwise unless the instruction two back writes one of my sources (01). The guards `RegWrite` and `RegisterRd ≠ 0` prevent forwarding from instructions that do not write a register (stores, branches) and from `$zero`, which must always read as 0.
]

=== Following one producer through the codes

Modify the §4.6 sequence so that `sub $2, $1, $3` is followed by `and $12, $2, $5`, `or $13, $6, $2`, `add $14, $2, $2` and `sw $15, 100($2)`. When `and` is in EX, `sub` is in MEM, so `$2` comes from EX/MEM (*ForwardA = 10, ForwardB = 00* — an EX hazard). When `or` is in EX, `sub` is in WB and `$2` is its `rt` input, so *ForwardA = 00, ForwardB = 01* — a MEM hazard. When `add` is in EX, `sub` has already written back: `add` read `$2` in ID during the same cycle as `sub`'s WB, and the write-first/read-second register file supplied the new value (*00/00*). `sw` likewise reads `$2` after write-back (*00/00*). One producer is therefore an EX hazard, then a MEM hazard, then no hazard, as it advances one stage per cycle.

=== Double data hazard

A two-instruction example shows why priority matters:

```
add $1, $1, $2
add $1, $1, $3
add $1, $1, $4
```

When the third `add` is in EX, the second `add` is in MEM (EX/MEM holds `$1` = old `$1` + `$3`) and the first `add` is in WB (MEM/WB holds `$1` = old `$1` + `$2`). The third instruction needs the *second* result. Both the EX and MEM matching conditions would be true; the `not(EX hazard)` term suppresses the MEM rule, so `ForwardA = ForwardB = 10` and the ALU receives the newer value from EX/MEM. Removing the `not(...)` term would produce the wrong sum — a classic exam trap when you are asked to "write the forwarding condition for this sequence".

=== Load-use data hazard

Forwarding cannot make a value available before it exists. For a load, the data returns from memory at the end of the MEM stage, so the earliest it can be forwarded is the next cycle. Consider:

```
lw  $2, 20($1)
and $4, $2, $5
or  $8, $2, $6
add $9, $4, $2
```

`and` is in EX in cycle C4, the same cycle in which `lw` is in MEM. The ALU of `and` needs `$2` during C4, but `lw`'s word is only read out of memory by the end of C4, so forwarding alone cannot help. The hazard detection unit holds `and` in ID for one cycle (inserting a bubble into EX) and lets it enter EX in C5, when the `lw` data sits in MEM/WB and can be forwarded with code 01. After that single stall, `or` reads `$2` from the register file in C5 (the same cycle `lw` writes it back — write in the first half, read in the second half) and `add` proceeds with no further stalls.

#example(title: "Load-use stall: the pipeline table")[
  The same sequence with one stall cycle marked. The empty EX slot in C4 is the "bubble" — the hardware nullifies the control bits so that stage does no work:

  #ptable(
    ("Instruction", "C1", "C2", "C3", "C4", "C5", "C6", "C7", "C8", "C9"),
    (
      ([#i("lw  $2, 20($1)")], pchip("IF"), pchip("ID"), pchip("EX"), pchip("MEM"), pchip("WB"), [], [], [], []),
      ([#i("and $4, $2, $5")], [], pchip("IF"), pchip("ID"), stallchip("bubble"), pchip("EX"), pchip("MEM"), pchip("WB"), [], []),
      ([#i("or  $8, $2, $6")], [], [], pchip("IF"), stallchip("held"), pchip("ID"), pchip("EX"), pchip("MEM"), pchip("WB"), []),
      ([#i("add $9, $4, $2")], [], [], [], [], pchip("IF"), pchip("ID"), pchip("EX"), pchip("MEM"), pchip("WB")),
    ),
  )

  *How to read it.* In C3, `lw` is in EX and `and` is in ID; the hazard unit sees `ID/EX.MemRead = 1` and `ID/EX.RegisterRt = 2 = IF/ID.RegisterRs`, so it stalls. In C4 the bubble travels into EX while `and` stays in ID and `or` is held in IF. In C5 `and` enters EX and takes `$2` from MEM/WB (code 01), `or` enters ID, and `add` enters IF. Four instructions take 9 cycles instead of the hazard-free 8 (CPI = 9/4 = 2.25): the *first* consumer after a load always waits one extra cycle.
]

The hazard detection unit sits in the ID stage and implements this condition (for the basic pipeline with branches resolved in MEM):

```
if (ID/EX.MemRead and
    ((ID/EX.RegisterRt = IF/ID.RegisterRs) or
     (ID/EX.RegisterRt = IF/ID.RegisterRt)))
  stall the pipeline
```

The stall is implemented by three actions, shown in @fig-hazard: freeze the PC and IF/ID (so the instructions in IF and ID stay put), and zero all nine control bits in ID/EX so the stage that would have received the instruction becomes a nop. The register file keeps working: the consumer re-reads its registers on the retry cycle after the producer's write-back, and the bubble percolates down the pipeline doing nothing.

#diagram(caption: [The two hazard-control rules. Left: load-use hazard detection in the ID stage. A stall is asserted only when the instruction in EX is a load and its destination register (`rt`) matches either source register field of the instruction in ID. Right: forwarding conditions evaluated in EX. An EX/MEM match takes priority; a MEM/WB match applies only if no newer EX/MEM match exists for that source.])[
  #let rulebox(title, body, fill: white, sc: g-accent) = block(width: 100%, inset: (x: 6pt, y: 5pt), radius: 2pt, stroke: (left: 2.2pt + sc, rest: 0.5pt + g-rule), fill: fill)[
    #text(font: "DejaVu Sans", size: 6.9pt, weight: "bold", fill: sc)[#title] \
    #body
  ]
  #grid(
    columns: (1fr, 1fr),
    column-gutter: 8pt,
    [
      #grid(columns: (1fr,), row-gutter: 4pt,
        rulebox("Load-use hazard detection (ID stage)", [
          #text(size: 6.7pt)[Compare the load's destination with both sources of the instruction in ID:]
          #v(1pt)
          #text(size: 6.8pt)[Condition 1: `ID/EX.MemRead` = 1 (EX holds `lw`)]
          #v(1pt)
          #text(size: 6.8pt)[Condition 2a: `ID/EX.RegisterRt = IF/ID.RegisterRs`]
          #v(1pt)
          #text(size: 6.8pt)[Condition 2b: `ID/EX.RegisterRt = IF/ID.RegisterRt`]
        ], fill: g-accent-soft),
        align(center)[#text(font: "DejaVu Sans", size: 8pt, fill: g-accent)[▼  combine: MemRead ∧ (2a ∨ 2b)]],
        rulebox("Stall = 1 → actions", [
          #text(size: 6.8pt)[• Freeze PC (do not fetch a new instruction)] \
          #text(size: 6.8pt)[• Freeze IF/ID (keep the instruction in ID)] \
          #text(size: 6.8pt)[• Zero all 9 control bits in ID/EX → bubble in EX]
        ], fill: g-warm, sc: g-rust),
      )
    ],
    [
      #grid(columns: (1fr,), row-gutter: 4pt,
        rulebox("EX hazard (newest producer: now in EX/MEM)", [
          #text(size: 6.8pt)[`EX/MEM.RegWrite` ∧ (`EX/MEM.RegisterRd` ≠ 0) ∧ (`EX/MEM.RegisterRd` = `ID/EX.RegisterRs`)] \
          #text(size: 6.8pt)[→ *ForwardA = 10*; same test with `RegisterRt` → *ForwardB = 10*]
        ], fill: g-accent-soft),
        rulebox("MEM hazard (older producer: now in MEM/WB)", [
          #text(size: 6.8pt)[`MEM/WB.RegWrite` ∧ (`MEM/WB.RegisterRd` ≠ 0) ∧ (`MEM/WB.RegisterRd` = `ID/EX.RegisterRs`) ∧ ¬(EX hazard on that source)] \
          #text(size: 6.8pt)[→ *ForwardA = 01*; same test with `RegisterRt` → *ForwardB = 01*]
        ], fill: g-green-soft, sc: g-green),
        rulebox("Otherwise", [
          #text(size: 6.8pt)[No match → *ForwardA / ForwardB = 00*: the ALU takes the value read from the register file in ID/EX. `$zero` is never forwarded.]
        ], fill: white, sc: g-muted),
      )
    ],
  )
] <fig-hazard>

=== Hardware fixes beyond forwarding: store data and load-store pairs

Two memory-related cases need extra care because a store's data is read in ID, not in EX.

*Load followed immediately by a store that uses the loaded value as its store data* (memory-to-memory copy):

```
lw $1, 0($2)
sw $1, 4($2)
```

The load produces `$1` at the end of its MEM stage (cycle C4); its value is in MEM/WB during C5. The store needs `$1` as write data when it reaches MEM. With only ALU forwarding and the standard one-cycle load-use stall, the store reads the register file in ID *before* the load writes back, captures the old value in ID/EX, and would write stale data to memory. There are two clean fixes:

- *Add forwarding into the MEM stage.* With no stall, in C5 the store is in MEM while the load is in WB, so route the MEM/WB value to the store's write-data MUX in MEM and the fresh value is written; no stall is needed at all. This is the modification in the textbook's Elaboration. The hazard unit must recognise that a store's matching `rt` is store data handled by this path, and suppress the normal load-use stall for it.
- *Without that path,* stall the store until its ID cycle coincides with the load's WB cycle (write-first, read-second then delivers the new value). That costs two stall cycles because the store must remain in ID until C5 to read `$1`.

*Store followed immediately by a load from the same address:*

```
sw $3, 0($2)
lw $5, 0($2)
```

Here the store is in MEM in C4 and the load is in MEM in C5. The store writes memory at the C4 clock edge; the load reads memory during C5 and therefore sees the new value. No forwarding and no stall are required for same-address store → load in an in-order pipeline, because the memory stage is used in program order. (Reordering a load before an older store to the same address would require address comparison or speculation; in-order execution avoids that problem, which is why load-store disambiguation appears only in §4.10's out-of-order designs.)

#example(title: "Store-to-load check: lw→sw versus sw→lw")[
  #data-table(
    columns: (1.25fr, 1fr, 1fr, 1.15fr, 1.15fr),
    header: ("Pair", "Data needed by", "When load data / store data is ready", "With only EX forwarding", "With MEM-stage forwarding"),
    rows: (
      ("`lw $1,0($2)` then `sw $1,4($2)`", "Store data `$1` at its MEM stage", "Load data in MEM/WB during C5", "Stale value unless the store waits two cycles for WB", "No stall: MEM/WB → store write-data MUX in C5"),
      ("`sw $3,0($2)` then `lw $5,0($2)`", "Load reads the word at 0(`$2`)", "Store writes at end of C4; load reads in C5", "No stall and no forwarding needed (in-order MEM access)", "No stall"),
      ("`lw $2,0($1)` then `sw $3,0($2)`", "Store address `$2` at its EX stage", "Load data in MEM/WB during C5", "Load-use stall (1 cycle) then forward 01 to the ALU (EX) for the address", "Still one stall: address is needed in EX, not MEM"),
    ),
  )
  The third row is the contrast that prevents over-generalising: a MEM-stage forwarding path helps when the loaded value is *store data* (used in MEM), but not when it is a *base address* (used in EX for address calculation); the latter still needs the one-cycle load-use stall followed by ordinary ALU forwarding.
]

=== Software fix: scheduling instructions to avoid stalls

If the hardware cannot remove a stall, the compiler can often move an independent instruction into the delay. The textbook's scheduling example is worth memorising:

```
Before (two load-use stalls):         After scheduling (no stalls):
lw  $t1, 0($t0)                       lw  $t1, 0($t0)
lw  $t2, 4($t0)                       lw  $t2, 4($t0)
add $t3, $t1, $t2   ← load-use        lw  $t4, 8($t0)
sw  $t3, 12($t0)                      add $t3, $t1, $t2
lw  $t4, 8($t0)                       sw  $t3, 12($t0)
add $t5, $t1, $t4   ← load-use        add $t5, $t1, $t4
sw  $t5, 16($t0)                      sw  $t5, 16($t0)
```

In the original order, `add $t3, $t1, $t2` immediately follows `lw $t2` and `add $t5, $t1, $t4` immediately follows `lw $t4`; each costs a load-use stall (13 cycles for seven instructions: 7 + 4 fill + 2 stalls). Moving `lw $t4, 8($t0)` to third position puts an independent instruction between `lw $t2` and `add $t3`, and two between `lw $t4` and `add $t5`, so both stalls vanish: 11 cycles. The move is safe because address 8(`$t0`) differs from the word at 12(`$t0`) written by `sw`, and `$t4` is unused until `add $t5`.

#exam-note[
  *2016 Q1, 2011 Q7, 2009 Q4(b)–(c) — hazard identification and solutions.* For any code sequence, scan it in program order and for each instruction that *reads* a register ask: "which earlier instruction last *wrote* it, and how many instructions apart are they?" Distance 1 with an ALU producer → EX hazard, fixed by forwarding code 10. Distance 2 → MEM hazard, fixed by forwarding code 01. Distance 1 with a load producer → load-use hazard, one stall plus forwarding (unless the code can be rescheduled). A branch that depends on the immediately preceding load or ALU instruction is a data hazard *and* a control hazard — count both. For each hazard the exam asks for a *hardware* solution (forwarding, hazard detection unit, branch prediction, early branch resolution) and a *software* solution (instruction scheduling / reordering, loop unrolling, register renaming to remove name dependences); write them as two separate lists.
]

#pitfall[
  Frequent errors in hazard questions: (1) claiming forwarding removes the load-use stall — it does not, because the data is not ready in EX; (2) forwarding the value from MEM/WB when a newer value exists in EX/MEM (double hazard); (3) forgetting the `RegisterRd ≠ 0` test, which would make every instruction read the old value of `$zero`; (4) thinking `sw`'s data operand is needed in EX — the ALU only computes its address, the data is written in MEM; (5) confusing "distance 1" (EX hazard) with "distance 2" (MEM hazard).
]

#source-note[Source: §4.7, pp. 303–315 (forwarding conditions, load-use detection, Figure 4.59, hardware/software fixes; Elaboration on load-store forwarding).]

// ---- 4.8 ----

== 4.8 Control Hazards

A *control hazard* (also called a branch hazard) arises because the processor does not know the address of the next instruction until a branch or jump is decoded and its condition evaluated. In the basic five-stage pipeline the branch is resolved in the *MEM* stage: during EX the ALU computes the comparison (Zero) and the branch adder computes the target; the branch decision and PC update take effect at the end of MEM. By then three sequential instructions after the branch have been fetched and started down the pipeline (one in IF, one in ID, one in EX). If the branch is taken, all three are on the wrong path and must be turned into no-ops — a *flush* — before they can change any architectural state.

@fig-pipeline already shows the pipeline whose branch resolves in MEM. For the textbook example `beq $1, $3, 7` at address 40, the target is

$ 40 + 4 + 7 times 4 = 72, $

because (i) the base is PC + 4, the instruction *following* the branch, and (ii) the offset counts words and is shifted left by 2. Instructions at 44, 48 and 52 are fetched while the branch is being resolved; if the branch is taken, they are flushed and fetching resumes at 72. The cost of a taken branch is therefore *three lost clock cycles* in the unoptimized pipeline. If the branch is not taken, the sequential instructions continue and no cycles are lost.

=== How to reduce the branch penalty

The textbook presents two basic schemes and one optimization, followed by dynamic prediction and delayed branching. They differ in *when* the branch is resolved and *what the processor guesses* while waiting.

#data-table(
  columns: (1fr, 1.35fr, 0.8fr, 1.75fr),
  header: ("Technique", "Idea", "Taken-branch penalty", "Cost / notes"),
  rows: (
    ("Stall until resolved", "Freeze PC/IF and insert bubbles while the branch is in EX and MEM", "3 cycles (in the basic pipeline)", "Simple; wastes cycles on every branch, taken or not"),
    ("Predict not taken (static)", "Fetch sequentially; if the branch turns out taken, flush the fetched sequential instructions", "3 cycles when wrong (taken); 0 when right", "Only flush logic needed; good for branches that usually fall through; bad for loops"),
    ("Resolve branch in ID", "Move the branch adder and add an equality comparator to ID; flush only the instruction in IF when taken", "1 cycle", "Extra forwarding into the ID equality unit; ALU result before a branch now costs 1 stall, load result 2 stalls"),
    ("Dynamic prediction", "Use run-time history to predict direction; fetch the predicted path (with a branch target buffer for the address)", "0 when correct; 3 (or 1 if resolved in ID) when wrong", "Extra predictor hardware; 1-bit and 2-bit predictors, correlating/tournament predictors"),
    ("Delayed branch", "Instruction in the delay slot always executes; compiler fills the slot usefully", "Hidden if the slot holds useful work", "Changes the ISA; three slot-filling strategies; awkward with deeper/multiple-issue pipelines"),
  ),
)

*Predict not taken.* The processor always fetches the next sequential instruction (PC + 4). A branch is a surprise; when it is resolved as taken, the three wrong-path instructions are flushed and fetching restarts at the target. Compared with stalling on every branch, this helps whenever branches are not taken (and, in loop-laden code, the loop exit branch is the only not-taken one).

*Resolve the branch in ID.* The target adder can be moved into ID because the PC and the immediate are available in IF/ID. The comparison is done in ID by comparing the two register values (for example, XOR the bits and OR the results). Now a taken branch flushes only the one instruction currently being fetched, so the penalty drops from three cycles to one (`IF.Flush` clears the instruction field of IF/ID). The catch, described in the textbook, is that forwarding and hazard detection become more complicated: results must be forwarded to the ID-stage equality unit, an ALU instruction immediately before a branch now needs one stall cycle, and a load immediately before a branch needs two stall cycles (the loaded value appears at the end of MEM, but the branch needs it in ID).

*Dynamic branch prediction.* A predictor records recent branch outcomes and predicts the same direction next time. A *1-bit buffer* remembers only the last outcome; on a 10-iteration loop it mispredicts twice (on exit, and on re-entry on the next pass), giving 80%. A *2-bit predictor* is a saturating counter with four states (11 strong taken, 10 weak taken, 01 weak not taken, 00 strong not taken): taken increments, not taken decrements, and the branch is predicted taken in states 11 and 10. One wrong outcome at loop exit moves 11 to 10 (still "taken"), so the loop mispredicts once per pass, 90%. Larger designs use a *correlating predictor* (history of recent branches) or a *tournament predictor* (two predictors plus a chooser), and a *branch target buffer* caches targets of known branches so predicted-taken fetching starts immediately.

*Delayed branch.* MIPS defines a *branch delay slot*: the instruction after a branch always executes. If the compiler places useful, safe work there, the branch costs nothing extra. The textbook's strategies in decreasing preference: (a) an instruction from *before* the branch (best, if independent); (b) from the *branch target* (when the branch is likely taken, e.g. a loop; copy the target instruction); (c) from the *fall-through* path (when likely not taken). Delayed branching lost favour as pipelines deepened and issued multiple instructions per cycle; *conditional moves* (`movz`, `movn`) are the modern compiler alternative for short branches.

#exam-note[
  *Branch arithmetic and penalties.* Compute a branch target as PC + 4 + (offset × 4); never add the offset to PC alone. Count a taken-branch penalty in *cycles*, not stages: in the basic pipeline it is 3 bubbles; with the branch resolved in ID (and IF.Flush) it is 1 bubble; a correctly predicted branch costs 0. When a question asks "how many cycles does the loop take", count the misprediction cost on the exit iteration and on every entry after the first pass of a 1-bit predictor.
]

=== Worked example: 2009 Q4 in full

#example(title: "2009 Q4 — cycle-by-cycle pipeline table, then hardware and software improvements")[
  The code is

  ```
  lw    $3, 10($4)
  beq   $3, $5, loop
  sw    $9, 0($7)
  addiu $9, $5, 9
  loop: slt $1, $3, $5
  ```

  *(a) Table with no hazard solutions.* Two dependences matter. First, `lw` writes `$3` and the very next instruction `beq` reads `$3`: a *load-use data hazard*. With no forwarding and no hazard mitigation, `beq` cannot read the new `$3` in ID until `lw` has written it back in C5 (the register file writes in the first half of C5 and reads in the second half). `beq` is therefore held in ID during C3 and C4 — *two stall cycles*. Second, when `beq` is taken, the three following instructions (`sw`, `addiu`, and the wrongly fetched `slt`) are on the wrong path; because the basic pipeline resolves the branch in MEM (C7), they are flushed. The loop target is `slt $1, $3, $5`. The taken path is:

  #ptable(
    ("Instruction", "C1", "C2", "C3", "C4", "C5", "C6", "C7", "C8", "C9", "C10", "C11", "C12"),
    (
      ([#i("lw $3, 10($4)")], pchip("IF"), pchip("ID"), pchip("EX"), pchip("MEM"), pchip("WB"), [], [], [], [], [], [], []),
      ([#i("beq $3, $5, loop")], [], pchip("IF"), stallchip("ID: stall"), stallchip("ID: stall"), pchip("ID/read"), pchip("EX"), pchip("MEM"), pchip("WB"), [], [], [], []),
      ([#i("sw $9, 0($7)")], [], [], [], [], pchip("IF"), pchip("ID"), flushchip("EX: flush"), [], [], [], [], []),
      ([#i("addiu $9, $5, 9")], [], [], [], [], [], pchip("IF"), flushchip("ID: flush"), [], [], [], [], []),
      ([#i("loop: slt $1, $3, $5")], [], [], [], [], [], [], flushchip("IF: flush"), pchip("IF"), pchip("ID"), pchip("EX"), pchip("MEM"), pchip("WB")),
    ),
  )

  Reading the table: `beq` is held in ID in C3–C4 while `lw` moves through EX and MEM; in C5 `lw` writes `$3` and `beq` reads it. `beq` is in EX in C6, its branch is decided in MEM in C7, and the three wrong-path instructions are flushed at C7; `slt` is refetched at C8 and writes `$1` at the end of C12. Total: 12 cycles. The useful path is `lw, beq, slt` (3 instructions, ideal $3 + 4 = 7$ cycles), so 5 cycles are lost: 2 stalls + 3 flushed cycles. If not taken, all five execute: ideal $5 + 4 = 9$ plus 2 stalls = 11 cycles.

  *(b) Hardware solutions alone.* Adding forwarding and the hazard detection unit removes the avoidable part of the data stall: the load-use hazard still costs *one* stall (the loaded value is not available for `beq`'s EX in C4), but the second stall disappears. Moving the branch comparison to ID (with `IF.Flush`) reduces the taken-branch loss from three flushed instructions to one, at the cost that the load-use stall before the branch becomes two cycles again. A dynamic predictor that learns the loop branch is taken removes the branch loss entirely when it predicts correctly. The table compares the options for the taken path (ideal 7 cycles):

  #data-table(
    columns: (1.7fr, 0.9fr, 0.9fr, 0.9fr, 1.85fr),
    header: ("Hardware configuration", "Data stall", "Taken flush", "Taken total", "Comment"),
    rows: (
      ("None (baseline table)", "2", "3", "12", "What part (a) shows"),
      ("Forwarding + hazard detection, branch resolved in MEM", "1", "3", "11", "Saves 1 cycle; loaded value forwarded from MEM/WB to `beq`'s ALU in EX"),
      ("Forwarding + hazard detection + branch resolved in ID (IF.Flush)", "2", "1", "10", "Saves 2 cycles; branch needs `$3` in ID so the load-use stall is two cycles"),
      ("Above + dynamic predictor that predicts the loop branch taken", "2", "0", "9", "Best hardware-only result: saves 3 of 12 cycles (25%); mispredictions on loop exit still cost 1 cycle"),
    ),
  )

  *(c) Software solutions alone.* Without hardware changes, the 2-cycle load-use stall disappears only if some independent instruction can be placed between `lw` and `beq`. In this snippet none is legal: `sw` and `addiu` are control-dependent (they must be skipped when the branch is taken) and `slt` also reads `$3`. So straight-line scheduling cannot help here. If the snippet sits inside a larger loop, `$4` and the word at 10(`$4`) are loop-invariant, so the load can be hoisted before the loop, removing both stalls (12 → 10 cycles taken). Software fixes — scheduling, unrolling, register renaming — work only when an independent instruction exists to fill the delay; they complement hardware, not replace it.
]

#pitfall[
  In a branch table do not forget the *wrong-path* instructions: `sw` and `addiu` appear in the table (they were fetched), but when the branch is taken they must be marked flushed, not allowed to reach MEM/WB. Also remember that `beq` reaches the MEM stage before its decision takes effect in the basic pipeline; writing that the branch "is resolved in ID" when the question assumes the unoptimized datapath loses marks.
]

#source-note[Source: §4.8, pp. 316–324 (branch penalty Figures 4.61–4.62, prediction Figures 4.63–4.65, delayed branch Figure 4.64).]

// ---- 4.9 ----

== 4.9 Exceptions

An *exception* is an unexpected event that occurs during execution and requires a change in control flow, such as an arithmetic overflow, an undefined instruction, or a system call. An *interrupt* is an asynchronous event raised by an external device (for example, an I/O request). The textbook's table of the common events and their classification is worth knowing because exam questions often ask you to classify them:

#data-table(
  columns: (1.9fr, 0.95fr, 2.5fr),
  header: ("Event", "Class", "Cause / example"),
  rows: (
    ("I/O device request", "External interrupt", "A peripheral needs service; arrives asynchronously with respect to the program"),
    ("Invoking an operating-system service", "Internal exception", "A `syscall` instruction deliberately transfers control to the OS"),
    ("Arithmetic overflow", "Internal exception", "An ALU operation produces a result too large for 32 bits (detected in EX)"),
    ("Using an undefined instruction", "Internal exception", "The opcode (or funct field) does not name a legal instruction (detected in ID)"),
    ("Hardware malfunction", "Either exception or interrupt", "Depends on whether the fault is internal to the processor or external"),
  ),
)

=== How MIPS handles exceptions

The processor records *where* the exception occurred and *why*, then transfers control to a fixed OS entry point. MIPS uses the *exception program counter* (EPC), a 32-bit register receiving the address of the offending instruction, and the *Cause* register, whose field encodes the reason (the textbook uses 5 bits: 10 = undefined instruction, 12 = arithmetic overflow). Control transfers to `0x8000 0180` in this single-entry-point scheme; the OS reads Cause, acts, and can restart from EPC.

An alternative to a status register is *vectored interrupts*: the address at which the handler starts depends on the cause. In the textbook's MIPS example the undefined-instruction vector is `0x8000 0000` and the arithmetic-overflow vector is `0x8000 0180`; the two addresses are 32 bytes (eight instructions) apart, giving the OS a small amount of space at each vector before it must jump to a longer handler.

=== Exceptions in the pipelined processor

In a pipeline, an exception is handled like a *control hazard*: the faulting instruction and everything younger than it must be prevented from changing architectural state, and fetching must restart at the handler. The textbook's MIPS implementation recognizes two exceptions: undefined instruction (in ID) and arithmetic overflow (in EX). Three flush signals, shown in @fig-exceptions, do the work:

- *IF.Flush* clears the instruction field of IF/ID, turning the instruction being fetched into a nop.
- *ID.Flush* is ORed with the stall signal from the hazard detection unit and zeroes the control bits in ID/EX, turning the instruction in ID into a nop.
- *EX.Flush* zeroes the control bits entering EX/MEM, so the instruction in EX — the one that detected the exception — cannot write memory or a register in a later stage.

Older instructions (already in MEM or WB) are allowed to complete; this makes the exception *precise*: the state seen by the handler is exactly the state after all instructions before the faulting one, and none after it. The EPC saves *PC + 4*, the address of the instruction after the faulting one, so the handler must subtract 4 to find the offending instruction. The PC-source MUX gains a third data input, `0x8000 0180`, selected when an exception is detected. In the textbook's timing, overflow is detected in EX (where the ALU is) — early enough that EX.Flush prevents the bad result from being written back, which is essential because otherwise `add $1, $2, $1` would overwrite the very operand (`$1`) that caused the overflow.

#diagram(caption: [Exception handling in the pipelined datapath. The PC-source MUX gains the handler address `0x8000 0180` as an extra input. If an instruction in EX overflows, EX.Flush suppresses its control bits while IF.Flush and ID.Flush turn the younger instructions in IF and ID into nops; older instructions finish. EPC captures PC + 4 and Cause records the reason so the operating system can diagnose the fault and restart.])[
  #grid(
    columns: (1fr,),
    row-gutter: 6pt,
    grid(
      columns: (auto, 1fr, auto, 1fr, auto),
      align: horizon,
      dpbox("PC-source MUX", sub: "PC + 4 · branch target · 0x8000 0180hex", w: 160pt, fill: g-warm, stroke-color: g-rust),
      parrow("→", size: 11pt),
      dpbox("PC", sub: "new fetch address", w: 68pt),
      parrow("→", size: 11pt),
      dpbox("IF → ID → EX → MEM → WB", sub: "older instructions finish; younger ones must not write state", w: 172pt),
    ),
    grid(
      columns: (1fr, 1fr, 1fr, 1fr, 1fr),
      column-gutter: 4pt,
      block(width: 100%, inset: 4pt, radius: 2pt, stroke: 0.6pt + g-rust, fill: g-warm)[
        #text(font: "DejaVu Sans", size: 6.7pt, weight: "bold", fill: g-rust)[IF · IF.Flush] \
        #text(size: 6.4pt)[zero the instruction field of IF/ID → fetched instruction becomes nop]
      ],
      block(width: 100%, inset: 4pt, radius: 2pt, stroke: 0.6pt + g-rust, fill: g-warm)[
        #text(font: "DejaVu Sans", size: 6.7pt, weight: "bold", fill: g-rust)[ID · ID.Flush] \
        #text(size: 6.4pt)[ORed with stall; zero control bits in ID/EX → instruction becomes nop]
      ],
      block(width: 100%, inset: 4pt, radius: 2pt, stroke: 0.6pt + g-rust, fill: g-warm)[
        #text(font: "DejaVu Sans", size: 6.7pt, weight: "bold", fill: g-rust)[EX · EX.Flush] \
        #text(size: 6.4pt)[zero control bits into EX/MEM → faulting instruction cannot write memory/register]
      ],
      block(width: 100%, inset: 4pt, radius: 2pt, stroke: 0.6pt + g-rule, fill: white)[
        #text(font: "DejaVu Sans", size: 6.7pt, weight: "bold", fill: g-muted)[MEM · completes] \
        #text(size: 6.4pt)[older instruction finishes its memory access normally]
      ],
      block(width: 100%, inset: 4pt, radius: 2pt, stroke: 0.6pt + g-rule, fill: white)[
        #text(font: "DejaVu Sans", size: 6.7pt, weight: "bold", fill: g-muted)[WB · completes] \
        #text(size: 6.4pt)[older instruction writes back; no younger write occurs]
      ],
    ),
    grid(
      columns: (1fr, 1fr, 1fr),
      column-gutter: 5pt,
      block(width: 100%, inset: 5pt, radius: 2pt, stroke: 0.65pt + g-accent, fill: g-accent-soft)[
        #align(center)[#text(font: "DejaVu Sans", size: 6.9pt, weight: "bold", fill: g-accent)[EPC (32-bit register)] \ #text(size: 6.5pt)[saves PC + 4; e.g. for `add` at 0x4C, EPC ← 0x50; the handler subtracts 4]]
      ],
      block(width: 100%, inset: 5pt, radius: 2pt, stroke: 0.65pt + g-accent, fill: g-accent-soft)[
        #align(center)[#text(font: "DejaVu Sans", size: 6.9pt, weight: "bold", fill: g-accent)[Cause register] \ #text(size: 6.5pt)[records the reason: 10 = undefined instruction, 12 = arithmetic overflow]]
      ],
      block(width: 100%, inset: 5pt, radius: 2pt, stroke: 0.65pt + g-rule, fill: white)[
        #align(center)[#text(font: "DejaVu Sans", size: 6.9pt, weight: "bold", fill: g-ink)[OS entry point] \ #text(size: 6.5pt)[0x8000 0180hex for overflow and the single-entry scheme; vectored: undefined instruction at 0x8000 0000hex]]
      ],
    ),
  )
] <fig-exceptions>

#example(title: "Exception in a pipelined computer (textbook Figure 4.67)")[
  The sequence is

  ```
  0x40  sub  $11, $2, $4
  0x44  and  $12, $2, $5
  0x48  or   $13, $2, $6
  0x4C  add  $1, $2, $1      # arithmetic overflow
  0x50  slt  $15, $6, $7
  0x54  lw   $16, 50($7)
  ```

  The handler begins at `0x8000 0180` with `sw $26, 1000($0)`. Trace the pipeline:

  #data-table(
    columns: (0.45fr, 2.2fr, 2.6fr),
    header: ("Clock", "What each stage holds / does", "Exception action"),
    rows: (
      ("C4", "`add` is fetched (IF); `or` in ID; `and` in EX; `sub` in MEM", "—"),
      ("C5", "`add` in ID (decoded); `slt` fetched (IF); `or` in EX; `and` in MEM; `sub` in WB", "Earlier instructions proceed normally"),
      ("C6", "`add` in EX — ALU detects overflow; `slt` in ID; `lw` in IF", "EPC ← 0x50 (PC + 4); Cause ← overflow code; PC ← 0x8000 0180; IF/ID and ID/EX controls zeroed, EX.Flush asserted: `lw`, `slt`, `add` become bubbles; `$1` is not overwritten"),
      ("C7", "First handler instruction `sw $26, 1000($0)` is fetched from 0x8000 0180", "Earlier `or`/`and` finish; the faulting and younger instructions are gone"),
    ),
  )

  The key observation in the textbook is that `add $1, $2, $1` writes `$1`, one of the registers that caused the overflow. Detecting the overflow in EX and flushing the instruction in EX prevents that write, so the handler can inspect the original `$1`; after handling, the OS can restart the instruction from the saved `PC − 4`. If overflow were only detected in WB, the register would already be corrupted.
]

#exam-note[
  *How exceptions can be asked.* Four facts earn most marks: (1) the hardware saves PC + 4 in EPC, so the handler subtracts 4 to find the offending instruction; (2) the handler entry is `0x8000 0180` (vectored undefined-instruction vector: `0x8000 0000`); (3) an exception is a control hazard handled by `IF.Flush`, `ID.Flush` and `EX.Flush` while older instructions complete; (4) overflow is detected in EX, so EX.Flush stops the faulting instruction writing its result. Also classify external I/O requests as interrupts and `syscall`, overflow and undefined instructions as internal exceptions.
]

#pitfall[
  Common exception errors: storing the faulting PC rather than PC + 4 in EPC (or forgetting the −4 on return); flushing the *older* instructions along with the younger ones; letting the overflow result reach WB; confusing exceptions (synchronous, internal) with interrupts (asynchronous, external); and writing that the handler starts at 0x8000 0000 for overflow (that is the undefined-instruction vector; overflow uses 0x8000 0180).
]

#source-note[Source: §4.9, pp. 325–331 (exception classification table, Cause/EPC, vectored addresses, Figures 4.66–4.67).]

// ---- 4.10 ----

== 4.10 Parallelism via Instructions

Pipelining exploits *instruction-level parallelism* (ILP): independent instructions that are adjacent in the program can overlap. Section 4.10 asks how far that idea can be pushed. The textbook names two primary methods. The first is to make the pipeline *deeper* (split slow stages, e.g., split the washer into wash, rinse and spin steps in the laundry analogy) so that more operations are in flight and the clock can be shorter; this requires rebalancing the stages and adds overhead. The second is *multiple issue*: replicate the internal components so the processor launches more than one instruction in every pipeline stage, i.e., several instructions per clock cycle. The general term for either approach to getting more than one instruction per cycle is ILP; the specific hardware style with several instructions issued together is called multiple issue.

Multiple issue lets the instruction execution rate exceed the clock rate: CPI can be *less than 1*, so it becomes natural to speak of *IPC* (instructions per clock cycle), where $ "IPC" = 1 \/ "CPI" $. A 4 GHz processor issuing four instructions per cycle has a peak rate of 16 billion instructions per second, a best-case CPI of 0.25 and IPC of 4; with a five-stage pipeline it has up to 20 instructions in execution at once. High-end microprocessors attempt to issue three to six instructions per clock cycle; even moderate designs aim at a peak IPC of 2. In practice, dependences mean real programs rarely sustain those peaks.

=== Static versus dynamic multiple issue

#data-table(
  columns: (1fr, 1.5fr, 1.5fr),
  header: ("Question", "Static multiple issue", "Dynamic multiple issue"),
  rows: (
    ("Who decides which instructions issue together?", "The compiler, at compile time: it groups instructions into an *issue packet*, viewed as one wide instruction with several operations (hence *VLIW*, Very Long Instruction Word)", "The processor, at run time: the hardware examines the instruction stream and issues as many ready instructions as fit (in the simplest superscalar, in order)"),
    ("Who handles data and control hazards?", "Mostly the compiler: static branch prediction, code scheduling, inserting no-ops, avoiding dependences inside a packet", "Mostly the hardware: hazard detection, forwarding, branch prediction, dynamic scheduling (out-of-order execution)"),
    ("What happens on different implementations?", "Code is tied to the issue width and latency assumptions; code may need recompilation to run well (or at all) on another model", "Compiled code runs correctly on any implementation of the ISA; the hardware hides issue width and pipeline differences"),
    ("Typical names", "VLIW, static superscalar, two-issue MIPS", "Superscalar (often dynamic pipeline scheduling with speculation)"),
  ),
)

=== Speculation

*Speculation* lets execution proceed on a guess about an outcome — most often a branch direction, or that a load and a store access different addresses — so independent work starts earlier. Because the guess can be wrong, every scheme needs a way to *check* the guess and to *roll back* speculative effects. Compiler speculation inserts check and fix-up instructions; hardware speculation buffers results (in a reorder buffer) and commits them only when they are known to be non-speculative, flushing on a misprediction. Speculation also complicates exceptions: a speculative instruction may fault when it should not (or vice versa), so hardware buffers the exception until commit. It helps only when guesses are accurate.

=== Static multiple issue: a two-issue MIPS example

Consider a static two-issue MIPS in which the first slot holds an integer ALU or branch instruction and the second holds a load or store (the style of some embedded MIPS cores). Two instructions are fetched per cycle (64 bits) and paired on a 64-bit boundary with the ALU/branch first; an unusable slot is filled with a nop.

The hardware cost is extra ports and units: two more register read ports (two for the ALU plus two for a store) and one more write port (ALU result plus load data), a separate adder for data-transfer effective addresses, and a 64-bit fetch path. Hazards also increase: the compiler must avoid dependences *within* a pair, and a load has a *use latency* of one clock cycle, so the next two instructions cannot use its result without stalling; even an ALU result cannot be paired with its consumer.

#example(title: "Static two-issue scheduling of a loop")[
  The textbook loop is

  ```
  Loop: lw    $t0, 0($s1)       # $t0 = array element
        addu  $t0, $t0, $s2     # add scalar in $s2
        sw    $t0, 0($s1)       # store result
        addi  $s1, $s1, -4      # move pointer
        bne   $s1, $zero, Loop  # continue
  ```

  *(a) Without unrolling,* the best schedule needs 4 clocks per iteration for 5 instructions (only 5 of 8 issue slots filled): CPI $= 4\/5 = 0.8$, IPC $= 1.25$ versus the best case CPI 0.5, IPC 2.0. `lw` issues first; the dependent `addu` and `sw` cannot follow immediately because of load use latency; independent `addi` is moved beside a later instruction. Multiple issue alone is not enough — the compiler must schedule.

  *(b) With loop unrolling,* the compiler makes four copies of the body, removes redundant loop overhead, and *renames registers* — the four iterations use `$t0`, `$t1`, `$t2`, `$t3`, removing *antidependences* (name dependences caused only by register reuse). After scheduling, 12 of the 14 instructions execute in pairs: four iterations in 8 clocks (2 per iteration), CPI $= 8 \/ 14 = 0.57$ (IPC $approx 1.75$), nearly double the scheduled single-iteration loop — at the cost of extra temporary registers and code size. The compiler does the work; the hardware just executes wide packets.
]

=== Dynamic multiple issue: superscalar processors

Dynamic multiple-issue processors are called *superscalar*. In the simplest form, instructions issue in order, but the hardware decides at run time whether zero, one or several can issue in a cycle. Unlike VLIW, compiled code runs correctly on any implementation because the hardware enforces correctness.

The more ambitious form adds *dynamic pipeline scheduling* (textbook Figure 4.72): an instruction fetch-and-issue unit, several functional units (integer, floating point, load-store) with buffers called *reservation stations*, and a commit unit whose buffer is the *reorder buffer*. Reservation stations hold operands until ready; results are broadcast to waiting stations and to the commit unit, which performs register renaming in hardware. Instructions execute *out of order* (a blocked instruction does not stop later independent ones) but commit *in order*, so precise exceptions remain possible. This is extended with hardware speculation: the processor predicts branches and executes along the predicted path, and in-order commit keeps wrong-path results invisible until the branch resolves; modern designs also speculate load addresses. The textbook gives three reasons for dynamic scheduling: (1) some stalls are unpredictable (cache misses), and scheduling hides them; (2) dynamic branch prediction means the instruction order is unknown at compile time; (3) the best static schedule depends on latency and issue width, which vary across implementations, so hardware scheduling keeps one binary fast on many processors.

=== The limits of ILP and the energy lesson

Despite processors able to issue four to six instructions per clock, few applications sustain more than two per clock. The textbook's limits are (1) true data dependences and imperfect dependence knowledge (pointer aliasing forces the compiler or hardware to assume a dependence; unpredictable branches hide available parallelism), and (2) cache-miss stalls, which limit the ILP available to hide them. Deeper pipelining, multiple issue and speculation also cost energy: after the power wall, designers moved to multiple simpler cores per chip for more performance per joule (textbook Figure 4.73).

#exam-note[
  *How §4.10 appears in questions.* Mostly calculations and definitions: CPI < 1 and IPC = 1/CPI; a 4-issue 4 GHz CPU peaks at 16 billion instructions/s; two-issue loop CPI = clocks/instructions (4/5 = 0.8); unrolling needs register renaming; static (compiler/VLIW) versus dynamic (hardware/superscalar) issue; speculation needs rollback and complicates exceptions. The toolkit beyond pipelining: scheduling/unrolling, multiple issue, branch prediction, and locality (next chapter).
]

#pitfall[
  Common §4.10 errors: saying multiple issue reduces the latency of one instruction (it increases throughput, not single-instruction latency); counting nops as useful instructions when computing CPI (the textbook computes CPI as clocks divided by useful instructions, so nops make CPI look worse — do not count them as useful, or you inflate performance); unrolling without register renaming (leaves name dependences that block scheduling); and claiming VLIW code is portable across issue widths (it is not).
]

#source-note[Source: §4.10, pp. 332–343 (ILP, speculation, static two-issue MIPS, loop unrolling, dynamic scheduling, limits, energy).]

// ---- Exam focus ----

== Exam focus

#data-table(
  columns: (1.05fr, 4.15fr),
  header: ("Exam question", "Where the answer is built (key deliverable)"),
  rows: (
    ("2009 Q2", "§4.4, *multi-cycle rationale*: shorter clock; variable cycles per instruction; hardware reuse. Add the CPI > 1 trade-off."),
    ("2009 Q3", "§4.3, *adjacent MUXes*: list each MUX's inputs per instruction class; series MUXes collapse, MUXes feeding different destinations do not."),
    ("2009 Q4(a)", "§4.8, *full worked table*: 2 load-use stall cycles, then 3 flushed wrong-path instructions in MEM; 12 cycles taken, 11 not taken."),
    ("2009 Q4(b)–(c)", "§4.8, *improvement table*: forwarding + hazard detection (→ 11); branch in ID with `IF.Flush` (→ 10); dynamic prediction (→ 9); software scheduling impossible in this snippet."),
    ("2011 Q4–Q7", "§4.5 *pipeline table exam-note*: single-cycle = one column per instruction; multi-cycle = consecutive non-overlapping cycles; pipelined = staggered rows; then name hazards and give hardware/software fixes."),
    ("2014 Q4(a)–(d)", "Same conventions as 2011 Q4–Q7; part (d) adds forwarding, hazard detection and branch handling, then report cycles and CPI."),
    ("2016 Q1", "§4.7 *hazard exam-note*: write a program containing a load-use/data hazard, a control hazard and (if asked) a structural hazard; label each; give one hardware and one software fix."),
    ("2017 Q1(a)–(b)", "§4.3, *shift-left-2*: word offset → byte offset (×4), free wiring, larger reach; base is PC + 4; removing it needs byte offsets (smaller reach) or an ALU shift."),
    ("Midterm 2026 P2 Q1", "§4.3–§4.4, *one memory or two*: same-cycle instruction fetch + data access forces separate instruction and data memories."),
    ("Midterm 2026 P2 Q2", "§4.4, *9-bit control word*: 290 = 100100010₂ → RegDst=1, ALUSrc=0, MemtoReg=0, RegWrite=1, MemRead=0, MemWrite=0, Branch=0, ALUOp=10 → R-format."),
  ),
)

#keypoint[
  *Numbers and orders.* 9-bit word MSB→LSB: RegDst, ALUSrc, MemtoReg, RegWrite, MemRead, MemWrite, Branch, ALUOp1, ALUOp0. R-format = 100100010₂ = 290; lw = 011110000₂ = 240; sw = 010001000₂ = 136 and beq = 000000101₂ = 5 (X as 0). ALU control: AND 0000, OR 0001, add 0010, subtract 0110, slt 0111. ALUOp: 00 add, 01 subtract, 10 funct. Forwarding: 00 register file, 10 EX/MEM, 01 MEM/WB. Exceptions: EPC = PC + 4; entry 0x8000 0180hex; overflow in EX; Cause 10 undefined, 12 overflow.
]

#keypoint[
  *Pipeline counting recipe.* Ideal cycles for $N$ useful instructions with no hazards: $N + 4$. Add 1 per load-use stall, the taken-branch penalty per taken branch (3 basic, 1 if resolved in ID, 0 if correctly predicted), and structural stalls. CPI = total cycles ÷ useful instructions (exclude flushed wrong-path instructions). Textbook clocks: 800 ps single-cycle, 200 ps pipelined.
]

#pitfall[
  Three classic slips: (1) the 9-bit word's branch bit is `Branch`; `PCSrc = Branch ∧ Zero` is derived. (2) Load-use still costs one stall with forwarding, and two before a branch resolved in ID. (3) Pipelining improves throughput, not latency; unbalanced stages cap the ideal speed-up at 4× here.
]

#source-note[Question references: `data/extraction/coa/exam-transcriptions.md` (Finals 2009, 2011/2012, 2014, 2016, 2017; Midterm 2026 Parts 1–2).]
