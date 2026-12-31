"use client";

/** CAO Cache Mapping visualizer page (Ch 5.3): tag/index/offset split + set grid. */
import { useMemo, useState } from "react";
import { CacheControls } from "./cache-controls";
import { PRESET_TRACES, runPresetTrace } from "./cache-presets";
import { VizPlayerShell } from "../../../core/viz-player-shell";
import { VisualizerReportControl } from "../../../../../components/report/visualizer-report-control";
import { useVizPlayer } from "../../../core/use-viz-player";
import { GridRenderer } from "../../../core/renderers/grid-renderer";
import { toneFor } from "../../../core/color-roles";
import type { GridSnapshot } from "../../../core/renderers/renderer.types";
import {
  cacheMachine, numSets, validateCacheAddress, validateCacheConfig,
  type CacheConfig, type CacheOp,
} from "./cache-machine";
import type { StepDraft } from "../../../core/step.types";

const PSEUDOCODE = {
  title: "Cache access (hardware)",
  lines: [
    "index = block number mod number-of-sets",
    "read set[index]: compare each way's tag",
    "if any tag matches: HIT — select byte by offset",
    "else: MISS — fetch block from memory",
    "place block in a way (victim by policy)",
    "retry the access (now it hits)",
  ],
};
export function CachePage() {
  const player = useVizPlayer<ReturnType<typeof cacheMachine.initial>>();
  const [sizeBytes, setSizeBytes] = useState(256);
  const [blockSize, setBlockSize] = useState(32);
  const [waysLabel, setWaysLabel] = useState("2");
  const [address, setAddress] = useState(70);
  const [error, setError] = useState<string | null>(null);
  const [endState, setEndState] = useState(() => cacheMachine.initial());

  const state = player.current?.state ?? endState;
  const setsCount = numSets(state.config);

  const buildConfig = (): CacheConfig => {
    const ways = waysLabel === "full" ? sizeBytes / blockSize : Number(waysLabel);
    return { sizeBytes, blockSize, ways };
  };
  const applyOp = (op: CacheOp, loadFresh = false) => {
    const from = loadFresh ? cacheMachine.initial() : endState;
    const res = cacheMachine.apply(from, op);
    setEndState(res.endState);
    if (loadFresh) player.load(res.steps, { autoplay: false });
    else player.append(res.steps);
  };

  const configure = () => {
    const config = buildConfig();
    const err = validateCacheConfig(config);
    if (err) { setError(err); return; }
    setError(null);
    applyOp({ type: "configure", config }, true);
  };

  /** Apply a whole address sequence against a locally-threaded state (no stale closures). */
  const runTrace = (addresses: number[]) => {
    for (const a of addresses) {
      const err = validateCacheAddress(a);
      if (err) { setError(err); return; }
    }
    setError(null);
    let cur = endState;
    const drafts: StepDraft<typeof endState>[] = [];
    for (const a of addresses) {
      const res = cacheMachine.apply(cur, { type: "access", address: a });
      drafts.push(...res.steps);
      cur = res.endState;
    }
    setEndState(cur);
    player.append(drafts);
  };

  const access = (addr: number) => runTrace([addr]);

  /** Presets optionally reconfigure the cache first (textbook geometry), then play their trace as one film. */
  const runPreset = (preset: (typeof PRESET_TRACES)[number]) => {
    setError(null);
    if (preset.config) {
      setSizeBytes(preset.config.sizeBytes);
      setBlockSize(preset.config.blockSize);
      setWaysLabel(String(preset.config.ways));
      const res = runPresetTrace(preset);
      setEndState(res.endState);
      player.load(res.steps);
    } else {
      runTrace(preset.addresses);
    }
  };

  const cells: GridSnapshot = useMemo(() => ({
    columns: Math.max(state.config.ways, 1),
    cells: state.sets.flatMap((set, si) =>
      set.map((line, w) => ({
        id: `line-${si}-${w}`,
        label: line.valid ? `tag ${line.tag}` : "invalid",
        sublabel: line.valid ? `blk ${line.blockNumber} · S${si}W${w}` : `S${si}W${w}`,
        tone: line.valid ? toneFor(si) : "plain",
        dimmed: !line.valid,
      }))),
  }), [state.sets, state.config.ways]);

  const hitRate = state.hits + state.misses > 0
    ? ` · hit rate ${Math.round((state.hits / (state.hits + state.misses)) * 100)}%`
    : "";
  const opBar = (
    <CacheControls
      sizeBytes={sizeBytes} onSize={setSizeBytes}
      blockSize={blockSize} onBlock={setBlockSize}
      waysLabel={waysLabel} onWays={setWaysLabel}
      onConfigure={configure}
      address={address} onAddress={(a) => { setAddress(a); setError(null); }}
      onAccess={() => access(address)}
      presets={PRESET_TRACES} onPreset={runPreset}
      error={error}
      statsLine={`${setsCount} set(s) × ${state.config.ways} way(s) · hits ${state.hits} · misses ${state.misses}${hitRate}`}
    />
  );

  return (
    <VizPlayerShell
      player={player}
      reportSlot={
        <VisualizerReportControl subjectId="coa" visualizerId="coa-cache" title="Cache Mapping Player" chapterId="ch5"
          stepIndex={player.current ? player.index : undefined} stepCount={player.steps.length}
          stepKind={player.current?.kind} stepTitle={player.current?.narration.title}
          speed={player.speed} status={player.status} />
      }
      opBar={opBar}
      stageLabel="Cache sets and ways"
      idleHint="Configure the cache, then access a byte address. Watch the address split into tag/index/offset, the target set being probed, and — on a miss — the block being fetched and placed."
      pseudocode={PSEUDOCODE}
    >
      <GridRenderer snapshot={cells} highlight={player.current?.highlight ?? []} pivotId={player.current?.pivotId} />
    </VizPlayerShell>
  );
}
