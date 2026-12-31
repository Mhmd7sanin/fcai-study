import { isValidElement, type ReactNode } from "react";
import { OS_DIAGRAMS, OS_DIAGRAM_CAPTIONS } from "./os-diagrams";
import { COA_DIAGRAMS, COA_DIAGRAM_CAPTIONS } from "./coa-diagrams";

const DIAGRAMS = { ...OS_DIAGRAMS, ...COA_DIAGRAMS };
const CAPTIONS = { ...OS_DIAGRAM_CAPTIONS, ...COA_DIAGRAM_CAPTIONS };

/**
 * Markdown fence widgets for question explanations.
 *
 * ```visual          → named preset diagram (see os-diagrams.tsx)
 * os-process-states
 *
 * ```gantt           → colored schedule timeline
 * title: FCFS
 * P1:0-5
 *
 * ```memmap          → proportional memory bar
 * OS:20:navy
 * P1:14:rust
 * hole:10:plain
 */

const GANTT_TONES = [
  "bg-navy/85",
  "bg-rust/85",
  "bg-moss/85",
  "bg-gold/90",
  "bg-navy/55",
  "bg-rust/55",
  "bg-moss/55",
  "bg-gold/60",
];

function FenceFrame({ title, children }: { title?: string; children: ReactNode }) {
  return (
    <figure className="not-prose my-3 rounded-lg border border-rule bg-surface p-2.5 shadow-sm">
      {title ? (
        <figcaption className="mb-1.5 text-[10px] font-bold uppercase tracking-[0.12em] text-muted-foreground">
          {title}
        </figcaption>
      ) : null}
      {children}
    </figure>
  );
}

function VisualFence({ raw }: { raw: string }) {
  const id = raw.split("\n").map((l) => l.trim()).find(Boolean) ?? "";
  const Diagram = DIAGRAMS[id];
  if (!Diagram) {
    return (
      <FenceFrame title="Diagram unavailable">
        <p className="text-[11px] text-rust">Unknown visual “{id}”.</p>
      </FenceFrame>
    );
  }
  return (
    <FenceFrame title={CAPTIONS[id] ?? id}>
      <Diagram />
    </FenceFrame>
  );
}

interface BitField {
  name: string;
  bits: number;
  value?: string;
}

function BitsFence({ raw }: { raw: string }) {
  const lines = raw.split("\n").map((l) => l.trim()).filter(Boolean);
  const title = lines[0]?.toLowerCase().startsWith("title:") ? lines.shift()!.slice(6).trim() : undefined;
  const spec = lines.find((l) => l.includes("|")) ?? "";
  const fields: BitField[] = spec.split("|").map((part) => {
    const [name, bitsRaw, value] = part.split(":").map((x) => x?.trim() ?? "");
    return { name, bits: Number(bitsRaw), value: value || undefined };
  }).filter((f) => f.name && Number.isFinite(f.bits));
  if (fields.length === 0) return null;
  const total = fields.reduce((a, f) => a + f.bits, 0);
  return (
    <FenceFrame title={title ?? `${total}-bit field layout`}>
      <div className="flex overflow-hidden rounded border border-navy/30">
        {fields.map((f, i) => (
          <div
            key={i}
            style={{ width: `${(f.bits / total) * 100}%` }}
            className={`border-r border-white/60 px-1 py-1 text-center last:border-r-0 ${i % 2 ? "bg-navy/10" : "bg-navy-wash"}`}
          >
            <p className="text-[9px] font-bold leading-tight text-navy">{f.name}</p>
            <p className="font-mono text-[8.5px] leading-tight text-muted-foreground">{f.bits}b</p>
            {f.value ? <p className="truncate font-mono text-[8px] font-semibold text-rust">{f.value}</p> : null}
          </div>
        ))}
      </div>
      <p className="mt-1 text-right font-mono text-[8.5px] text-muted-foreground">{total} bits total</p>
    </FenceFrame>
  );
}

interface Segment {
  name: string;
  start: number;
  end: number;
}

function parseSegments(raw: string): { title?: string; segments: Segment[] } {
  let title: string | undefined;
  const segments: Segment[] = [];
  for (const line of raw.split("\n")) {
    const t = line.trim();
    if (!t) continue;
    if (t.toLowerCase().startsWith("title:")) {
      title = t.slice(6).trim();
      continue;
    }
    const m = /^([^:]+):\s*(\d+(?:\.\d+)?)\s*[–-]\s*(\d+(?:\.\d+)?)$/.exec(t);
    if (m) segments.push({ name: m[1].trim(), start: Number(m[2]), end: Number(m[3]) });
  }
  return { title, segments };
}

