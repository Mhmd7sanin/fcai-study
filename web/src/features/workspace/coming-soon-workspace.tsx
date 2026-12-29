import Link from "next/link";
import { ArrowLeft } from "lucide-react";
import type { Subject } from "@/lib/types";
import { CountdownPanel } from "@/features/shell/countdown";
import { SubjectIcon, subjectAccent } from "@/features/shell/subject-icon";
import { cn, formatExamDate } from "@/lib/utils";

export function ComingSoonWorkspace({ subject }: { subject: Subject }) {
  const accent = subjectAccent(subject);
  return (
    <div className="flex min-h-dvh flex-col">
      <header className="border-b border-rule bg-surface">
        <div className="mx-auto w-full max-w-3xl px-6 py-5">
          <Link
            href="/"
            className="inline-flex items-center gap-2 text-[11px] font-medium uppercase tracking-[0.16em] text-muted-foreground transition-colors hover:text-ink"
          >
            <ArrowLeft className="h-3.5 w-3.5" aria-hidden="true" /> All subjects
          </Link>
        </div>
      </header>
      <main id="main" className="mx-auto w-full max-w-3xl flex-1 px-6 py-14">
        <span
          className={cn(
            "flex h-12 w-12 items-center justify-center rounded-lg border",
            accent.border,
            accent.wash,
            accent.text
          )}
        >
          <SubjectIcon subject={subject} className="h-5 w-5" />
        </span>
        <p className="eyebrow mt-6">
          {subject.courseCode} · {subject.semester}
        </p>
        <h1 className="mt-1 text-4xl leading-tight text-ink">{subject.name}</h1>
        <p className="mt-3 max-w-xl text-[15px] leading-relaxed text-ink-soft">
          {subject.description}
        </p>
        <div className="mt-8 grid gap-4 sm:grid-cols-2">
          <CountdownPanel schedule={subject.examSchedule} />
          <div className="rounded-lg border border-border bg-card shadow-sm px-4 py-3.5 text-[13px] leading-relaxed text-ink-soft">
            <p className="eyebrow !text-[10px]">Status</p>
            <p className="mt-1 font-medium text-ink">Coming soon</p>
            <p className="mt-1">
              This subject opens after Computer Architecture &amp; Organization is validated.
              Its final exam is scheduled for{" "}
              {formatExamDate(subject.examSchedule.examDate, subject.examSchedule.timezone)}.
            </p>
          </div>
        </div>
      </main>
    </div>
  );
}
