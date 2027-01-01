import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import {
  clearAllStudySeconds,
  formatStudyTime,
  loadStudySeconds,
  saveStudySeconds,
  studyTimeStorageKey,
} from "@/lib/study-time";

const KEY = "coa:material:textbook";

beforeEach(() => {
  clearAllStudySeconds();
  window.localStorage.clear();
});

afterEach(() => {
  vi.restoreAllMocks();
});

describe("per-PDF study-time storage", () => {
  it("round-trips seconds and namespaces keys per document", () => {
    saveStudySeconds(KEY, 600);
    saveStudySeconds("os:material:lec-03", 42);
    expect(loadStudySeconds(KEY)).toBe(600);
    expect(loadStudySeconds("os:material:lec-03")).toBe(42);
    expect(window.localStorage.getItem(studyTimeStorageKey(KEY))).toContain('"seconds":600');
  });

  it("returns 0 for missing or corrupt values", () => {
    expect(loadStudySeconds("never:opened")).toBe(0);
    window.localStorage.setItem(studyTimeStorageKey(KEY), "{not json");
    expect(loadStudySeconds(KEY)).toBe(0);
    window.localStorage.setItem(studyTimeStorageKey(KEY), JSON.stringify({ seconds: -5 }));
    expect(loadStudySeconds(KEY)).toBe(0);
    window.localStorage.setItem(studyTimeStorageKey(KEY), "90");
    expect(loadStudySeconds(KEY)).toBe(90);
  });

  it("clearAllStudySeconds removes only study-time keys", () => {
    saveStudySeconds(KEY, 10);
    saveStudySeconds("os:guide:g1", 20);
    window.localStorage.setItem("unrelated", "keep-me");
    clearAllStudySeconds();
    expect(loadStudySeconds(KEY)).toBe(0);
    expect(loadStudySeconds("os:guide:g1")).toBe(0);
    expect(window.localStorage.getItem("unrelated")).toBe("keep-me");
  });

  it("survives localStorage throwing (private mode) via the memory fallback", () => {
    vi.spyOn(Storage.prototype, "setItem").mockImplementation(() => {
      throw new DOMException("denied", "QuotaExceededError");
    });
    vi.spyOn(Storage.prototype, "getItem").mockImplementation(() => {
      throw new DOMException("denied", "SecurityError");
    });
    saveStudySeconds(KEY, 123);
    expect(loadStudySeconds(KEY)).toBe(123);
  });
});

describe("formatStudyTime", () => {
  it("formats mm:ss under an hour and h:mm:ss above", () => {
    expect(formatStudyTime(0)).toBe("00:00");
    expect(formatStudyTime(65)).toBe("01:05");
    expect(formatStudyTime(600)).toBe("10:00");
    expect(formatStudyTime(3661)).toBe("1:01:01");
  });
});
