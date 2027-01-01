import type { ReactNode } from "react";

/**
 * Native in-app diagrams for OS explanations.
 * Each preset is a compact, theme-aware HTML/SVG figure referenced from a
 * markdown fence:  ```visual\n os-process-states\n```.
 * They are intentionally simple box/arrow drawings — the detailed traces and
 * pseudocode stay in the question's model answer.
 */

type Tone = "navy" | "rust" | "moss" | "gold" | "plain";

const TONE_CLASS: Record<Tone, string> = {
  navy: "border-navy/35 bg-navy-wash text-navy",
  rust: "border-rust/40 bg-rust-wash text-rust",
  moss: "border-moss/40 bg-moss-wash text-moss",
  gold: "border-gold/50 bg-gold-wash text-navy",
  plain: "border-rule-strong bg-surface text-ink",
};

function Box({
  title,
  sub,
  tone = "plain",
  className = "",
}: {
  title: ReactNode;
  sub?: ReactNode;
  tone?: Tone;
  className?: string;
}) {
  return (
    <div className={`rounded-md border px-2 py-1.5 text-center ${TONE_CLASS[tone]} ${className}`}>
      <p className="text-[11px] font-semibold leading-tight">{title}</p>
      {sub ? <p className="mt-0.5 text-[9.5px] leading-snug text-muted-foreground">{sub}</p> : null}
    </div>
  );
}

function ArrowLabel({ children, dir = "right" }: { children: ReactNode; dir?: "right" | "down" }) {
  if (dir === "down") {
    return (
      <div className="flex flex-col items-center text-muted-foreground">
        <span className="text-[8.5px] leading-tight">{children}</span>
        <span className="text-sm leading-none">↓</span>
      </div>
    );
  }
  return (
    <div className="flex flex-col items-center px-0.5 text-muted-foreground">
      <span className="text-[8.5px] leading-tight">{children}</span>
      <span className="text-sm leading-none">→</span>
    </div>
  );
}

function DualMode() {
  return (
    <div className="space-y-1">
      <Box tone="rust" title="User mode (mode bit = 1)" sub="user programs · non-privileged instructions" />
      <div className="flex items-center justify-center gap-1.5 text-[9.5px] text-muted-foreground">
        <span className="h-px w-6 bg-rule-strong" />
        <span>syscall / interrupt / trap → bit 0</span>
        <span className="h-px w-6 bg-rule-strong" />
      </div>
      <Box tone="navy" title="Kernel mode (mode bit = 0)" sub="OS kernel · privileged instructions · hardware access" />
      <div className="text-center text-[9.5px] text-muted-foreground">
        ↑ return from the trap / interrupt handler restores user mode
      </div>
    </div>
  );
}

function StorageHierarchy() {
  const tiers: Array<[string, string, string]> = [
    ["Registers", "< 1 ns · bytes", "w-2/5"],
    ["Cache", "~1–2 ns · MB", "w-3/5"],
    ["Main memory", "~100 ns · GB", "w-4/5"],
    ["SSD", "~100 µs · TB", "w-11/12"],
    ["Magnetic disk", "~10 ms · TB", "w-full"],
  ];
  return (
    <div>
      <div className="flex flex-col items-center gap-1">
        {tiers.map(([name, note, w], i) => (
          <div key={name} className={`${w} rounded-md border px-2 py-1 ${TONE_CLASS[i < 2 ? "rust" : i < 3 ? "navy" : "plain"]}`}>
            <div className="flex items-center justify-between gap-2">
              <span className="text-[10.5px] font-semibold">{name}</span>
              <span className="text-[9px] text-muted-foreground">{note}</span>
            </div>
          </div>
        ))}
      </div>
      <p className="mt-1.5 text-center text-[9.5px] text-muted-foreground">
        ↑ faster · smaller · costlier per byte &nbsp;|&nbsp; ↓ slower · larger · cheaper
      </p>
    </div>
  );
}

