"use client";

import { useRef } from "react";
import {
  PDFViewer,
  type PDFViewerRef,
  type PluginRegistry,
} from "@embedpdf/react-pdf-viewer";

const VIEWER_HEIGHT = "min(85vh, 900px)";

interface PdfViewerProps {
  src: string;
  height?: string;
}

export function PdfViewer({
  src,
  height = VIEWER_HEIGHT,
}: PdfViewerProps) {
  const viewerRef = useRef<PDFViewerRef>(null);
  const registryRef = useRef<PluginRegistry | null>(null);

  const handleReady = (registry: PluginRegistry) => {
    registryRef.current = registry;
  };

  const initialDocuments = [
    {
      url: src,
      documentId: "doc-1",
      name: "Document",
      autoActivate: true,
    },
  ];

  const viewerConfig = {
    wasmUrl: "/pdfium.wasm",
    theme: { preference: "light" as const },
    tabBar: "never" as const,
    documentManager: { initialDocuments },
  };

  return (
    <div
      className="rounded-lg border border-border bg-card overflow-hidden flex flex-col"
      style={{ height }}
    >
      <div className="flex-1 min-h-0">
        <PDFViewer
          ref={viewerRef}
          className="w-full h-full"
          config={viewerConfig as unknown as Parameters<typeof PDFViewer>[0]["config"]}
          onReady={handleReady}
        />
      </div>
    </div>
  );
}
