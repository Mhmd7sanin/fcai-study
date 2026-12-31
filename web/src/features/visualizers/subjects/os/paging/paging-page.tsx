"use client";

/** OS Paging visualizer page (Ch 8.5): address split + page table + frames, TLB included. */
import { useMemo, useState } from "react";
import { PagingControls } from "./paging-controls";
import { VizPlayerShell } from "../../../core/viz-player-shell";
import { VisualizerReportControl } from "../../../../../components/report/visualizer-report-control";
import { useVizPlayer } from "../../../core/use-viz-player";
import { PagingStage } from "./paging-stage";
import { PagingEatPanel } from "./paging-eat-panel";
import { toneFor } from "../../../core/color-roles";
import type { GridSnapshot } from "../../../core/renderers/renderer.types";
import { pagingMachine, validateAddress, DEFAULT_CONFIG, type PagingConfig } from "./paging-machine";

const PSEUDOCODE = {
  title: "Address translation (hardware)",
  lines: [
    "page = address / pageSize   (high bits)",
    "offset = address % pageSize  (low bits)",
    "if page in TLB: frame = TLB[page]",
    "else: frame = pageTable[page]   (memory access)",
    "if frame invalid: raise page fault",
    "physical = frame * pageSize + offset",
  ],
};

export function PagingPage() {
  const player = useVizPlayer<ReturnType<typeof pagingMachine.initial>>();
  const [pageSize, setPageSize] = useState<number>(DEFAULT_CONFIG.pageSize);
  const [address, setAddress] = useState(70);
  const [error, setError] = useState<string | null>(null);
  // Book/example timing parameters (Silberschatz §8.5, Ch 8 guide): t_mem=100ns, t_TLB=20ns.
  const [tMem, setTMem] = useState(100);
  const [tTlb, setTTlb] = useState(20);
  const [endState, setEndState] = useState(() => pagingMachine.initial());

  const state = player.current?.state ?? endState;
  const cfg = state.config;
  const maxAddr = cfg.pageSize * cfg.numPages - 1;

  const applyOp = (op: Parameters<typeof pagingMachine.apply>[1]) => {
    const res = pagingMachine.apply(endState, op);
    setEndState(res.endState);
    player.append(res.steps);
  };

  const configure = (size: number) => {
    setPageSize(size);
    setError(null);
    // Keep the same frame assignment pattern, rescaled to the new page size.
    const config: PagingConfig = { ...DEFAULT_CONFIG, pageSize: size, pageTable: [...DEFAULT_CONFIG.pageTable] };
    const res = pagingMachine.apply(pagingMachine.initial(), { type: "configure", config });
    setEndState(res.endState);
    player.load(res.steps, { autoplay: false });
  };

  const translate = () => {
    const err = validateAddress(address, cfg);
    if (err) { setError(err); return; }
    setError(null);
    applyOp({ type: "translate", address });
  };

  const pageCells: GridSnapshot = useMemo(() => ({
    columns: 4,
    cells: cfg.pageTable.map((frame, p) => ({
      id: `pt-${p}`,
      label: `page ${p}`,
      sublabel: frame === null ? "not loaded" : `→ frame ${frame}`,
      tone: frame === null ? "plain" : toneFor(frame),
      dimmed: frame === null,
      badge: state.tlb.includes(p) ? "T" : undefined,
    })),
  }), [cfg.pageTable, state.tlb]);

  const frameCells: GridSnapshot = useMemo(() => ({
    columns: 4,
    cells: Array.from({ length: cfg.numFrames }, (_, f) => {
      const page = cfg.pageTable.indexOf(f);
      return {
        id: `fr-${f}`,
        label: `frame ${f}`,
        sublabel: page >= 0 ? `holds page ${page}` : "free",
        tone: page >= 0 ? toneFor(f) : "plain",
        dimmed: page < 0,
      };
    }),
  }), [cfg]);

  const tlbCells: GridSnapshot = useMemo(() => {
    const size = state.tlbSize;
    const slots = Array.from({ length: size }, (_, i) => state.tlb[state.tlb.length - size + i]);
    return {
      columns: size,
      cells: slots.map((p, i) => ({
        id: p === undefined ? `tlb-empty-${i}` : `tlb-${p}`,
        label: p === undefined ? "—" : `page ${p}`,
        sublabel: p === undefined ? "empty" : `→ frame ${cfg.pageTable[p]}`,
        tone: p === undefined ? "plain" : "moss",
        dimmed: p === undefined,
      })),
    };
  }, [state.tlb, state.tlbSize, cfg.pageTable]);

  const { page, offset } = state.last
    ? { page: state.last.page, offset: state.last.offset }
    : { page: Math.floor(address / cfg.pageSize), offset: address % cfg.pageSize };
  const bits = Math.log2(cfg.pageSize);

  const opBar = (
    <PagingControls
      pageSize={pageSize}
      onConfigure={configure}
      address={address}
      maxAddress={maxAddr}
      onAddress={(a) => { setAddress(a); setError(null); }}
      onTranslate={translate}
      onReset={() => configure(pageSize)}
      error={error}
      statsLine={`hits ${state.hits} · page faults ${state.faults} · TLB hits ${state.tlbHits}/${state.translations} · TLB holds ${state.tlb.length ? state.tlb.map((p) => `page ${p}`).join(", ") : "nothing yet"}`}
    />
  );

  return (
    <VizPlayerShell
      player={player}
      reportSlot={
        <VisualizerReportControl subjectId="os" visualizerId="os-paging" title="Paging & TLB Translator" chapterId="ch8"
          stepIndex={player.current ? player.index : undefined} stepCount={player.steps.length}
          stepKind={player.current?.kind} stepTitle={player.current?.narration.title}
          speed={player.speed} status={player.status} />
      }
      opBar={opBar}
      stageLabel="Paging translation: address split, page table, frames and TLB"
      idleHint="Type a logical address and press Translate. The hardware splits it into page number + offset, checks the TLB, walks the page table, and forms the physical address — one step at a time."
      pseudocode={PSEUDOCODE}
      sidePanel={
        <PagingEatPanel tMem={tMem} onTMem={setTMem} tTlb={tTlb} onTTlb={setTTlb}
          translations={state.translations} tlbHits={state.tlbHits} />
      }
    >
      <PagingStage
        page={page} offset={offset} bits={bits} pageSize={cfg.pageSize}
        last={state.last} pageCells={pageCells} frameCells={frameCells} tlbCells={tlbCells}
        highlight={player.current?.highlight ?? []} pivotId={player.current?.pivotId}
      />
    </VizPlayerShell>
  );
}
