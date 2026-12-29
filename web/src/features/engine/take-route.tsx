"use client";

import Link from "next/link";
import { useSearchParams } from "next/navigation";
import { ErrorState } from "@/components/ui/loading";
import { buttonVariants } from "@/components/ui/button";
import { TakeSession } from "./take-session";

export function TakeRoute() {
  const params = useSearchParams();
  const sessionId = params.get("session");

  if (!sessionId) {
    return (
      <div className="flex min-h-dvh items-center justify-center px-5">
        <ErrorState
          title="No attempt selected"
          action={
            <Link href="/" className={buttonVariants({ size: "sm" })}>
              Back to subjects
            </Link>
          }
        >
          Open an exam, mock or practice set and press start — the attempt will appear here.
        </ErrorState>
      </div>
    );
  }

  return <TakeSession sessionId={sessionId} />;
}
