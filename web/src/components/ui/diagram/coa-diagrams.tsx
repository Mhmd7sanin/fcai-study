import type { ReactNode } from "react";

/**
 * Native in-app diagrams for COA explanations (Ch1 performance, Ch2 MIPS
 * encoding, Ch4 pipeline/datapath, Ch5 cache). Same fence mechanism as the
 * OS presets; bit-field bars use the generic ```bits fence as well.
 */

function Formula({ children, tone = "navy" }: { children: ReactNode; tone?: "navy" | "rust" | "moss" }) {
  const tones = {
    navy: "border-navy/30 bg-navy-wash text-navy",
    rust: "border-rust/35 bg-rust-wash text-rust",
    moss: "border-moss/35 bg-moss-wash text-moss",
  } as const;
  return (
    <div className={`rounded-md border px-2.5 py-1.5 text-center text-[11.5px] font-semibold ${tones[tone]}`}>
      {children}
    </div>
  );
}

function CpuTime() {
  return (
    <div className="space-y-1.5">
      <Formula>CPU time = Instruction count × CPI × Cycle time</Formula>
      <div className="grid grid-cols-2 gap-1.5">
        <Formula tone="rust">CPI = clock cycles ÷ instruction count</Formula>
        <Formula tone="moss">Cycle time = 1 ÷ clock rate</Formula>
      </div>
      <p className="text-center text-[9.5px] text-muted-foreground">
        Equivalently CPU time = IC × CPI ÷ clock rate — fewer instructions alone does not mean faster.
      </p>
    </div>
  );
}

function Amdahl() {
  return (
    <div className="space-y-1.5">
      <Formula tone="rust">Speedup = 1 ÷ ((1 − f) + f ÷ s)</Formula>
      <div className="flex h-5 overflow-hidden rounded border border-rule-strong">
        <div className="flex items-center justify-center bg-rust/75 text-[8.5px] font-bold text-white" style={{ width: "40%" }}>
          serial 1−f
        </div>
        <div className="flex items-center justify-center bg-moss/75 text-[8.5px] font-bold text-white" style={{ width: "60%" }}>
          parallel fraction f
        </div>
      </div>
      <p className="text-center text-[9.5px] text-muted-foreground">
        Even with infinite processors (s → ∞), speedup is capped at 1 ÷ (1 − f): the serial fraction dominates.
      </p>
    </div>
  );
}

function FieldBar({ fields }: { fields: Array<[string, number, string?]> }) {
  const total = fields.reduce((a, [, b]) => a + b, 0);
  return (
    <div className="flex overflow-hidden rounded border border-navy/30">
      {fields.map(([name, bits, value], i) => (
        <div
          key={i}
          style={{ width: `${(bits / total) * 100}%` }}
          className={`border-r border-white/60 px-1 py-1 text-center last:border-r-0 ${i % 2 ? "bg-navy/10" : "bg-navy-wash"}`}
        >
          <p className="text-[9px] font-bold leading-tight text-navy">{name}</p>
          <p className="font-mono text-[8.5px] leading-tight text-muted-foreground">{bits}b</p>
          {value ? <p className="truncate font-mono text-[8px] font-semibold text-rust">{value}</p> : null}
        </div>
      ))}
    </div>
  );
}

function MipsFormats() {
  return (
    <div className="space-y-2">
      {([
        ["R", [["op", 6], ["rs", 5], ["rt", 5], ["rd", 5], ["shamt", 5], ["funct", 6]]],
        ["I", [["op", 6], ["rs", 5], ["rt", 5], ["immediate", 16]]],
        ["J", [["op", 6], ["address", 26]]],
      ] as const).map(([kind, fields]) => (
        <div key={kind}>
          <p className="mb-0.5 text-[9.5px] font-bold text-ink-soft">{kind}-format</p>
          <FieldBar fields={fields as unknown as Array<[string, number]>} />
        </div>
      ))}
      <p className="text-center text-[9.5px] text-muted-foreground">All MIPS instructions are exactly 32 bits; the opcode decides the format.</p>
    </div>
  );
}

