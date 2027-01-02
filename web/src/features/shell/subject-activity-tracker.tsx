"use client";

import { useEffect, useState } from "react";
import { usePathname, useSearchParams } from "next/navigation";
import subjects from "@/content/subjects.json";
import { useStudyTimer } from "@/features/viewer/use-study-timer";
import { db } from "@/lib/db";
import { resolveSubjectIdForRoute, subjectStudyTimeKey } from "@/lib/study-time";

const knownSubjectIds = new Set(subjects.map((subject) => subject.id));

/**
 * Owns the app-wide subject timer. It is mounted once from the root layout;
 * individual pages and PDF viewers keep their independent timers.
 */
export function SubjectActivityTracker() {
  const pathname = usePathname();
  const searchParams = useSearchParams();
  const query = searchParams.toString();
  const routeKey = `${pathname}?${query}`;
  const [resolution, setResolution] = useState<{
    routeKey: string;
    subjectId: string | null;
  }>({ routeKey: "", subjectId: null });

  useEffect(() => {
    let active = true;
    const params = new URLSearchParams(query);

    void resolveSubjectIdForRoute(pathname, params, {
      sessionSubjectId: async (sessionId) => (await db.sessions.get(sessionId))?.subjectId,
      resultSubjectId: async (resultId) => (await db.results.get(resultId))?.subjectId,
      isKnownSubjectId: (subjectId) => knownSubjectIds.has(subjectId),
    }).then((subjectId) => {
      if (active) setResolution({ routeKey, subjectId });
    });

    return () => {
      active = false;
    };
  }, [pathname, query, routeKey]);

  const subjectId = resolution.routeKey === routeKey ? resolution.subjectId : null;
  useStudyTimer(subjectId ? subjectStudyTimeKey(subjectId) : null);

  return null;
}
