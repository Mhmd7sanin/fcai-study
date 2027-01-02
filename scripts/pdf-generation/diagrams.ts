export interface DiagramAsset {
  filename: string;
  svg: string;
}

export interface DiagramResult {
  title: string;
  svg: string;
}

const COLORS = {
  navy: "#284b70",
  rust: "#a94f37",
  moss: "#52755a",
  gold: "#c79b32",
  ink: "#25313b",
  muted: "#586675",
  line: "#c7d0d9",
  paper: "#ffffff",
  wash: "#f3f6f8",
  lightBlue: "#e8eff5",
  lightRust: "#f6ebe7",
  lightMoss: "#eaf0ea",
  lightGold: "#f7f1df",
};

const VISUAL_TITLES: Record<string, string> = {
  "os-dual-mode": "Dual-mode operation and the trap path",
  "os-storage-hierarchy": "The storage hierarchy",
  "os-process-states": "The five process states and their transitions",
  "os-ipc": "The two IPC models",
  "os-paging": "Paging address translation with the TLB",
  "os-segmentation": "Segmentation address translation",
  "os-page-fault": "Demand-paging page-fault sequence",
  "os-thrashing": "Thrashing as multiprogramming rises",
  "coa-cpu-time": "CPU performance equation",
  "coa-amdahl": "Amdahl's law",
};

function xml(value: string): string {
  return value
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;")
    .replaceAll("'", "&apos;");
}

function text(
  value: string,
  x: number,
  y: number,
  size = 15,
  fill = COLORS.ink,
  weight = 400,
  anchor: "start" | "middle" | "end" = "middle"
): string {
  return `<text x="${x}" y="${y}" text-anchor="${anchor}" font-family="Arial, sans-serif" font-size="${size}" font-weight="${weight}" fill="${fill}">${xml(value)}</text>`;
}

function box(
  value: string,
  x: number,
  y: number,
  width: number,
  height: number,
  fill = COLORS.lightBlue,
  stroke = COLORS.navy,
  size = 15,
  weight = 600
): string {
  const textY = y + height / 2 + size * 0.34;
  return `<rect x="${x}" y="${y}" width="${width}" height="${height}" rx="7" fill="${fill}" stroke="${stroke}" stroke-width="1.5"/>${text(value, x + width / 2, textY, size, stroke, weight)}`;
}

function arrow(
  x1: number,
  y1: number,
  x2: number,
  y2: number,
  label?: string,
  color = COLORS.muted
): string {
  const caption = label
    ? text(label, (x1 + x2) / 2, (y1 + y2) / 2 - 7, 11, color, 500)
    : "";
  return `<line x1="${x1}" y1="${y1}" x2="${x2}" y2="${y2}" stroke="${color}" stroke-width="1.6" marker-end="url(#arrow)"/>${caption}`;
}

