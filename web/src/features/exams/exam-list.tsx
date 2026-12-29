import Link from "next/link";
import { Shuffle } from "lucide-react";
import type { Question, Subject } from "@/lib/types";
import { getBank, getExamsIndex } from "@/lib/content";
import { PageHeader } from "@/components/ui/page-header";
import { Badge } from "@/components/ui/badge";

export function ExamList({ subject }: { subject: Subject }) {
  const base = `/subjects/${subject.id}`;
  const exams = getExamsIndex(subject.id)?.exams ?? [];
  const byId = new Map((getBank(subject.id)?.questions ?? []).map((q) => [q.id, q]));
  const groups = [
    {
      key: "midterm",
      title: "Midterms",
      blurb: "Shorter papers from the current semester",
    },
    {
      key: "final",
      title: "Finals",
      blurb: "Past final papers in the order they were sat",
    },
  ] as const;

  return (
    <div>
      <PageHeader
        eyebrow="Exams"
        title="Past papers"
        description="Every historical midterm and final as a full simulation, with an optional untimed practice mode. The original papers are never modified."
      />

      {groups.map((g) => {
        const items = exams.filter((e) => e.group === g.key);
        return (
          <section key={g.key} aria-labelledby={`group-${g.key}`} className="mb-10">
            <div className="flex items-baseline justify-between gap-3 border-b border-rule pb-2">
              <h2 id={`group-${g.key}`} className="font-serif text-xl text-ink">
                {g.title}
              </h2>
              <p className="text-xs text-muted-foreground">
                {items.length} {items.length === 1 ? "paper" : "papers"}
              </p>
            </div>
            <p className="mt-2 text-sm text-ink-soft">
              {g.blurb}
              {items.length > 0 &&
                ` — ${[...new Set(items.map((e) => e.durationMinutes))].join(" · ")} min each.`}
            </p>
            <ul className="mt-4 grid gap-3 sm:grid-cols-2">
              {items.map((exam) => {
                const qs = exam.questionIds
                  .map((qid) => byId.get(qid))
                  .filter((q): q is Question => Boolean(q));
                const marks = qs.reduce((sum, q) => sum + q.marks, 0);
                const original = exam.duplicateOf
                  ? exams.find((e) => e.id === exam.duplicateOf)
                  : undefined;
                return (
                  <li
                    key={exam.id}
                    className="flex h-full flex-col rounded-lg border border-border bg-card shadow-sm p-4"
                  >
                    <div className="flex items-start justify-between gap-3">
                      <div className="min-w-0">
                        <h3 className="font-serif text-lg leading-snug text-ink">
                          {exam.title}
                        </h3>
                        <p className="mt-0.5 text-xs text-muted-foreground">{exam.dateLabel}</p>
                      </div>
                      {original && <Badge tone="gold">Same as {original.title}</Badge>}
                    </div>
                    <p className="mt-2 text-[13px] leading-relaxed text-ink-soft">
                      {exam.sourceNote ?? exam.instructions}
                    </p>
                    <p className="mt-2 text-xs text-muted-foreground">
                      {qs.length} questions · {marks} marks · {exam.durationMinutes} min simulation
                    </p>
                    <div className="mt-auto flex flex-wrap items-center gap-x-4 gap-y-1 pt-3.5 text-[13px]">
                      <Link
                        href={`${base}/exams/${exam.id}/`}
                        className="font-medium text-navy underline-offset-2 hover:underline"
                      >
                        Open exam setup →
                      </Link>
                      {exam.materialId && (
                        <Link
                          href={`${base}/materials/${exam.materialId}/`}
                          className="text-ink-soft underline-offset-2 hover:underline"
                        >
                          View paper
                        </Link>
                      )}
                    </div>
                  </li>
                );
              })}
            </ul>
          </section>
        );
      })}

      <p className="flex flex-wrap items-center gap-2 text-sm text-ink-soft">
        <Shuffle className="h-4 w-4 text-navy" aria-hidden="true" />
        Looking for freshly generated papers?
        <Link
          href={`${base}/mocks/`}
          className="font-medium text-navy underline underline-offset-2"
        >
          Go to Mocks
        </Link>
      </p>
    </div>
  );
}
