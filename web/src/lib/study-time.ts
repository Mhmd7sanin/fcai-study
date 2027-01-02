/**
 * Local study-time persistence for PDFs and subjects.
 *
 * One small key per document (`<subject>:material:<id>` / `:guide:<id>`) or
 * subject (`subject:<id>`), so each total accumulates independently and
 * survives reloads, tab closes and browser restarts. Storage is synchronous localStorage:
 * the timer must flush reliably on `pagehide`/tab-hide, where async
 * IndexedDB writes can be dropped by the browser. Writes are tiny (~50 B)
 * and throttled by the hook (every 15 s + on pause/hide/unload). Browsers
 * in private mode that throw on write fall back to an in-memory map so the
 * counter still works for the session. Never leaves the device.
 */
import { formatClock } from "./utils";

export const STUDY_TIME_PREFIX = "fcai-study:study-time:v1:";
export const STUDY_TIME_UPDATE_EVENT = "fcai-study-time:update";

export interface StudyTimeUpdate {
  /** `null` announces that all study-time totals were cleared. */
  key: string | null;
  seconds?: number;
}

export interface SubjectStudyRouteLookups {
  sessionSubjectId: (sessionId: string) => string | null | undefined | Promise<string | null | undefined>;
  resultSubjectId: (resultId: string) => string | null | undefined | Promise<string | null | undefined>;
  isKnownSubjectId: (subjectId: string) => boolean;
}

const memoryFallback = new Map<string, number>();

export function studyTimeStorageKey(key: string): string {
  return `${STUDY_TIME_PREFIX}${key}`;
}

export function subjectStudyTimeKey(subjectId: string): string {
  return `subject:${subjectId}`;
}

function isSubjectId(value: unknown): value is string {
  return typeof value === "string" && /^[a-z0-9]+(?:-[a-z0-9]+)*$/i.test(value);
}

export function subjectIdFromPathname(pathname: string): string | null {
  const segments = pathname.split("/").filter(Boolean);
  return segments[0] === "subjects" && isSubjectId(segments[1]) ? segments[1] : null;
}

/**
 * Resolve the subject to count for a route. Only `/take` and `/results` need
 * asynchronous lookups; subject routes carry their ID in the path.
 */
export async function resolveSubjectIdForRoute(
  pathname: string,
  searchParams: Pick<URLSearchParams, "get">,
  lookups: SubjectStudyRouteLookups,
): Promise<string | null> {
  const pathSubjectId = subjectIdFromPathname(pathname);
  if (pathSubjectId) return lookups.isKnownSubjectId(pathSubjectId) ? pathSubjectId : null;

  const segments = pathname.split("/").filter(Boolean);
  if (segments.length !== 1) return null;

  const route = segments[0];
  const lookup = route === "take"
    ? lookups.sessionSubjectId
    : route === "results"
      ? lookups.resultSubjectId
      : null;
  const recordId = route === "take"
    ? searchParams.get("session")
    : route === "results"
      ? searchParams.get("resultId")
      : null;
  if (!lookup || !recordId) return null;

  try {
    const subjectId = await lookup(recordId);
    return typeof subjectId === "string" &&
      isSubjectId(subjectId) &&
      lookups.isKnownSubjectId(subjectId)
      ? subjectId
      : null;
  } catch {
    // An unavailable/erased IndexedDB record is not attributed to a subject.
    return null;
  }
}

/** Notify same-tab displays without requiring storage polling. */
export function publishStudyTimeUpdate(update: StudyTimeUpdate): void {
  if (typeof window === "undefined") return;
  window.dispatchEvent(new CustomEvent<StudyTimeUpdate>(STUDY_TIME_UPDATE_EVENT, { detail: update }));
}

function sanitize(seconds: unknown): number {
  return typeof seconds === "number" && Number.isFinite(seconds) && seconds > 0
    ? Math.floor(seconds)
    : 0;
}

export function loadStudySeconds(key: string): number {
  try {
    const raw = window.localStorage.getItem(studyTimeStorageKey(key));
    if (raw === null) {
      // Absent key: 0, unless this session's writes are going to the memory
      // fallback because storage writes are being refused (private mode).
      return memoryFallback.get(key) ?? 0;
    }
    try {
      const parsed: unknown = JSON.parse(raw);
      if (typeof parsed === "number") return Math.max(sanitize(parsed), memoryFallback.get(key) ?? 0);
      if (parsed && typeof parsed === "object") {
        return Math.max(
          sanitize((parsed as { seconds?: unknown }).seconds),
          memoryFallback.get(key) ?? 0,
        );
      }
      return 0;
    } catch {
      return 0; // corrupt value — storage itself works, treat as never counted
    }
  } catch {
    // localStorage unavailable (private mode / SSR): use the memory fallback.
    return memoryFallback.get(key) ?? 0;
  }
}

export function saveStudySeconds(key: string, seconds: number): void {
  const total = sanitize(seconds);
  memoryFallback.set(key, total);
  try {
    window.localStorage.setItem(
      studyTimeStorageKey(key),
      JSON.stringify({ seconds: total, updatedAt: Date.now() }),
    );
  } catch {
    // Keep counting from the in-memory fallback for this session.
  }
  publishStudyTimeUpdate({ key, seconds: total });
}

/** Removes every PDF and subject study-time key (used by Erase-all). */
export function clearAllStudySeconds(): void {
  memoryFallback.clear();
  try {
    const doomed: string[] = [];
    for (let i = 0; i < window.localStorage.length; i++) {
      const k = window.localStorage.key(i);
      if (k?.startsWith(STUDY_TIME_PREFIX)) doomed.push(k);
    }
    doomed.forEach((k) => window.localStorage.removeItem(k));
  } catch {
    // Storage unavailable — the memory fallback is already cleared.
  }
  publishStudyTimeUpdate({ key: null });
}

/** "24:36" under an hour, "1:24:36" above — same clock format as attempt timers. */
export function formatStudyTime(totalSeconds: number): string {
  return formatClock(sanitize(totalSeconds) * 1000);
}