function ProcessStates() {
  return (
    <div className="space-y-2">
      <div className="flex flex-wrap items-stretch justify-center gap-0.5">
        <Box tone="plain" title="New" className="min-w-16" />
        <ArrowLabel>admitted</ArrowLabel>
        <Box tone="navy" title="Ready" sub="waits for CPU" className="min-w-16" />
        <ArrowLabel>dispatch</ArrowLabel>
        <Box tone="rust" title="Running" className="min-w-16" />
        <ArrowLabel>exit</ArrowLabel>
        <Box tone="moss" title="Terminated" className="min-w-16" />
      </div>
      <div className="flex flex-wrap items-stretch justify-center gap-0.5">
        <Box tone="rust" title="Running" className="min-w-16" />
        <ArrowLabel>I/O or event wait</ArrowLabel>
        <Box tone="gold" title="Waiting" sub="waits for an event" className="min-w-20" />
        <ArrowLabel>event completes</ArrowLabel>
        <Box tone="navy" title="Ready" className="min-w-16" />
      </div>
      <p className="text-center text-[9.5px] text-muted-foreground">
        If the scheduler preempts the running process (for example, after its time slice expires), it moves Running → Ready.
      </p>
    </div>
  );
}

function IpcModels() {
  return (
    <div className="grid gap-2 sm:grid-cols-2">
      <div className="rounded-md border border-rule p-2">
        <p className="mb-1 text-center text-[10px] font-bold uppercase tracking-wide text-moss">Shared memory</p>
        <div className="flex items-center justify-around">
          <Box tone="rust" title="P1" className="w-14" />
          <span className="text-muted-foreground">⇄</span>
          <Box tone="rust" title="P2" className="w-14" />
        </div>
        <div className="mt-1 rounded border border-moss/40 bg-moss-wash px-2 py-1.5 text-center text-[10px] font-semibold text-moss">
          Shared memory region
        </div>
        <p className="mt-1 text-[9px] leading-snug text-muted-foreground">
          Kernel maps the same pages into both address spaces — fast; processes synchronize themselves.
        </p>
      </div>
      <div className="rounded-md border border-rule p-2">
        <p className="mb-1 text-center text-[10px] font-bold uppercase tracking-wide text-navy">Message passing</p>
        <div className="flex flex-col items-center gap-1">
          <Box tone="rust" title="P1" className="w-20" />
          <span className="text-[9.5px] text-muted-foreground">↓ send(message)</span>
          <Box tone="navy" title="Kernel / mailbox" sub="message queue" className="w-full max-w-52" />
          <span className="text-[9.5px] text-muted-foreground">↓ receive(message)</span>
          <Box tone="rust" title="P2" className="w-20" />
        </div>
        <p className="mt-1 text-[9px] leading-snug text-muted-foreground">
          Processes exchange messages via send and receive. The kernel can mediate the exchange; the model also works across machines.
        </p>
      </div>
    </div>
  );
}

function BoundedBuffer() {
  const slots = Array.from({ length: 8 }, (_, index) => index);
  return (
    <div className="space-y-1.5">
      <div className="flex items-center justify-center gap-2">
        <Box tone="rust" title="Producer" className="w-20" />
        <div className="flex gap-0.5">
          {slots.map((slot) => (
            <span
              key={slot}
              className="h-6 w-4 rounded-[3px] border border-rule-strong bg-paper"
              title="empty"
            />
          ))}
        </div>
        <Box tone="navy" title="Consumer" className="w-20" />
      </div>
      <div className="flex flex-wrap justify-center gap-1 text-[9.5px]">
        <span className="rounded bg-moss-wash px-1.5 py-0.5 font-semibold text-moss">empty = n</span>
        <span className="rounded bg-rust-wash px-1.5 py-0.5 font-semibold text-rust">full = 0</span>
        <span className="rounded bg-navy-wash px-1.5 py-0.5 font-semibold text-navy">mutex = 1</span>
      </div>
      <p className="text-center text-[9.5px] text-muted-foreground">
        Initially all n slots are empty. Wait on empty (producer) or full (consumer) before taking mutex;
        otherwise a thread can block while holding the lock its partner needs.
      </p>
    </div>
  );
}

