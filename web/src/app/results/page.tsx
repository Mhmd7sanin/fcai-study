import { Suspense } from "react";
import type { Metadata } from "next";
import { LoadingBlock } from "@/components/ui/loading";
import { ResultsRoute } from "@/features/results/results-route";

export const metadata: Metadata = { title: "Review" };

export default function ResultsPage() {
  return (
    <Suspense
      fallback={
        <div className="flex min-h-dvh items-center justify-center">
          <LoadingBlock label="Loading your review…" />
        </div>
      }
    >
      <ResultsRoute />
    </Suspense>
  );
}
