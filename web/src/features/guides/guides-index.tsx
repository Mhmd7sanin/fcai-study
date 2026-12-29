import Link from "next/link";
import { BookOpen } from "lucide-react";
import type { Subject } from "@/lib/types";
import { getGuidesIndex } from "@/lib/content";
import { PageHeader } from "@/components/ui/page-header";
import { buttonVariants } from "@/components/ui/button";
import { EmptyState } from "@/components/ui/empty-state";

export function GuidesIndex({ subject }: { subject: Subject }) {
  const base = `/subjects/${subject.id}`;
  const guides = getGuidesIndex(subject.id)?.guides ?? [];

  return (
    <div>
      <PageHeader
        eyebrow="Study"
        title="Visual Study Guides"
        description="Original, chapter-by-chapter explanations written for this course — diagrams, worked examples and exam notes. Kept separate from the original materials."
      />

      {guides.length === 0 ? (
        <EmptyState icon={BookOpen} title="No study guides yet">
          Guides for this subject have not been published yet.
        </EmptyState>
      ) : (
        <ul className="space-y-4">
          {guides.map((g) => {
            const ch = subject.chapters.find((c) => c.id === g.chapterId);
            return (
              <li
                key={g.id}
                className="grid gap-4 rounded-lg border border-border bg-card shadow-sm p-5 sm:grid-cols-[auto_minmax(0,1fr)_auto] sm:items-start"
              >
                <span className="flex h-12 w-12 items-center justify-center rounded-lg bg-navy-wash font-serif text-lg text-navy">
                  {String(ch?.number ?? "").padStart(2, "0")}
                </span>
                <div className="min-w-0">
                  <h2 className="font-serif text-xl leading-snug text-ink">{g.title}</h2>
                  <p className="mt-1 text-xs text-muted-foreground">
                    Sections {g.sectionRange ?? ch?.range} · {g.pageCount ?? "—"} pages · PDF
                  </p>
                  {g.description && (
                    <p className="mt-2 text-sm leading-relaxed text-ink-soft">{g.description}</p>
                  )}
                  <p className="mt-2.5 flex flex-wrap gap-x-4 gap-y-1 text-[13px]">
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
                <Link
                  href={`${base}/guides/${g.id}/`}
                  className={buttonVariants({ size: "sm", className: "self-start" })}
                >
                  <BookOpen className="h-3.5 w-3.5" aria-hidden="true" /> Open guide
                </Link>
              </li>
            );
          })}
        </ul>
      )}

      <p className="mt-6 text-xs leading-relaxed text-muted-foreground">
        These guides are supplementary explanations. The textbook, lectures and past papers in
        Original Materials remain the primary source and are never altered.
      </p>
    </div>
  );
}