function GanttFence({ raw }: { raw: string }) {
  const { title, segments } = parseSegments(raw);
  if (segments.length === 0) return null;
  const max = Math.max(...segments.map((s) => s.end));
  const names = [...new Set(segments.map((s) => s.name))];
  const toneFor = (name: string) => GANTT_TONES[names.indexOf(name) % GANTT_TONES.length];
  return (
    <FenceFrame title={title ?? "Gantt chart"}>
      <div className="relative h-8 w-full overflow-hidden rounded bg-paper ring-1 ring-rule">
        {segments.map((s, i) => (
          <div
            key={i}
            title={`${s.name}: ${s.start}–${s.end}`}
            className={`absolute top-1 bottom-1 flex items-center justify-center overflow-hidden rounded-[3px] ${toneFor(s.name)}`}
            style={{ left: `${(s.start / max) * 100}%`, width: `${((s.end - s.start) / max) * 100}%` }}
          >
            <span className="truncate px-1 text-[8.5px] font-bold text-white">
              {s.name} {s.start}–{s.end}
            </span>
          </div>
        ))}
      </div>
      <div className="mt-1 flex justify-between font-mono text-[8.5px] text-muted-foreground">
        <span>0</span>
        <span>{max} time units</span>
      </div>
      <div className="mt-1 flex flex-wrap gap-x-2.5 gap-y-0.5">
        {names.map((n) => (
          <span key={n} className="inline-flex items-center gap-1 text-[9px] text-ink-soft">
            <span className={`inline-block size-2 rounded-[2px] ${toneFor(n)}`} />
            {n}
          </span>
        ))}
      </div>
    </FenceFrame>
  );
}

interface MemSegment {
  label: string;
  size: number;
  tone: string;
}

const MEM_TONES: Record<string, string> = {
  navy: "bg-navy/80 text-white",
  rust: "bg-rust/80 text-white",
  moss: "bg-moss/80 text-white",
  gold: "bg-gold/80 text-navy",
  plain: "bg-paper text-muted-foreground ring-1 ring-inset ring-rule-strong",
};

function MemMapFence({ raw }: { raw: string }) {
  let title: string | undefined;
  const segs: MemSegment[] = [];
  for (const line of raw.split("\n")) {
    const t = line.trim();
    if (!t) continue;
    if (t.toLowerCase().startsWith("title:")) {
      title = t.slice(6).trim();
      continue;
    }
    const [label, sizeRaw, toneRaw] = t.split(":").map((x) => x?.trim() ?? "");
    const size = Number(sizeRaw);
    if (label && Number.isFinite(size)) segs.push({ label, size, tone: toneRaw || "navy" });
  }
  if (segs.length === 0) return null;
  const total = segs.reduce((a, s) => a + s.size, 0);
  return (
    <FenceFrame title={title ?? "Memory map"}>
      <div className="flex h-8 w-full overflow-hidden rounded ring-1 ring-rule-strong">
        {segs.map((s, i) => (
          <div
            key={i}
            title={`${s.label} · ${s.size}`}
            className={`flex items-center justify-center overflow-hidden text-[8.5px] font-bold ${MEM_TONES[s.tone] ?? MEM_TONES.navy}`}
            style={{ width: `${(s.size / total) * 100}%` }}
          >
            <span className="truncate px-0.5">{s.label}</span>
          </div>
        ))}
      </div>
      <div className="mt-1 flex flex-wrap gap-x-2.5 gap-y-0.5">
        {segs.map((s, i) => (
          <span key={i} className="text-[9px] text-ink-soft">
            {s.label} <span className="font-mono text-muted-foreground">{s.size}</span>
          </span>
        ))}
      </div>
    </FenceFrame>
  );
}

/** react-markdown `pre` override: renders diagram fences, leaves code blocks intact. */
export function MarkdownPre({ children }: { children?: ReactNode }) {
  if (!isValidElement(children)) return <pre>{children}</pre>;
  const props = children.props as { className?: string; children?: ReactNode };
  const className = props.className ?? "";
  const lang = /language-([\w-]+)/.exec(className)?.[1];
  const raw = String(props.children ?? "").replace(/\n$/, "");
  if (lang === "visual") return <VisualFence raw={raw} />;
  if (lang === "gantt") return <GanttFence raw={raw} />;
  if (lang === "memmap") return <MemMapFence raw={raw} />;
  if (lang === "bits") return <BitsFence raw={raw} />;
  return <pre>{children}</pre>;
}
