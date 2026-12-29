"use client";

import Link from "next/link";
import { useSearchParams } from "next/navigation";
import { ErrorState } from "@/components/ui/loading";
import { buttonVariants } from "@/components/ui/button";
import { ResultsView } from "./results-view";

export function ResultsRoute() {
  const params = useSearchParams();
  const resultId = params.get("resultId");

  if (!resultId) {
    return (
      <div className="flex min-h-dvh items-center justify-center px-5">
        <ErrorState
          title="No review selected"
          action={
            <Link href="/" className={buttonVariants({ size: "sm" })}>
              Back to subjects
            </Link>
          }
        >
          Finish an attempt or open a previous one from your subject page to see its review.
        </ErrorState>
      </div>
    );
  }

  return <ResultsView resultId={resultId} />;
}
