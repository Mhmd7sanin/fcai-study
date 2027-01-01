"use client";

import Link from "next/link";
import { ChevronLeft } from "lucide-react";
import { cn } from "@/lib/utils";
import type { Subject } from "@/lib/types";
import { getExamsIndex } from "@/lib/content";
import { CountdownPanel } from "./countdown";
import { SidebarNav } from "./sidebar-nav";
import { SubjectIcon, subjectAccent } from "./subject-icon";
import { BackupDialog } from "@/features/portability/backup-dialog";
import { GithubLinks } from "./github-links";

export function SidebarContent({
  subject,
  path,
  onNavigate,
}: {
  subject: Subject;
  path: string;
  onNavigate?: () => void;
}) {
  const exams = getExamsIndex(subject.id)?.exams ?? [];
  const base = `/subjects/${subject.id}`;
  const accent = subjectAccent(subject);

  return (
    <div className="flex min-h-full flex-col pb-4">
      <div className="flex h-14 shrink-0 items-center border-b border-sidebar-border px-4">
        <Link
          href={`${base}/`}
          onClick={onNavigate}
          className="flex min-w-0 items-center gap-2.5 font-semibold tracking-tight text-sidebar-foreground"
        >
          <span
            className={cn(
              "flex size-8 shrink-0 items-center justify-center rounded-lg border bg-background ring-1 ring-foreground/5",
              accent.border,
              accent.wash,
              accent.text
            )}
          >
            <SubjectIcon subject={subject} className="size-4" />
          </span>
          <span className="min-w-0">
            <span className="block truncate text-sm leading-tight">{subject.shortName}</span>
            <span className="block truncate text-[11px] font-normal leading-tight text-muted-foreground">
              {subject.courseCode} · {subject.semester}
            </span>
          </span>
        </Link>
      </div>

      <div className="px-4 pt-4">
        <Link
          href="/"
          onClick={onNavigate}
          className="inline-flex items-center gap-1 text-xs font-medium text-muted-foreground transition-colors hover:text-foreground"
        >
          <ChevronLeft className="size-3.5" aria-hidden="true" />
          All subjects
        </Link>
        <Link
          href={`${base}/`}
          onClick={onNavigate}
          className="mt-2 block text-[15px] font-semibold leading-snug tracking-tight text-sidebar-foreground transition-colors hover:text-primary"
        >
          {subject.name}
        </Link>
        {subject.professor && (
          <p className="mt-1 text-xs leading-relaxed text-muted-foreground">
            Course professor · {subject.professor}
          </p>
        )}
      </div>

      <div className="px-4">
        <CountdownPanel schedule={subject.examSchedule} className="mt-4" />
      </div>

      <div className="px-2">
        <SidebarNav subject={subject} path={path} exams={exams} onNavigate={onNavigate} />
      </div>

      <div className="mt-auto px-4 pt-8">
        <div className="border-t border-sidebar-border pt-3">
          <GithubLinks />
        </div>
        <div className="mt-3 border-t border-sidebar-border pt-3">
          <BackupDialog className="w-full justify-start" />
          <p className="mt-1 px-2 text-[11px] leading-relaxed text-muted-foreground">
            No account, no tracking. Everything you do stays in this browser.
          </p>
        </div>
      </div>
    </div>
  );
}
