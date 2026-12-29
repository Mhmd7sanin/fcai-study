"use client";

import { useEffect, useState } from "react";
import dynamic from "next/dynamic";
import { LoadingBlock } from "@/components/ui/loading";

const EmbedPdf = dynamic(
  () => import("@embedpdf/react-pdf-viewer").then((m) => m.PDFViewer),
  { ssr: false, loading: () => <LoadingBlock label="Loading PDF engine…" /> }
);

/** Editing tools are irrelevant for study documents; hide them for a calm viewer. */
const DISABLED_CATEGORIES = [
  "form",
  "redaction",
  "insert",
  "mode-form",
  "mode-redact",
  "mode-insert",
  "mode-shapes",
  "shape",
  "annotation-shape",
  "document-open",
  "document-close",
  "document-export",
  "document-protect",
];

/**
 * EmbedPDF viewer for original materials and study guides.
 * PDFium WASM is loaded from our own /public (no CDN, no external fonts).
 */
export function PdfViewer({
  src,
  title,
  height = "78dvh",
}: {
  src: string;
  title: string;
  height?: string;
}) {
  const [urls, setUrls] = useState<{ src: string; wasm: string } | null>(null);

  useEffect(() => {
    // EmbedPDF needs absolute URLs (relative paths can stall WASM init).
    setUrls({
      src: new URL(src, window.location.href).href,
      wasm: new URL("/pdfium.wasm", window.location.href).href,
    });
  }, [src]);

  if (!urls) {
    return (
      <div
        className="rounded-[4px] border border-rule bg-surface"
        style={{ height }}
      >
        <LoadingBlock label="Preparing document…" />
      </div>
    );
  }

  return (
    <div
      role="region"
      aria-label={`${title} — PDF viewer`}
      className="overflow-hidden rounded-[4px] border border-rule bg-surface"
      style={{ height }}
    >
      <EmbedPdf
        key={urls.src}
        config={{
          src: urls.src,
          wasmUrl: urls.wasm,
          worker: true,
          fontFallback: null,
          tabBar: "never",
          theme: { preference: "light" },
          disabledCategories: DISABLED_CATEGORIES,
        }}
        style={{ width: "100%", height: "100%" }}
      />
    </div>
  );
}
