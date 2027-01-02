import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import {
  clearAllStudySeconds,
  formatStudyTime,
  loadStudySeconds,
  resolveSubjectIdForRoute,
  saveStudySeconds,
  subjectIdFromPathname,
  subjectStudyTimeKey,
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
    saveStudySeconds(subjectStudyTimeKey("coa"), 30);
    window.localStorage.setItem("unrelated", "keep-me");
    clearAllStudySeconds();
    expect(loadStudySeconds(KEY)).toBe(0);
    expect(loadStudySeconds("os:guide:g1")).toBe(0);
    expect(loadStudySeconds(subjectStudyTimeKey("coa"))).toBe(0);
    expect(window.localStorage.getItem("unrelated")).toBe("keep-me");
  });

  it("survives localStorage throwing (private mode) via the memory fallback", () => {
    window.localStorage.setItem(studyTimeStorageKey(KEY), JSON.stringify({ seconds: 10 }));
    vi.spyOn(Storage.prototype, "setItem").mockImplementation(() => {
      throw new DOMException("denied", "QuotaExceededError");
    });
    saveStudySeconds(KEY, 123);
    vi.spyOn(Storage.prototype, "getItem").mockImplementation(() => {
      throw new DOMException("denied", "SecurityError");
    });
    expect(loadStudySeconds(KEY)).toBe(123);
  });
});

describe("subject route attribution", () => {
  const lookups = {
    sessionSubjectId: vi.fn(async (sessionId: string) => sessionId === "s1" ? "coa" : null),
    resultSubjectId: vi.fn(async (resultId: string) => resultId === "r1" ? "os" : null),
    isKnownSubjectId: (subjectId: string) => subjectId === "coa" || subjectId === "os",
  };

  beforeEach(() => {
    lookups.sessionSubjectId.mockClear();
    lookups.resultSubjectId.mockClear();
  });

  it("uses the ID from subject routes, including nested routes", async () => {
    expect(subjectIdFromPathname("/subjects/coa")).toBe("coa");
    expect(await resolveSubjectIdForRoute(
      "/subjects/coa/materials/textbook",
      new URLSearchParams(),
      lookups,
    )).toBe("coa");
    expect(lookups.sessionSubjectId).not.toHaveBeenCalled();
  });

  it("resolves top-level attempts and reviews from their IndexedDB record IDs", async () => {
    expect(await resolveSubjectIdForRoute(
      "/take",
      new URLSearchParams("session=s1"),
      lookups,
    )).toBe("coa");
    expect(lookups.sessionSubjectId).toHaveBeenCalledWith("s1");

    expect(await resolveSubjectIdForRoute(
      "/results",
      new URLSearchParams("resultId=r1"),
      lookups,
    )).toBe("os");
    expect(lookups.resultSubjectId).toHaveBeenCalledWith("r1");
  });

  it("does not attribute home, unknown, malformed, or unresolved routes", async () => {
    for (const route of [
      "/",
      "/library",
      "/take/extra",
      "/results/extra",
      "/subjects/",
      "/subjects/not-a-subject",
    ]) {
      expect(await resolveSubjectIdForRoute(route, new URLSearchParams(), lookups)).toBeNull();
    }
    expect(await resolveSubjectIdForRoute(
      "/take",
      new URLSearchParams("session=missing"),
      lookups,
    )).toBeNull();
    expect(await resolveSubjectIdForRoute(
      "/results",
      new URLSearchParams(),
      lookups,
    )).toBeNull();
  });

  it("treats failed IndexedDB lookups and invalid subject IDs as unresolved", async () => {
    const failingLookups = {
      sessionSubjectId: async () => {
        throw new Error("IndexedDB unavailable");
      },
      resultSubjectId: async () => "not a valid subject",
      isKnownSubjectId: (subjectId: string) => subjectId === "coa" || subjectId === "os",
    };
    expect(await resolveSubjectIdForRoute(
      "/take",
      new URLSearchParams("session=s1"),
      failingLookups,
    )).toBeNull();
    expect(await resolveSubjectIdForRoute(
      "/results",
      new URLSearchParams("resultId=r1"),
      failingLookups,
    )).toBeNull();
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
