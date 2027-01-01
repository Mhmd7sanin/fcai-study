"use client";

/**
 * Dedicated page-navigation control for the viewer header (prev / page
 * input / total / next), wired to EmbedPDF's scroll plugin. It lives in
 * our header bar above the viewer — the floating in-document chip is
 * disabled in pdf-viewer.tsx.
 */
import { useEffect, useRef, useState } from "react";
import { ChevronLeft, ChevronRight } from "lucide-react";
import type { PluginRegistry, ScrollPlugin } from "@embedpdf/react-pdf-viewer";
import { Button } from "@/components/ui/button";
import { cn } from "@/lib/utils";

interface PdfPageNavProps {
  registry: PluginRegistry | null;
  documentId: string | null;
  className?: string;
}

export function PdfPageNav({ registry, documentId, className }: PdfPageNavProps) {
  const [currentPage, setCurrentPage] = useState(0);
  const [totalPages, setTotalPages] = useState(0);
  const [draft, setDraft] = useState("");
  const editingRef = useRef(false);

  const scroll = registry?.getPlugin<ScrollPlugin>("scroll")?.provides() ?? null;
  const scope = scroll ? (documentId ? scroll.forDocument(documentId) : scroll) : null;

  useEffect(() => {
    if (!scope) return;
    const sync = () => {
      const page = scope.getCurrentPage();
      const total = scope.getTotalPages();
      setCurrentPage(page);
      setTotalPages(total);
      if (!editingRef.current) setDraft(page > 0 ? String(page) : "");
    };
    sync();
    const offPage = scope.onPageChange(() => sync());
    const offLayout = scroll?.onLayoutReady(() => sync());
    return () => {
      offPage?.();
      offLayout?.();
    };
  }, [registry, documentId]);

  const goTo = (page: number) => {
    if (!scope || totalPages === 0) return;
    const target = Math.min(Math.max(1, Math.floor(page)), totalPages);
    if (Number.isFinite(target) && target > 0) {
      scope.scrollToPage({ pageNumber: target, behavior: "smooth" });
    }
  };

  const commitDraft = () => {
    editingRef.current = false;
    const parsed = Number.parseInt(draft.replace(/[^\d]/g, ""), 10);
    if (Number.isFinite(parsed)) goTo(parsed);
    else setDraft(currentPage > 0 ? String(currentPage) : "");
  };

  const unknown = totalPages === 0;

  return (
    <div
      data-testid="pdf-page-nav"
      className={cn(
        "inline-flex items-center gap-1 rounded-lg border border-border bg-card px-1.5 py-1 shadow-sm",
        className,
      )}
      aria-label="Page navigation"
    >
      <Button
        variant="ghost"
        size="icon"
        disabled={unknown || currentPage <= 1}
        onClick={() => scope?.scrollToPreviousPage("smooth")}
        aria-label="Previous page"
        title="Previous page"
      >
        <ChevronLeft />
      </Button>
      <input
        value={draft}
        disabled={unknown}
        onFocus={() => { editingRef.current = true; }}
        onChange={(e) => setDraft(e.target.value.replace(/[^\d]/g, ""))}
        onBlur={commitDraft}
        onKeyDown={(e) => {
          if (e.key === "Enter") { e.preventDefault(); commitDraft(); (e.target as HTMLInputElement).blur(); }
          else if (e.key === "Escape") { editingRef.current = false; setDraft(String(currentPage || "")); }
        }}
        inputMode="numeric"
        aria-label="Page number"
        placeholder="–"
        className="h-7 w-12 rounded border border-border bg-surface text-center text-sm tabular-nums outline-none focus:border-navy disabled:opacity-50"
      />
      <span className="px-1 text-[13px] whitespace-nowrap text-muted-foreground tabular-nums" aria-hidden="true">
        / {unknown ? "—" : totalPages}
      </span>
      <Button
        variant="ghost"
        size="icon"
        disabled={unknown || (totalPages > 0 && currentPage >= totalPages)}
        onClick={() => scope?.scrollToNextPage("smooth")}
        aria-label="Next page"
        title="Next page"
      >
        <ChevronRight />
      </Button>
    </div>
  );
}
