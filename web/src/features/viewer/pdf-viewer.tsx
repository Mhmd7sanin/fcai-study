"use client";

import { useEffect, useState } from "react";
import dynamic from "next/dynamic";
import type {
  DocumentManagerPlugin,
  PluginRegistry,
  UIPlugin,
  ZoomMode,
  ZoomPlugin,
} from "@embedpdf/react-pdf-viewer";
import { LoadingBlock } from "@/components/ui/loading";
import { StudyTimerBar } from "./study-timer-bar";
import { PdfPageNav } from "./pdf-page-nav";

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
 * When `studyKey` is given, a per-document study-time bar is shown in the
 * header strip ABOVE the viewer (never overlaid on the document); it counts
 * only while this tab is visible and focused and aggregates across visits.
 * Page navigation (prev / page / total / next) lives in that same header
 * strip — EmbedPDF's floating in-document chip is disabled via the UI schema.
 */
export function PdfViewer({
  src,
  title,
  height = "78dvh",
  studyKey,
}: {
  src: string;
  title: string;
  height?: string;
  studyKey?: string;
}) {
  const [urls, setUrls] = useState<{ src: string; wasm: string } | null>(null);
  const [registry, setRegistry] = useState<PluginRegistry | null>(null);
  const [activeDocId, setActiveDocId] = useState<string | null>(null);

  useEffect(() => {
    // EmbedPDF needs absolute URLs (relative paths can stall WASM init).
    setUrls({
      src: new URL(src, window.location.href).href,
      wasm: new URL("/pdfium.wasm", window.location.href).href,
    });
  }, [src]);

  const headerBar = (
    <div className="flex flex-wrap items-stretch gap-2">
      {studyKey ? <StudyTimerBar studyKey={studyKey} className="min-w-0 flex-1" /> : null}
      <PdfPageNav registry={registry} documentId={activeDocId} className="shrink-0" />
    </div>
  );

  if (!urls) {
    return (
      <div className="fcai-pdf-viewer space-y-2">
        {headerBar}
        <div
          className="rounded-lg border border-border bg-card shadow-sm"
          style={{ height }}
        >
          <LoadingBlock label="Preparing document…" />
        </div>
      </div>
    );
  }

  return (
    <div className="fcai-pdf-viewer space-y-2">
      {headerBar}
      <div
        role="region"
        aria-label={`${title} — PDF viewer`}
        className="overflow-hidden rounded-lg border border-border bg-card shadow-sm"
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
          // Always open fit-to-width so pages are readable without manual zooming,
          // especially on phones/tablets.
          zoom: { defaultZoomLevel: "fit-width" as ZoomMode },
          disabledCategories: DISABLED_CATEGORIES,
        }}
        style={{ width: "100%", height: "100%" }}
        onReady={(nextRegistry) => {
          setRegistry(nextRegistry);
          // Disable EmbedPDF's floating in-document page-controls overlay
          // entirely: page navigation lives in our header strip (PdfPageNav)
          // next to the study timer, never over the document. mergeSchema
          // replaces the overlays record wholesale, so re-declare the
          // unlock overlay exactly as shipped.
          nextRegistry.getPlugin<UIPlugin>("ui")?.provides()?.mergeSchema({
            overlays: {
              "page-controls": {
                id: "page-controls",
                position: { anchor: "bottom-center", offset: { bottom: "1.5rem" } },
                content: { type: "component", componentId: "page-controls" },
                defaultEnabled: false,
              },
              "unlock-owner-overlay": {
                id: "unlock-owner-overlay",
                position: { anchor: "bottom-right", offset: { bottom: "1.5rem", right: "1.5rem" } },
                content: { type: "component", componentId: "unlock-owner-overlay" },
                categories: ["security", "security-unlock-overlay"],
                defaultEnabled: true,
              },
            },
          });
          nextRegistry.getPlugin<UIPlugin>("ui")?.provides()?.disableOverlay("page-controls");
          // Belt and braces for fit-to-width on open: request it explicitly for
          // the active document and whenever a document opens/becomes active.
          const zoom = nextRegistry.getPlugin<ZoomPlugin>("zoom")?.provides();
          const docs = nextRegistry
            .getPlugin<DocumentManagerPlugin>("document-manager")
            ?.provides();
          if (!zoom) return;
          const fit = (id: string | null) => {
            if (id) zoom.forDocument(id).requestZoom("fit-width" as ZoomMode);
          };
          const track = (id: string | null) => {
            setActiveDocId(id);
            fit(id);
          };
          track(docs?.getActiveDocumentId() ?? null);
          docs?.onDocumentOpened((state) => track(state.id));
          docs?.onActiveDocumentChanged((e) => track(e.currentDocumentId));
        }}
      />
      </div>
    </div>
  );
}
