"use client";

import Link from "next/link";
import { ArrowLeft, ExternalLink } from "lucide-react";
import type { StudyGuide, Subject } from "@/lib/types";
import { PageHeader } from "@/components/ui/page-header";
import { buttonVariants } from "@/components/ui/button";
import { PdfViewer } from "@/features/viewer/pdf-viewer";
import { cn } from "@/lib/utils";

export function GuideViewer({
  subject,
  guide,
}: {
  subject: Subject;
  guide: StudyGuide;
}) {
  const base = `/subjects/${subject.id}`;
  const ch = subject.chapters.find((c) => c.id === guide.chapterId);

  return (
    <div>
      <Link
        href={`${base}/guides/`}
        className="mb-4 inline-flex items-center gap-1.5 text-[13px] font-medium text-muted-foreground transition-colors hover:text-ink"
      >
        <ArrowLeft className="h-3.5 w-3.5" aria-hidden="true" /> Visual Study Guides
      </Link>
      <PageHeader
        eyebrow={`Study guide · Chapter ${ch?.number ?? ""}`}
        title={guide.title}
        description={guide.description}
        actions={
          <a
            href={guide.pdfUrl}
            target="_blank"
            rel="noreferrer"
            className={cn(buttonVariants({ variant: "secondary", size: "sm" }))}
          >
            <ExternalLink className="h-3.5 w-3.5" aria-hidden="true" /> Open PDF in new tab
          </a>
        }
      />
      <PdfViewer
        src={guide.pdfUrl}
        title={guide.title}
        studyKey={`${subject.id}:guide:${guide.id}`}
      />
      <div className="mt-4 flex flex-wrap items-center justify-between gap-3 text-[13px] text-muted-foreground">
        <p>
          {guide.pageCount ?? "—"} pages · Sections {guide.sectionRange ?? ch?.range} · Original
          study guide (PDF)
        </p>
        <p className="flex flex-wrap gap-4">
          {ch && (
            <Link
              href={`${base}/practice/chapter/${ch.id}/`}
              className="font-medium text-navy underline-offset-2 hover:underline"
            >
              Practice this chapter
            </Link>
          )}
          <Link
            href={`${base}/materials/`}
            className="font-medium text-navy underline-offset-2 hover:underline"
          >
            Original materials
          </Link>
        </p>
      </div>
    </div>
  );
}
