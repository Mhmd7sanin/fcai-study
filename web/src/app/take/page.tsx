import { Suspense } from "react";
import type { Metadata } from "next";
import { LoadingBlock } from "@/components/ui/loading";
import { TakeRoute } from "@/features/engine/take-route";

export const metadata: Metadata = { title: "Attempt" };

export default function TakePage() {
  return (
    <Suspense
      fallback={
        <div className="flex min-h-dvh items-center justify-center">
          <LoadingBlock label="Opening your attempt…" />
        </div>
      }
    >
      <TakeRoute />
    </Suspense>
  );
}