function PagingTranslation() {
  return (
    <div className="space-y-1.5">
      <div className="mx-auto flex w-3/4 overflow-hidden rounded-md border border-navy/40">
        <div className="w-1/3 border-r border-navy/30 bg-navy-wash px-2 py-1 text-center text-[10px] font-bold text-navy">
          page number p
        </div>
        <div className="flex-1 bg-surface px-2 py-1 text-center text-[10px] font-bold">offset d</div>
      </div>
      <div className="flex flex-col items-center">
        <Box tone="navy" title="Look up page p in the TLB" />
        <div className="grid w-full max-w-sm grid-cols-2 gap-2">
          <div className="flex flex-col items-center">
            <ArrowLabel dir="down">Hit</ArrowLabel>
            <Box title="Get frame f from the TLB" />
          </div>
          <div className="flex flex-col items-center">
            <ArrowLabel dir="down">Miss</ArrowLabel>
            <Box title="Get frame f from entry p" sub="PTBR locates the page table" />
          </div>
        </div>
        <ArrowLabel dir="down">Either path for a resident page</ArrowLabel>
        <Box tone="moss" title="f × page size + d" sub="physical address" />
      </div>
      <p className="text-center text-[9.5px] text-muted-foreground">
        The offset d is copied unchanged. A TLB miss means the translation was not cached; it does not mean the page is absent.
      </p>
    </div>
  );
}

function SegmentationTranslation() {
  return (
    <div className="space-y-1.5">
      <div className="mx-auto flex w-2/3 overflow-hidden rounded-md border border-navy/40">
        <div className="w-1/3 border-r border-navy/30 bg-navy-wash px-2 py-1 text-center text-[10px] font-bold text-navy">s</div>
        <div className="flex-1 bg-surface px-2 py-1 text-center text-[10px] font-bold">d</div>
      </div>
      <div className="flex flex-wrap items-center justify-center gap-1">
        <Box tone="plain" title="s < STLR ?" sub="STBR → segment table" />
        <ArrowLabel>entry</ArrowLabel>
        <Box tone="navy" title="base | limit" />
        <ArrowLabel>d &lt; limit</ArrowLabel>
        <Box tone="moss" title="base + d" sub="physical address" />
      </div>
      <p className="text-center text-[9.5px] text-muted-foreground">
        Any failed check traps to the OS; the offset is added to the segment base, never translated.
      </p>
    </div>
  );
}

function PageFaultFlow() {
  const steps = [
    "The CPU references a page, but the page-table entry is marked not present.",
    "The paging hardware raises an exception and the OS page-fault handler runs.",
    "Check whether the address is legal. If it is not, stop; do not load a page.",
    "For a legal page, get a free frame. If necessary, evict a victim and save its dirty contents.",
    "Load or initialize the page and update the page table to point to the frame.",
    "Restart the instruction that caused the fault.",
  ];
  return (
    <ol className="space-y-1">
      {steps.map((s, i) => (
        <li key={i} className="flex items-start gap-2">
          <span className="mt-0.5 flex size-4.5 shrink-0 items-center justify-center rounded-full bg-navy px-1 text-[9px] font-bold text-white" style={{ width: 18, height: 18 }}>
            {i + 1}
          </span>
          <span className="text-[10.5px] leading-snug text-ink-soft">{s}</span>
        </li>
      ))}
    </ol>
  );
}

