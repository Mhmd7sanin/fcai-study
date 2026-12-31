import { act, renderHook } from "@testing-library/react";
import { describe, expect, it, vi } from "vitest";
import { useVizPlayer } from "../use-viz-player";
import { draft, type StepDraft } from "../step.types";

const mk = (n: number): StepDraft<number>[] =>
  Array.from({ length: n }, (_, i) =>
    draft({ kind: `k${i}`, state: i, narration: { title: `Step ${i}`, body: `body ${i}` } }));

describe("useVizPlayer", () => {
  it("loads, seeks with clamping, steps, and reports ended via navigation", () => {
    const { result } = renderHook(() => useVizPlayer<number>());
    act(() => result.current.load(mk(4), { autoplay: false }));
    expect(result.current.steps).toHaveLength(4);
    expect(result.current.current?.state).toBe(0);
    expect(result.current.status).toBe("paused");

    act(() => result.current.seek(99));
    expect(result.current.index).toBe(3);
    act(() => result.current.seek(-5));
    expect(result.current.index).toBe(0);
    act(() => result.current.next());
    expect(result.current.index).toBe(1);
    act(() => result.current.prev());
    expect(result.current.index).toBe(0);
    expect(result.current.isFirst).toBe(true);
  });

  it("append continues trace indexes without renumbering earlier steps", () => {
    const { result } = renderHook(() => useVizPlayer<number>());
    const more = [2, 3].map((i) =>
      draft({ kind: `k${i}`, state: i, narration: { title: `Step ${i}`, body: `body ${i}` } }));
    act(() => result.current.load(mk(2), { autoplay: false }));
    act(() => result.current.append(more, { autoplay: false }));
    expect(result.current.steps.map((s) => s.state)).toEqual([0, 1, 2, 3]);
    expect(result.current.steps.map((s) => s.index)).toEqual([0, 1, 2, 3]);
    expect(result.current.index).toBe(2); // first appended step
  });

  it("plays through steps on the timer and ends at the last step", () => {
    vi.useFakeTimers();
    try {
      const { result } = renderHook(() => useVizPlayer<number>());
      act(() => result.current.load(mk(3)));
      expect(result.current.status).toBe("playing");
      act(() => { vi.advanceTimersByTime(1000); });
      expect(result.current.index).toBe(1);
      act(() => { vi.advanceTimersByTime(1000); });
      expect(result.current.index).toBe(2);
      act(() => { vi.advanceTimersByTime(50); });
      expect(result.current.status).toBe("ended");
      // Replay from ended restarts at 0 and plays.
      act(() => result.current.play());
      expect(result.current.index).toBe(0);
      expect(result.current.status).toBe("playing");
    } finally {
      vi.useRealTimers();
    }
  });

  it("speed multiplies the step duration", () => {
    vi.useFakeTimers();
    try {
      const { result } = renderHook(() => useVizPlayer<number>());
      act(() => result.current.load(mk(3)));
      act(() => result.current.setSpeed(3));
      act(() => { vi.advanceTimersByTime(320); }); // 950/3 ≈ 317ms
      expect(result.current.index).toBe(1);
    } finally {
      vi.useRealTimers();
    }
  });
});
