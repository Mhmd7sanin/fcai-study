"use client";

import Link from "next/link";
import { ArrowLeft, ExternalLink } from "lucide-react";
import type { Material, Subject } from "@/lib/types";
import { getExamsIndex } from "@/lib/content";
import { PageHeader } from "@/components/ui/page-header";
import { buttonVariants } from "@/components/ui/button";
import { PdfViewer } from "@/features/viewer/pdf-viewer";
import { cn } from "@/lib/utils";

export function MaterialViewer({
  subject,
  material,
}: {
  subject: Subject;
  material: Material;
}) {
  const base = `/subjects/${subject.id}`;
  const exam = material.examRef
    ? getExamsIndex(subject.id)?.exams.find((e) => e.id === material.examRef)
    : undefined;
  const isFile = material.kind !== "text" && Boolean(material.url);

  return (
    <div>
      <Link
        href={`${base}/materials/`}
        className="mb-4 inline-flex items-center gap-1.5 text-[13px] font-medium text-muted-foreground transition-colors hover:text-ink"
      >
        <ArrowLeft className="h-3.5 w-3.5" aria-hidden="true" /> Original Materials
      </Link>
      <PageHeader
        eyebrow={material.category === "past-exam" ? "Past exam · original file" : "Original material"}
        title={material.title}
        description={material.subtitle ?? material.description}
        actions={
          isFile ? (
            <a
              href={material.url}
              target="_blank"
              rel="noreferrer"
              className={cn(buttonVariants({ variant: "secondary", size: "sm" }))}
            >
              <ExternalLink className="h-3.5 w-3.5" aria-hidden="true" /> Original file
            </a>
          ) : undefined
        }
      />

      {material.description && material.subtitle && (
        <p className="-mt-4 mb-5 text-sm leading-relaxed text-ink-soft">
          {material.description}
        </p>
      )}

      {material.kind === "pdf" && material.url && (
        <PdfViewer
          src={material.url}
          title={material.title}
          studyKey={`${subject.id}:material:${material.id}`}
        />
      )}

      {material.kind === "image" && material.url && (
        <figure className="overflow-hidden rounded-lg border border-border bg-card shadow-sm p-2">
          <img
            src={material.url}
            alt={`Scanned page: ${material.title}`}
            className="mx-auto max-h-[80dvh] w-auto max-w-full"
          />
        </figure>
      )}

      {material.kind === "text" && (
        <div className="rounded-lg border border-border bg-card shadow-sm p-6">
          <p className="eyebrow !text-[10px]">Source text · {material.subtitle}</p>
          <pre className="mt-3 whitespace-pre-wrap font-mono text-sm leading-relaxed text-ink">
            {material.text}
          </pre>
        </div>
      )}

      <div className="mt-4 flex flex-wrap items-center justify-between gap-3 text-[13px] text-muted-foreground">
        <p>
          {material.instructor ? `${material.instructor} · ` : ""}
          {material.pageCount
            ? `${material.pageCount} ${material.pageCount === 1 ? "page" : "pages"} · `
            : ""}
          Kept exactly as distributed — not edited.
        </p>
        <div className="flex flex-wrap gap-4">
          {exam && (
            <Link
              href={`${base}/exams/${exam.id}/`}
              className="font-medium text-navy underline-offset-2 hover:underline"
            >
              Open exam setup →
            </Link>
          )}
          {material.chapterIds?.map((cid) => (
            <Link
              key={cid}
              href={`${base}/practice/chapter/${cid}/`}
              className="font-medium text-navy underline-offset-2 hover:underline"
            >
              Practice {cid}
            </Link>
          ))}
        </div>
      </div>
    </div>
  );
}