function Pipeline() {
  const stages = ["IF", "ID", "EX", "MEM", "WB"];
  return (
    <div className="space-y-1.5">
      <div className="flex justify-center gap-1">
        {stages.map((s, i) => (
          <div key={s} className="flex items-center gap-1">
            <span className="rounded-md border border-navy/30 bg-navy-wash px-2.5 py-1.5 text-[11px] font-bold text-navy">{s}</span>
            {i < stages.length - 1 ? <span className="text-muted-foreground">→</span> : null}
          </div>
        ))}
      </div>
      <div className="grid grid-cols-5 gap-1 text-center text-[8.5px] text-muted-foreground">
        {["fetch", "decode / reg read", "execute / ALU", "data memory", "write back"].map((x) => (
          <span key={x}>{x}</span>
        ))}
      </div>
      <p className="text-center text-[9.5px] text-muted-foreground">
        Pipelining overlaps five instructions — it raises throughput, not the latency of one instruction.
      </p>
    </div>
  );
}

function HazardForwarding() {
  return (
    <div className="space-y-1.5">
      <div className="grid grid-cols-6 gap-0.5 text-center text-[8.5px] font-bold">
        {["lw", "IF", "ID", "EX", "MEM", "WB"].map((s, i) => (
          <span key={i} className="rounded bg-navy-wash py-1 text-navy">{s}</span>
        ))}
        {["and", "IF", "ID", "stall", "EX", "MEM"].map((s, i) => (
          <span key={`a${i}`} className={`rounded py-1 ${s === "stall" ? "bg-rust/80 text-white" : "bg-moss-wash text-moss"}`}>{s}</span>
        ))}
      </div>
      <Formula tone="moss">Forwarding: EX/MEM → EX and MEM/WB → EX bypass the register file</Formula>
      <p className="text-center text-[9.5px] text-muted-foreground">
        A load-use hazard still needs one stall: the loaded value is available only after MEM, so it is forwarded from MEM/WB.
      </p>
    </div>
  );
}

function Datapath() {
  const blocks = ["Instruction memory", "Registers", "ALU", "Data memory"];
  return (
    <div className="space-y-1.5">
      <div className="flex flex-wrap items-center justify-center gap-1">
        {blocks.map((b, i) => (
          <div key={b} className="flex items-center gap-1">
            <span className="rounded-md border border-navy/30 bg-navy-wash px-2 py-1.5 text-[10px] font-bold text-navy">{b}</span>
            {i < blocks.length - 1 ? <span className="text-muted-foreground">→</span> : null}
          </div>
        ))}
      </div>
      <p className="text-center text-[9.5px] text-muted-foreground">
        PC feeds instruction memory; the branch adder computes PC + 4 + (sign-extended offset ≪ 2) in parallel.
      </p>
    </div>
  );
}

function CacheFlow() {
  return (
    <div className="space-y-1.5">
      <FieldBar fields={[["tag", 18], ["index / set", 10], ["block offset", 4]]} />
      <div className="flex flex-wrap items-center justify-center gap-1">
        <span className="rounded-md border border-navy/30 bg-navy-wash px-2 py-1 text-[10px] font-bold text-navy">index selects set</span>
        <span className="text-muted-foreground">→</span>
        <span className="rounded-md border border-navy/30 bg-navy-wash px-2 py-1 text-[10px] font-bold text-navy">compare tags + valid</span>
        <span className="text-muted-foreground">→</span>
        <span className="rounded-md border border-moss/40 bg-moss-wash px-2 py-1 text-[10px] font-bold text-moss">hit: return word</span>
        <span className="text-muted-foreground">/</span>
        <span className="rounded-md border border-rust/40 bg-rust-wash px-2 py-1 text-[10px] font-bold text-rust">miss: fetch block</span>
      </div>
      <Formula tone="rust">AMAT = Hit time + Miss rate × Miss penalty</Formula>
    </div>
  );
}

export const COA_DIAGRAM_CAPTIONS: Record<string, string> = {
  "coa-cpu-time": "CPU performance equation",
  "coa-amdahl": "Amdahl's law",
  "coa-mips-formats": "MIPS instruction formats",
  "coa-pipeline": "The five pipeline stages",
  "coa-hazard": "Load-use hazard, stall and forwarding",
  "coa-datapath": "Single-cycle datapath flow",
  "coa-cache": "Cache address fields and lookup",
};

export const COA_DIAGRAMS: Record<string, () => ReactNode> = {
  "coa-cpu-time": CpuTime,
  "coa-amdahl": Amdahl,
  "coa-mips-formats": MipsFormats,
  "coa-pipeline": Pipeline,
  "coa-hazard": HazardForwarding,
  "coa-datapath": Datapath,
  "coa-cache": CacheFlow,
};
