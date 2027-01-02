import { act, renderHook } from "@testing-library/react";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { useStudyTimer } from "@/features/viewer/use-study-timer";
import {
  clearAllStudySeconds,
  loadStudySeconds,
  saveStudySeconds,
  studyTimeStorageKey,
  subjectStudyTimeKey,
} from "@/lib/study-time";

const KEY = "coa:material:textbook";

function setVisibility(state: "visible" | "hidden") {
  Object.defineProperty(document, "visibilityState", { value: state, configurable: true });
  act(() => {
    document.dispatchEvent(new Event("visibilitychange"));
  });
}

beforeEach(() => {
  vi.useFakeTimers();
  clearAllStudySeconds();
  window.localStorage.clear();
  Object.defineProperty(document, "visibilityState", { value: "visible", configurable: true });
});

afterEach(() => {
  vi.useRealTimers();
  vi.restoreAllMocks();
});

describe("useStudyTimer", () => {
  it("resumes from the persisted total and counts while visible+focused", () => {
    saveStudySeconds(KEY, 600);
    const { result } = renderHook(() => useStudyTimer(KEY));
    expect(result.current.seconds).toBe(600);
    expect(result.current.counting).toBe(true);

    act(() => { vi.advanceTimersByTime(3000); });
    expect(result.current.seconds).toBe(603);
  });

  it("pauses on tab hide (and flushes), ignores hidden time, resumes on return", () => {
    const { result } = renderHook(() => useStudyTimer(KEY));
    act(() => { vi.advanceTimersByTime(2000); });
    expect(result.current.seconds).toBe(2);

    setVisibility("hidden");
    expect(result.current.counting).toBe(false);
    expect(loadStudySeconds(KEY)).toBe(2); // flushed on pause

    act(() => { vi.advanceTimersByTime(60_000); });
    expect(result.current.seconds).toBe(2);

    setVisibility("visible");
    act(() => { window.dispatchEvent(new Event("focus")); });
    expect(result.current.counting).toBe(true);
    act(() => { vi.advanceTimersByTime(3000); });
    expect(result.current.seconds).toBe(5);
  });

  it("pauses on window blur (another app on top) and resumes on focus", () => {
    const { result } = renderHook(() => useStudyTimer(KEY));
    act(() => { vi.advanceTimersByTime(1000); });
    act(() => { window.dispatchEvent(new Event("blur")); });
    expect(result.current.counting).toBe(false);
    act(() => { vi.advanceTimersByTime(10_000); });
    expect(result.current.seconds).toBe(1);

    act(() => { window.dispatchEvent(new Event("focus")); });
    act(() => { vi.advanceTimersByTime(1000); });
    expect(result.current.seconds).toBe(2);
  });

  it("pauses on pagehide/freeze and resumes on pageshow/resume only while visible", () => {
    const { result } = renderHook(() => useStudyTimer(KEY));
    act(() => { vi.advanceTimersByTime(2000); });

    act(() => { window.dispatchEvent(new Event("pagehide")); });
    expect(result.current.counting).toBe(false);
    expect(loadStudySeconds(KEY)).toBe(2);
    act(() => { vi.advanceTimersByTime(5000); });
    act(() => { window.dispatchEvent(new Event("pageshow")); });
    expect(result.current.counting).toBe(true);

    act(() => { vi.advanceTimersByTime(1000); });
    act(() => { document.dispatchEvent(new Event("freeze")); });
    expect(result.current.counting).toBe(false);
    act(() => { vi.advanceTimersByTime(4000); });
    act(() => { document.dispatchEvent(new Event("resume")); });
    expect(result.current.counting).toBe(true);
    act(() => { vi.advanceTimersByTime(1000); });
    expect(result.current.seconds).toBe(4);
  });

  it("does not add a document.hasFocus gate", () => {
    vi.spyOn(document, "hasFocus").mockReturnValue(false);
    const { result } = renderHook(() => useStudyTimer(KEY));
    expect(result.current.counting).toBe(true);
    act(() => { vi.advanceTimersByTime(1000); });
    expect(result.current.seconds).toBe(1);
  });

  it("flushes on unmount so closing the site keeps the accumulated time", () => {
    const { unmount } = renderHook(() => useStudyTimer(KEY));
    act(() => { vi.advanceTimersByTime(4000); });
    unmount();
    expect(loadStudySeconds(KEY)).toBe(4);

    // Revisit: a fresh mount continues from 4, not from 0.
    const again = renderHook(() => useStudyTimer(KEY));
    expect(again.result.current.seconds).toBe(4);
    act(() => { vi.advanceTimersByTime(2000); });
    expect(again.result.current.seconds).toBe(6);
  });

  it("never lowers the stored total when another tab recorded more", () => {
    saveStudySeconds(KEY, 100);
    const { result } = renderHook(() => useStudyTimer(KEY));
    // Simulate the other tab flushing a higher total, then we pause.
    saveStudySeconds(KEY, 900);
    act(() => { vi.advanceTimersByTime(1000); });
    act(() => { window.dispatchEvent(new Event("blur")); });
    expect(loadStudySeconds(KEY)).toBe(900);
    expect(result.current.seconds).toBeGreaterThanOrEqual(900);
  });

  it("keeps documents independent: each key counts its own time", () => {
    saveStudySeconds("os:material:lec-03", 42);
    const { result } = renderHook(() => useStudyTimer(KEY));
    expect(result.current.seconds).toBe(0);
    expect(window.localStorage.getItem(studyTimeStorageKey(KEY))).toBeNull();
  });

  it("switches keys by flushing the old subject before counting the new one", () => {
    const firstKey = subjectStudyTimeKey("coa");
    const secondKey = subjectStudyTimeKey("os");
    const { result, rerender } = renderHook(({ key }) => useStudyTimer(key), {
      initialProps: { key: firstKey as string | null },
    });

    act(() => { vi.advanceTimersByTime(2000); });
    rerender({ key: secondKey });
    expect(loadStudySeconds(firstKey)).toBe(2);
    expect(result.current.seconds).toBe(0);
    expect(result.current.counting).toBe(true);

    act(() => { vi.advanceTimersByTime(3000); });
    expect(result.current.seconds).toBe(3);
    act(() => { window.dispatchEvent(new Event("blur")); });
    expect(loadStudySeconds(secondKey)).toBe(3);
  });

  it("clears an active timer total without restoring the erased amount", () => {
    const key = subjectStudyTimeKey("coa");
    const { result } = renderHook(() => useStudyTimer(key));
    act(() => { vi.advanceTimersByTime(2000); });
    expect(result.current.seconds).toBe(2);

    act(() => { clearAllStudySeconds(); });
    expect(result.current.seconds).toBe(0);
    expect(loadStudySeconds(key)).toBe(0);

    act(() => { vi.advanceTimersByTime(3000); });
    expect(result.current.seconds).toBe(3);
    act(() => { window.dispatchEvent(new Event("blur")); });
    expect(loadStudySeconds(key)).toBe(3);
  });
});