function Fragmentation() {
  const ext: Array<[string, number, Tone]> = [
    ["A", 40, "navy"], ["hole", 15, "plain"], ["B", 25, "rust"], ["hole", 20, "plain"],
    ["C", 30, "moss"], ["hole", 10, "plain"],
  ];
  return (
    <div className="space-y-2">
      <div>
        <p className="mb-0.5 text-[9.5px] font-semibold text-rust">External — 45 units free in total, but a 25-unit request cannot fit in any hole</p>
        <div className="flex h-6 overflow-hidden rounded border border-rule-strong">
          {ext.map(([label, w, tone], i) => (
            <div key={i} style={{ width: `${w / 140 * 100}%` }} className={`flex items-center justify-center border-r border-white/70 text-[8.5px] font-bold ${tone === "plain" ? "bg-paper text-muted-foreground" : TONE_CLASS[tone]}`}>
              {label} {w}
            </div>
          ))}
        </div>
      </div>
      <div>
        <p className="mb-0.5 text-[9.5px] font-semibold text-gold">Internal — waste inside the allocated partition</p>
        <div className="flex h-6 overflow-hidden rounded border border-rule-strong">
          <div style={{ width: "70%" }} className="flex items-center justify-center bg-navy/80 text-[8.5px] font-bold text-white">process 42</div>
          <div style={{ width: "30%" }} className="flex items-center justify-center bg-gold/40 text-[8.5px] font-bold text-navy">waste 18</div>
        </div>
      </div>
    </div>
  );
}

function ThrashingCurve() {
  return (
    <div>
      <svg viewBox="0 0 280 120" className="w-full" role="img" aria-label="CPU utilization versus multiprogramming degree, showing the thrashing drop">
        <line x1="28" y1="104" x2="272" y2="104" stroke="currentColor" className="text-rule-strong" strokeWidth="1" />
        <line x1="28" y1="10" x2="28" y2="104" stroke="currentColor" className="text-rule-strong" strokeWidth="1" />
        <polyline
          points="32,96 58,74 86,52 116,40 146,42 168,52 186,70 206,90 232,100 268,103"
          fill="none" stroke="var(--color-rust)" strokeWidth="2.2" strokeLinejoin="round" strokeLinecap="round"
        />
        <line x1="176" y1="14" x2="176" y2="104" stroke="var(--color-rust)" strokeWidth="1" strokeDasharray="4 3" />
        <text x="180" y="20" fontSize="8.5" fill="var(--color-rust)" fontWeight="700">thrashing begins</text>
        <text x="120" y="30" fontSize="8.5" fill="var(--color-navy)" fontWeight="700">working set fits</text>
        <text x="200" y="60" fontSize="8.5" fill="var(--color-rust)" fontWeight="700">frames stolen →</text>
        <text x="200" y="70" fontSize="8.5" fill="var(--color-rust)">page-fault rate ↑</text>
        <text x="120" y="116" fontSize="8" fill="currentColor" className="text-muted-foreground">degree of multiprogramming →</text>
        <text x="4" y="60" fontSize="8" fill="currentColor" className="text-muted-foreground" transform="rotate(-90 10 60)">CPU use</text>
      </svg>
      <p className="text-center text-[9.5px] text-muted-foreground">
        More processes help until the sum of working sets exceeds memory; then each process gets too few frames and the system spends its time paging.
      </p>
    </div>
  );
}

export const OS_DIAGRAM_CAPTIONS: Record<string, string> = {
  "os-dual-mode": "Dual-mode operation and the trap path",
  "os-storage-hierarchy": "The storage hierarchy",
  "os-process-states": "The five process states and their transitions",
  "os-ipc": "The two IPC models",
  "os-bounded-buffer": "Bounded-buffer semaphore layout",
  "os-paging": "Paging address translation with the TLB",
  "os-segmentation": "Segmentation address translation",
  "os-page-fault": "Demand-paging page-fault sequence",
  "os-fragmentation": "External vs internal fragmentation",
  "os-thrashing": "Thrashing as multiprogramming rises",
};

export const OS_DIAGRAMS: Record<string, () => ReactNode> = {
  "os-dual-mode": DualMode,
  "os-storage-hierarchy": StorageHierarchy,
  "os-process-states": ProcessStates,
  "os-ipc": IpcModels,
  "os-bounded-buffer": BoundedBuffer,
  "os-paging": PagingTranslation,
  "os-segmentation": SegmentationTranslation,
  "os-page-fault": PageFaultFlow,
  "os-fragmentation": Fragmentation,
  "os-thrashing": ThrashingCurve,
};
