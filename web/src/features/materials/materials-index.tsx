import Link from "next/link";
import { Eye, Library } from "lucide-react";
import type { Subject } from "@/lib/types";
import { getExamsIndex, getMaterialsIndex } from "@/lib/content";
import { PageHeader } from "@/components/ui/page-header";
import { EmptyState } from "@/components/ui/empty-state";
import { buttonVariants } from "@/components/ui/button";
import { StudyTimeBadge } from "@/features/viewer/study-time-badge";

export function MaterialsIndex({ subject }: { subject: Subject }) {
  const base = `/subjects/${subject.id}`;
  const index = getMaterialsIndex(subject.id);
  const exams = getExamsIndex(subject.id)?.exams ?? [];

  if (!index) {
    return (
      <div>
        <PageHeader eyebrow="Study" title="Original Materials" />
        <EmptyState icon={Library} title="No materials published yet">
          Files for this subject have not been added yet.
        </EmptyState>
      </div>
    );
  }

  return (
    <div>
      <PageHeader
        eyebrow="Study"
        title="Original Materials"
        description="The professor's files exactly as distributed — textbook, lectures, labs, past papers, schedule and syllabus. Nothing here is edited or rewritten."
      />
      <div className="space-y-10">
        {index.categories.map((cat) => {
          const items = index.materials.filter((m) => m.category === cat.id);
          if (items.length === 0) return null;
          return (
            <section key={cat.id} aria-labelledby={`cat-${cat.id}`}>
              <div className="flex items-baseline justify-between gap-3 border-b border-rule pb-2">
                <h2 id={`cat-${cat.id}`} className="font-serif text-xl text-ink">
                  {cat.title}
                </h2>
                <p className="text-xs text-muted-foreground">
                  {items.length} {items.length === 1 ? "file" : "files"}
                </p>
              </div>
              <p className="mt-2 text-sm text-ink-soft">{cat.description}</p>
              <ul className="mt-4 grid gap-3 sm:grid-cols-2">
                {items.map((m) => {
                  const exam = m.examRef ? exams.find((e) => e.id === m.examRef) : undefined;
                  return (
                    <li
                      key={m.id}
                      className="flex h-full flex-col rounded-lg border border-border bg-card shadow-sm p-4"
                    >
                      <div className="flex items-start justify-between gap-3">
                        <div className="min-w-0">
                          <p className="font-medium leading-snug text-ink">{m.title}</p>
                          {m.subtitle && (
                            <p className="mt-0.5 text-xs text-muted-foreground">{m.subtitle}</p>
                          )}
                          {m.instructor && (
                            <p className="mt-0.5 text-[11px] font-medium text-muted-foreground">
                              Lecturer · {m.instructor}
                            </p>
                          )}
                        </div>
                        {m.code && (
                          <span className="shrink-0 rounded-md bg-ink/[0.06] px-1.5 py-0.5 font-mono text-[10px] font-medium uppercase tracking-wide text-ink-soft">
                            {m.code}
                          </span>
                        )}
                      </div>
                      {m.description && (
                        <p className="mt-2 text-[13px] leading-relaxed text-ink-soft">
                          {m.description}
                        </p>
                      )}
                      <div className="mt-auto flex flex-wrap items-center gap-x-3 gap-y-2 pt-3.5 text-[13px]">
                        <Link
                          href={`${base}/materials/${m.id}/`}
                          className={buttonVariants({ size: "sm" })}
                          aria-label={`Open ${m.title} in the viewer`}
                        >
                          <Eye className="h-3.5 w-3.5" aria-hidden="true" />
                          Open in viewer
                        </Link>
                        {m.kind !== "text" && m.url && (
                          <a
                            href={m.url}
                            target="_blank"
                            rel="noreferrer"
                            className={buttonVariants({ variant: "ghost", size: "sm" })}
                          >
                            Original file ↗
                          </a>
                        )}
                        {exam && (
                          <Link
                            href={`${base}/exams/${exam.id}/`}
                            className="text-ink-soft underline-offset-2 hover:underline"
                          >
                            Exam · {exam.questionIds.length} Qs
                          </Link>
                        )}
                        <span className="ml-auto inline-flex items-center gap-3">
                          {m.kind === "pdf" ? (
                            <StudyTimeBadge studyKey={`${subject.id}:material:${m.id}`} />
                          ) : null}
                          {m.kind !== "text" && m.pageCount ? (
                            <span className="text-xs text-muted-foreground">
                              {m.pageCount} {m.pageCount === 1 ? "page" : "pages"}
                            </span>
                          ) : null}
                        </span>
                      </div>
                    </li>
                  );
                })}
              </ul>
            </section>
          );
        })}
      </div>
    </div>
  );
}