function svgDocument(width: number, height: number, body: string): string {
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${width}" height="${height}" viewBox="0 0 ${width} ${height}">
<defs><marker id="arrow" markerWidth="8" markerHeight="8" refX="7" refY="3.5" orient="auto"><path d="M0,0 L7,3.5 L0,7 z" fill="${COLORS.muted}"/></marker></defs>
<rect x="1" y="1" width="${width - 2}" height="${height - 2}" rx="9" fill="${COLORS.paper}" stroke="${COLORS.line}"/>
${body}
</svg>`;
}

function renderVisual(id: string): DiagramResult {
  const title = VISUAL_TITLES[id];
  if (!title) throw new Error(`Unsupported visual preset "${id}".`);

  let body = "";
  let height = 150;

  switch (id) {
    case "os-dual-mode":
      height = 220;
      body = [
        box("User mode (mode bit = 1)", 185, 24, 390, 46, COLORS.lightRust, COLORS.rust),
        text("user programs · non-privileged instructions", 380, 88, 12, COLORS.muted),
        arrow(380, 104, 380, 137, "syscall / interrupt / trap → bit 0"),
        box("Kernel mode (mode bit = 0)", 185, 145, 390, 46, COLORS.lightBlue, COLORS.navy),
        text("OS kernel · privileged instructions · hardware access", 380, 211, 12, COLORS.muted),
      ].join("");
      break;
    case "os-storage-hierarchy": {
      height = 310;
      const tiers = [
        ["Registers", "< 1 ns · bytes", COLORS.lightRust, COLORS.rust, 280],
        ["Cache", "~1–2 ns · MB", COLORS.lightRust, COLORS.rust, 365],
        ["Main memory", "~100 ns · GB", COLORS.lightBlue, COLORS.navy, 450],
        ["SSD", "~100 µs · TB", COLORS.wash, COLORS.ink, 535],
        ["Magnetic disk", "~10 ms · TB", COLORS.wash, COLORS.ink, 620],
      ] as const;
      body =
        tiers
          .map(([name, note, fill, stroke, width], index) => {
            const x = (760 - width) / 2;
            const y = 22 + index * 48;
            return `<rect x="${x}" y="${y}" width="${width}" height="36" rx="6" fill="${fill}" stroke="${stroke}"/>${text(name, x + 14, y + 23, 14, stroke, 700, "start")}${text(note, x + width - 14, y + 23, 12, COLORS.muted, 400, "end")}`;
          })
          .join("") +
        text("↑ faster · smaller · costlier per byte   |   ↓ slower · larger · cheaper", 380, 276, 12, COLORS.muted);
      break;
    }
    case "os-process-states":
      height = 245;
      body = [
        box("New", 26, 32, 110, 44, COLORS.wash, COLORS.ink),
        arrow(136, 54, 196, 54, "admitted"),
        box("Ready", 200, 32, 110, 44, COLORS.lightBlue, COLORS.navy),
        arrow(310, 54, 370, 54, "dispatch"),
        box("Running", 374, 32, 110, 44, COLORS.lightRust, COLORS.rust),
        arrow(484, 54, 544, 54, "exit"),
        box("Terminated", 548, 32, 160, 44, COLORS.lightMoss, COLORS.moss),
        box("Running", 80, 132, 130, 44, COLORS.lightRust, COLORS.rust),
        arrow(210, 154, 304, 154, "I/O or event wait"),
        box("Waiting", 308, 132, 130, 44, COLORS.lightGold, COLORS.gold),
        arrow(438, 154, 532, 154, "event completes"),
        box("Ready", 536, 132, 130, 44, COLORS.lightBlue, COLORS.navy),
        text("Preemption (for example, time-slice expiry) moves Running → Ready.", 380, 215, 12, COLORS.muted),
      ].join("");
      break;
    case "os-ipc":
      height = 245;
      body = [
        text("Shared memory", 205, 30, 14, COLORS.moss, 700),
        box("P1", 75, 53, 105, 42, COLORS.lightRust, COLORS.rust),
        text("⇄", 205, 80, 23, COLORS.muted),
        box("P2", 230, 53, 105, 42, COLORS.lightRust, COLORS.rust),
        box("Shared memory region", 75, 112, 260, 38, COLORS.lightMoss, COLORS.moss, 13),
        text("Same pages mapped into both address spaces; processes synchronize.", 205, 177, 11, COLORS.muted),
        text("Message passing", 555, 30, 14, COLORS.navy, 700),
        box("P1", 500, 53, 110, 42, COLORS.lightRust, COLORS.rust),
        text("↓ send(message)", 555, 111, 12, COLORS.muted),
        box("Kernel / mailbox · message queue", 440, 127, 230, 40, COLORS.lightBlue, COLORS.navy, 12),
        text("↓ receive(message)", 555, 190, 12, COLORS.muted),
        box("P2", 500, 202, 110, 34, COLORS.lightRust, COLORS.rust),
      ].join("");
      break;
    case "os-paging":
      height = 260;
      body = [
        box("page number p", 154, 24, 190, 38, COLORS.lightBlue, COLORS.navy),
        box("offset d", 344, 24, 260, 38, COLORS.wash, COLORS.ink),
        box("Look up page p in the TLB", 205, 84, 350, 40, COLORS.lightBlue, COLORS.navy),
        arrow(284, 124, 195, 156, "Hit"),
        arrow(476, 124, 565, 156, "Miss"),
        box("Get frame f from TLB", 65, 160, 250, 43, COLORS.wash, COLORS.ink, 13),
        box("Read page-table entry p (PTBR)", 445, 160, 250, 43, COLORS.wash, COLORS.ink, 12),
        arrow(190, 203, 380, 224, "either path for a resident page"),
        arrow(570, 203, 390, 224),
        box("Physical address = f × page size + d", 190, 222, 390, 34, COLORS.lightMoss, COLORS.moss, 13),
      ].join("");
      break;
    case "os-segmentation":
      height = 190;
      body = [
        box("Logical address", 35, 28, 200, 40, COLORS.lightBlue, COLORS.navy),
        text("segment s  |  offset d", 135, 93, 13, COLORS.muted, 600),
        arrow(235, 49, 294, 49),
        box("Check s < STLR\nSTBR → segment table", 298, 28, 205, 62, COLORS.wash, COLORS.ink, 12),
        arrow(503, 49, 555, 49, "base | limit"),
        box("Check d < limit", 559, 28, 165, 40, COLORS.lightGold, COLORS.gold, 13),
        arrow(642, 69, 642, 110, "valid offset"),
        box("Physical address = base + d", 470, 116, 260, 42, COLORS.lightMoss, COLORS.moss, 13),
        text("A failed bounds check traps to the OS.", 380, 178, 12, COLORS.muted),
      ].join("");
      break;
    case "os-page-fault": {
      height = 310;
      const steps = [
        "CPU references a page marked not present",
        "Paging hardware raises an exception; handler runs",
        "Check legality; stop if the address is invalid",
        "For a legal page, find a free frame or evict a victim",
        "Load or initialize page; update page-table mapping",
        "Restart the instruction that caused the fault",
      ];
      body = steps
        .map((step, index) => {
          const y = 20 + index * 45;
          return `<circle cx="42" cy="${y + 15}" r="14" fill="${COLORS.lightBlue}" stroke="${COLORS.navy}"/>${text(String(index + 1), 42, y + 20, 13, COLORS.navy, 700)}${box(step, 72, y, 640, 32, index === 5 ? COLORS.lightMoss : COLORS.wash, index === 5 ? COLORS.moss : COLORS.line, 12, 500)}`;
        })
        .join("");
      break;
    }
    case "os-thrashing":
      height = 285;
      body = [
        `<line x1="70" y1="225" x2="710" y2="225" stroke="${COLORS.ink}" stroke-width="1.5" marker-end="url(#arrow)"/>`,
        `<line x1="70" y1="225" x2="70" y2="35" stroke="${COLORS.ink}" stroke-width="1.5" marker-end="url(#arrow)"/>`,
        `<path d="M75 214 C150 175 205 112 285 92 C355 75 415 82 455 105 C510 140 550 190 625 215" fill="none" stroke="${COLORS.rust}" stroke-width="4" stroke-linecap="round"/>`,
        `<line x1="470" y1="42" x2="470" y2="225" stroke="${COLORS.rust}" stroke-width="1.5" stroke-dasharray="6 5"/>`,
        text("working set fits", 340, 64, 12, COLORS.navy, 700),
        text("thrashing begins", 545, 52, 12, COLORS.rust, 700),
        text("page-fault rate rises", 565, 108, 11, COLORS.rust),
        text("Degree of multiprogramming", 390, 260, 12, COLORS.muted),
        `<text x="25" y="140" text-anchor="middle" transform="rotate(-90 25 140)" font-family="Arial, sans-serif" font-size="12" fill="${COLORS.muted}">CPU utilization</text>`,
      ].join("");
      break;
    case "coa-cpu-time":
      height = 205;
      body = [
        box("CPU time = Instruction count × CPI × Cycle time", 75, 30, 610, 50, COLORS.lightBlue, COLORS.navy, 16),
        box("CPI = clock cycles ÷ instruction count", 58, 105, 310, 42, COLORS.lightRust, COLORS.rust, 12),
        box("Cycle time = 1 ÷ clock rate", 392, 105, 310, 42, COLORS.lightMoss, COLORS.moss, 12),
        text("Equivalently: CPU time = IC × CPI ÷ clock rate", 380, 180, 13, COLORS.muted),
      ].join("");
      break;
    case "coa-amdahl":
      height = 210;
      body = [
        box("Speedup = 1 ÷ ((1 − f) + f ÷ s)", 135, 25, 490, 45, COLORS.lightRust, COLORS.rust, 17),
        `<rect x="95" y="95" width="225" height="44" rx="5" fill="${COLORS.rust}"/>`,
        `<rect x="320" y="95" width="345" height="44" rx="5" fill="${COLORS.moss}"/>`,
        text("serial fraction (1 − f)", 207, 122, 13, "#ffffff", 700),
        text("parallel fraction f", 492, 122, 13, "#ffffff", 700),
        text("As s → ∞, maximum speedup = 1 ÷ (1 − f).", 380, 180, 13, COLORS.muted),
      ].join("");
      break;
    default:
      throw new Error(`Unsupported visual preset "${id}".`);
  }

  return { title, svg: svgDocument(760, height, body) };
}

function parseTitleAndBody(raw: string): { title?: string; lines: string[] } {
  let title: string | undefined;
  const lines: string[] = [];
  for (const rawLine of raw.split(/\r?\n/)) {
    const line = rawLine.trim();
    if (!line) continue;
    if (line.toLowerCase().startsWith("title:")) {
      if (title !== undefined) throw new Error("Diagram has more than one title line.");
      title = line.slice(line.indexOf(":") + 1).trim();
      continue;
    }
    lines.push(line);
  }
  return { title, lines };
}

function renderGantt(raw: string): DiagramResult {
  const parsed = parseTitleAndBody(raw);
  const segments: Array<{ name: string; start: number; end: number }> = [];
  for (const line of parsed.lines) {
    const match = /^([^:]+):\s*(\d+(?:\.\d+)?)\s*[–-]\s*(\d+(?:\.\d+)?)$/.exec(line);
    if (!match) throw new Error(`Unsupported gantt line "${line}". Expected name:start-end.`);
    const start = Number(match[2]);
    const end = Number(match[3]);
    if (end <= start) throw new Error(`Invalid gantt interval "${line}": end must be greater than start.`);
    segments.push({ name: match[1].trim(), start, end });
  }
  if (!segments.length) throw new Error("Gantt diagram contains no schedule intervals.");

  const max = Math.max(...segments.map((segment) => segment.end));
  const names = [...new Set(segments.map((segment) => segment.name))];
  const palette = [COLORS.navy, COLORS.rust, COLORS.moss, COLORS.gold, "#527e91", "#8d6c9c", "#9b7655", "#53636e"];
  const plotX = 130;
  const plotWidth = 500;
  const rowHeight = 28;
  const top = 26;
  const height = top + segments.length * rowHeight + 48;
  const body = segments
    .map((segment, index) => {
      const y = top + index * rowHeight;
      const x = plotX + (segment.start / max) * plotWidth;
      const width = Math.max(2, ((segment.end - segment.start) / max) * plotWidth);
      const color = palette[names.indexOf(segment.name) % palette.length];
      return (
        text(segment.name, plotX - 12, y + 17, 12, COLORS.ink, 600, "end") +
        `<rect x="${x}" y="${y + 3}" width="${width}" height="21" rx="3" fill="${color}"/>` +
        text(`${segment.start}–${segment.end}`, 660, y + 18, 11, COLORS.muted, 500, "start") +
        `<line x1="${plotX}" y1="${y + rowHeight}" x2="${plotX + plotWidth}" y2="${y + rowHeight}" stroke="${COLORS.line}" stroke-width="0.7"/>`
      );
    })
    .join("");
  const axisY = top + segments.length * rowHeight + 6;
  const axis =
    `<line x1="${plotX}" y1="${axisY}" x2="${plotX + plotWidth}" y2="${axisY}" stroke="${COLORS.ink}" stroke-width="1.2"/>` +
    text("0", plotX, axisY + 20, 10, COLORS.muted, 400, "middle") +
    text(String(max), plotX + plotWidth, axisY + 20, 10, COLORS.muted, 400, "middle") +
    text("Time", plotX + plotWidth / 2, axisY + 38, 10, COLORS.muted);
  return {
    title: parsed.title ?? "Gantt chart",
    svg: svgDocument(760, height, body + axis),
  };
}

function renderBits(raw: string): DiagramResult {
  const parsed = parseTitleAndBody(raw);
  if (parsed.lines.length !== 1) {
    throw new Error("Bits diagram must contain exactly one pipe-separated field specification.");
  }
  const fields = parsed.lines[0].split("|").map((part) => {
    const match = /^\s*([^:|]+)\s*:\s*(\d+)\s*(?::\s*(.*))?$/.exec(part);
    if (!match) throw new Error(`Unsupported bits field "${part.trim()}". Expected name:width[:value].`);
    const bits = Number(match[2]);
    if (!Number.isInteger(bits) || bits <= 0) throw new Error(`Invalid bit width in "${part.trim()}".`);
    return { name: match[1].trim(), bits, value: match[3]?.trim() ?? "" };
  });
  if (!fields.length) throw new Error("Bits diagram contains no fields.");
  const total = fields.reduce((sum, field) => sum + field.bits, 0);
  const minWidth = Math.max(82, ...fields.map((field) => Math.min(190, field.name.length * 7 + 22)));
  const widths = fields.map((field) => Math.max(minWidth, (field.bits / total) * 700));
  const width = Math.max(760, widths.reduce((sum, value) => sum + value, 60) + 60);
  let x = 30;
  const body = fields
    .map((field, index) => {
      const fieldWidth = widths[index];
      const fill = index % 2 === 0 ? COLORS.lightBlue : COLORS.wash;
      const currentX = x;
      x += fieldWidth;
      return (
        `<rect x="${currentX}" y="35" width="${fieldWidth}" height="92" fill="${fill}" stroke="${COLORS.navy}" stroke-width="1.2"/>` +
        text(field.name, currentX + fieldWidth / 2, 59, 12, COLORS.navy, 700) +
        text(`${field.bits} bit${field.bits === 1 ? "" : "s"}`, currentX + fieldWidth / 2, 82, 11, COLORS.muted) +
        (field.value ? text(field.value, currentX + fieldWidth / 2, 108, 11, COLORS.rust, 600) : "")
      );
    })
    .join("") +
    text(`${total} bits total`, width - 32, 155, 11, COLORS.muted, 500, "end");
  return {
    title: parsed.title ?? `${total}-bit field layout`,
    svg: svgDocument(width, 176, body),
  };
}

function renderMemmap(raw: string): DiagramResult {
  const parsed = parseTitleAndBody(raw);
  const tones: Record<string, string> = {
    navy: COLORS.navy,
    rust: COLORS.rust,
    moss: COLORS.moss,
    gold: COLORS.gold,
    plain: "#e7ebef",
  };
  const segments = parsed.lines.map((line) => {
    const match = /^([^:]+):\s*(\d+(?:\.\d+)?)(?::\s*([a-z]+))?$/.exec(line);
    if (!match) throw new Error(`Unsupported memmap line "${line}". Expected label:size[:tone].`);
    const tone = match[3] ?? "navy";
    if (!tones[tone]) throw new Error(`Unsupported memmap tone "${tone}" in "${line}".`);
    const size = Number(match[2]);
    if (size <= 0) throw new Error(`Invalid memmap size in "${line}".`);
    return { label: match[1].trim(), size, tone };
  });
  if (!segments.length) throw new Error("Memory map contains no segments.");
  const total = segments.reduce((sum, segment) => sum + segment.size, 0);
  const availableWidth = 700;
  let x = 30;
  const body = segments
    .map((segment) => {
      const width = (segment.size / total) * availableWidth;
      const fill = tones[segment.tone];
      const foreground = segment.tone === "plain" || segment.tone === "gold" ? COLORS.ink : "#ffffff";
      const currentX = x;
      x += width;
      return (
        `<rect x="${currentX}" y="43" width="${width}" height="52" fill="${fill}" stroke="#ffffff" stroke-width="1.5"/>` +
        text(segment.label, currentX + width / 2, 66, 11, foreground, 700) +
        text(String(segment.size), currentX + width / 2, 84, 10, foreground)
      );
    })
    .join("") +
    text(`Total: ${total}`, 730, 133, 11, COLORS.muted, 500, "end");
  return { title: parsed.title ?? "Memory map", svg: svgDocument(760, 158, body) };
}

export function renderDiagram(language: string, raw: string): DiagramResult | null {
  if (language === "visual") {
    const lines = raw.split(/\r?\n/).map((line) => line.trim()).filter(Boolean);
    if (lines.length !== 1) {
      throw new Error("Visual diagram fence must contain exactly one preset name.");
    }
    return renderVisual(lines[0]);
  }
  if (language === "gantt") return renderGantt(raw);
  if (language === "bits") return renderBits(raw);
  if (language === "memmap") return renderMemmap(raw);
  return null;
}

export function supportedVisualPresets(): string[] {
  return Object.keys(VISUAL_TITLES).sort();
}
