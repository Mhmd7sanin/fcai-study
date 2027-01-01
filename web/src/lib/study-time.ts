/**
 * Per-PDF study-time persistence.
 *
 * One small key per document (`<subject>:material:<id>` / `:guide:<id>`), so
 * every PDF accumulates its own total independently and survives reloads,
 * tab closes and browser restarts. Storage is synchronous localStorage:
 * the timer must flush reliably on `pagehide`/tab-hide, where async
 * IndexedDB writes can be dropped by the browser. Writes are tiny (~50 B)
 * and throttled by the hook (every 15 s + on pause/hide/unload). Browsers
 * in private mode that throw on write fall back to an in-memory map so the
 * counter still works for the session. Never leaves the device.
 */
import { formatClock } from "./utils";

export const STUDY_TIME_PREFIX = "fcai-study:study-time:v1:";

const memoryFallback = new Map<string, number>();

export function studyTimeStorageKey(key: string): string {
  return `${STUDY_TIME_PREFIX}${key}`;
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
      if (typeof parsed === "number") return sanitize(parsed);
      if (parsed && typeof parsed === "object") {
        return sanitize((parsed as { seconds?: unknown }).seconds);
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
}

/** Removes every per-PDF study-time key (used by Erase-all). */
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
}

/** "24:36" under an hour, "1:24:36" above — same clock format as attempt timers. */
export function formatStudyTime(totalSeconds: number): string {
  return formatClock(sanitize(totalSeconds) * 1000);
}
