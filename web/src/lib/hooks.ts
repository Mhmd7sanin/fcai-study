"use client";

import { useEffect, useState } from "react";
import { liveQuery } from "dexie";

/** Wall-clock timestamp that updates on an interval. Null until mounted (SSR-safe). */
export function useNow(intervalMs = 1000): number | null {
  const [now, setNow] = useState<number | null>(null);
  useEffect(() => {
    setNow(Date.now());
    const t = window.setInterval(() => setNow(Date.now()), intervalMs);
    return () => window.clearInterval(t);
  }, [intervalMs]);
  return now;
}

/** Subscribe to a Dexie liveQuery. Re-subscribes when `deps` change. */
export function useLive<T>(
  query: () => Promise<T> | T,
  deps: unknown[] = []
): T | undefined {
  const [value, setValue] = useState<T | undefined>(undefined);
  const key = JSON.stringify(deps);
  useEffect(() => {
    let active = true;
    const sub = liveQuery(query).subscribe({
      next: (v) => {
        if (active) setValue(v);
      },
      error: (e) => console.error("liveQuery failed", e),
    });
    return () => {
      active = false;
      sub.unsubscribe();
    };
    // Re-subscribe only when the serialised dependency key changes.
  }, [key]);
  return value;
}
