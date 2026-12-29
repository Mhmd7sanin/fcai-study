"use client";

import { useCallback } from "react";
import { useRouter } from "next/navigation";
import type { CreateSessionInput } from "@/lib/session";
import { createSession } from "@/lib/session";
import { persistSession } from "@/lib/attempts";

/** Creates a session in IndexedDB and navigates to the focus-mode runner. */
export function useStartSession() {
  const router = useRouter();
  return useCallback(
    async (input: CreateSessionInput) => {
      const session = createSession(input);
      await persistSession(session);
      router.push(`/take/?session=${encodeURIComponent(session.id)}`);
      return session;
    },
    [router]
  );
}
