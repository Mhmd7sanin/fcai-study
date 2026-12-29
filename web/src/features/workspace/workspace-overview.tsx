import Link from "next/link";
import { ArrowRight, BookOpen, Compass, Library, Shuffle } from "lucide-react";
import type { Subject } from "@/lib/types";
import {
  getBank,
  getExamsIndex,
  getGuidesIndex,
  getMaterialsIndex,
} from "@/lib/content";
import { PageHeader } from "@/components/ui/page-header";
import { CountdownPanel } from "@/features/shell/countdown";
import { formatExamDate } from "@/lib/utils";
import { ChapterIndex } from "./chapter-index";
import { ActiveSessions, RecentAttempts } from "./activity-lists";

export function WorkspaceOverview({ subject }: { subject: Subject }) {
  const base = `/subjects/${subject.id}`;
  const questions = getBank(subject.id)?.questions ?? [];
  const materials = getMaterialsIndex(subject.id);
  const guides = getGuidesIndex(subject.id)?.guides ?? [];
  const mocks = (getExamsIndex(subject.id)?.exams ?? []).filter((e) => e.group === "mock");

  const tiles = [
    {
      href: `${base}/materials/`,
      icon: Library,
      title: "Original Materials",
      meta: `${materials?.materials.length ?? 0} files · PDFs, scans, text`,
    },
    {
      href: `${base}/guides/`,
      icon: BookOpen,
      title: "Visual Study Guides",
      meta: `${guides.length} chapter guides · original PDFs`,
    },
    {
      href: `${base}/practice/`,
      icon: Compass,
      title: "Practice",
      meta: `${questions.length} questions · untimed, check as you go`,
    },
    {
      href: `${base}/mocks/#builder`,
      icon: Shuffle,
      title: "Generate a mock",
      meta: `${mocks.length} ready mocks · seeded generator`,
    },
  ];

  return (
    <div className="space-y-10">
      <PageHeader
        eyebrow={`${subject.courseCode ?? subject.shortName} · ${subject.semester}`}
        title={subject.name}
        description={subject.description}
      />

      <section
        aria-label="Final exam"
        className="grid gap-4 md:grid-cols-[minmax(0,1.05fr)_minmax(0,1fr)]"
      >
        <CountdownPanel schedule={subject.examSchedule} className="p-5" />
        <div className="rounded-lg border border-border bg-card shadow-sm px-5 py-4 text-[13px] leading-relaxed text-ink-soft">
          <p>
            <span className="font-medium text-ink">Exam:</span>{" "}
            {formatExamDate(subject.examSchedule.examDate, subject.examSchedule.timezone)}
            {subject.examSchedule.slot ? ` · ${subject.examSchedule.slot}` : ""}
          </p>
          {subject.syllabus && (
            <p className="mt-1">
              <span className="font-medium text-ink">Scope:</span> {subject.syllabus.summary}
            </p>
          )}
          <p className="mt-2 flex flex-wrap gap-x-4 gap-y-1">
            <Link
              href={`${base}/materials/exam-schedule/`}
              className="font-medium text-navy underline-offset-2 hover:underline"
            >
              Official schedule
            </Link>
            <Link
              href={`${base}/materials/syllabus/`}
              className="font-medium text-navy underline-offset-2 hover:underline"
            >
              Syllabus file
            </Link>
          </p>
        </div>
      </section>

      <ActiveSessions subjectId={subject.id} />

      <section aria-label="Start here">
        <div className="grid gap-3 sm:grid-cols-2">
          {tiles.map((t) => (
            <Link
              key={t.href}
              href={t.href}
              className="group flex items-start gap-3.5 rounded-lg border border-border bg-card shadow-sm p-4 transition-colors hover:border-ink/45"
            >
              <t.icon className="mt-0.5 h-5 w-5 shrink-0 text-navy" aria-hidden="true" />
              <span className="min-w-0">
                <span className="flex items-center gap-1.5 font-medium text-ink">
                  {t.title}
                  <ArrowRight
                    className="h-3.5 w-3.5 text-muted-foreground transition-transform group-hover:translate-x-0.5"
                    aria-hidden="true"
                  />
                </span>
                <span className="mt-0.5 block text-xs leading-relaxed text-muted-foreground">
                  {t.meta}
                </span>
              </span>
            </Link>
          ))}
        </div>
      </section>

      <ChapterIndex subject={subject} questions={questions} />
      <RecentAttempts subjectId={subject.id} />
    </div>
  );
}
