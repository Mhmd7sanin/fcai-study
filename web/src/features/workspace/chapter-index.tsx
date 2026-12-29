import Link from "next/link";
import type { Question, Subject } from "@/lib/types";
import { getGuidesIndex, questionsForChapter } from "@/lib/content";
import { Badge } from "@/components/ui/badge";

export function ChapterIndex({
  subject,
  questions,
}: {
  subject: Subject;
  questions: Question[];
}) {
  const guides = getGuidesIndex(subject.id)?.guides ?? [];
  const base = `/subjects/${subject.id}`;

  return (
    <section aria-labelledby="chapters-heading">
      <h2 id="chapters-heading" className="font-serif text-xl text-ink">
        Chapters
      </h2>
      <ul className="mt-3 divide-y divide-rule border-y border-rule">
        {subject.chapters.map((ch) => {
          const qs = questionsForChapter(questions, ch.id);
          const guide = guides.find((g) => g.chapterId === ch.id);
          return (
            <li
              key={ch.id}
              className="grid grid-cols-[2.25rem_minmax(0,1fr)] gap-x-3 gap-y-2 py-4 sm:grid-cols-[2.25rem_minmax(0,1fr)_auto] sm:items-center"
            >
              <span className="font-serif text-2xl leading-none text-rule-strong">
                {String(ch.number).padStart(2, "0")}
              </span>
              <div className="min-w-0">
                <p className="font-medium leading-snug text-ink">{ch.title}</p>
                <p className="mt-0.5 text-xs text-muted-foreground">
                  § {ch.range} · {qs.length} question{qs.length === 1 ? "" : "s"}
                </p>
              </div>
              <div className="col-start-2 flex flex-wrap items-center gap-2.5 sm:col-start-auto">
                {guide ? (
                  <Link
                    href={`${base}/guides/${guide.id}/`}
                    className="text-[13px] font-medium text-navy underline-offset-2 hover:underline"
                  >
                    Study guide
                  </Link>
                ) : (
                  <Badge tone="outline">Guide soon</Badge>
                )}
                <span className="text-rule-strong" aria-hidden="true">
                  ·
                </span>
                <Link
                  href={`${base}/practice/chapter/${ch.id}/`}
                  className="text-[13px] font-medium text-navy underline-offset-2 hover:underline"
                >
                  Practice
                </Link>
              </div>
            </li>
          );
        })}
      </ul>
    </section>
  );
}
