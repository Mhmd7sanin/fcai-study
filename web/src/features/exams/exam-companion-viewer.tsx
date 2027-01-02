"use client";

import Link from "next/link";
import { ArrowLeft } from "lucide-react";
import type { Subject } from "@/lib/types";
import { PageHeader } from "@/components/ui/page-header";
import { PdfViewer } from "@/features/viewer/pdf-viewer";
import { examCompanionPdfUrl } from "./exam-companion-url";

export function ExamCompanionViewer({
  subject,
  examId,
  title,
  backHref,
}: {
  subject: Subject;
  examId: string;
  title: string;
  backHref: string;
}) {
  return (
    <div>
      <Link
        href={backHref}
        className="mb-4 inline-flex items-center gap-1.5 text-[13px] font-medium text-muted-foreground transition-colors hover:text-ink"
      >
        <ArrowLeft className="h-3.5 w-3.5" aria-hidden="true" /> Back to exam setup
      </Link>
      <PageHeader
        eyebrow="Exam companion · Questions, model answers & explanations"
        title={`${title} — questions & answers`}
        description="The full paper with model answers and complete explanations, in the in-site PDF viewer."
      />
      <PdfViewer
        src={examCompanionPdfUrl(subject.id, examId)}
        title={`${title} companion PDF`}
        studyKey={`${subject.id}:exam-companion:${examId}`}
      />
      <div className="mt-4 flex flex-wrap items-center justify-between gap-3 text-[13px] text-muted-foreground">
        <p>Model answers and explanations — not an official answer key.</p>
        <Link
          href={backHref}
          className="font-medium text-navy underline-offset-2 hover:underline"
        >
          Back to exam setup →
        </Link>
      </div>
    </div>
  );
}
