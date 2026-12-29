"use client";

import Link from "next/link";
import type { Subject } from "@/lib/types";
import { getExamsIndex } from "@/lib/content";
import { CountdownPanel } from "./countdown";
import { SidebarNav } from "./sidebar-nav";
import { BackupDialog } from "@/features/portability/backup-dialog";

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

  return (
    <div className="flex min-h-full flex-col px-5 pb-5 pt-6">
      <Link
        href="/"
        onClick={onNavigate}
        className="self-start text-[11px] font-medium uppercase tracking-[0.16em] text-muted transition-colors hover:text-ink"
      >
        ← All subjects
      </Link>

      <div className="mt-4">
        <p className="eyebrow">
          {subject.courseCode ?? subject.shortName} · {subject.semester}
        </p>
        <Link
          href={`${base}/`}
          onClick={onNavigate}
          className="mt-1 block font-serif text-[21px] leading-[1.22] text-ink transition-colors hover:text-navy"
        >
          {subject.name}
        </Link>
        {subject.professor && (
          <p className="mt-1 text-xs text-muted">{subject.professor}</p>
        )}
      </div>

      <CountdownPanel schedule={subject.examSchedule} className="mt-4" />

      <SidebarNav subject={subject} path={path} exams={exams} onNavigate={onNavigate} />

      <div className="mt-auto pt-8">
        <div className="border-t border-rule pt-3">
          <BackupDialog className="w-full justify-start" />
          <p className="mt-1 px-2 text-[11px] leading-relaxed text-muted">
            No account, no tracking. Everything you do stays in this browser.
          </p>
        </div>
      </div>
    </div>
  );
}
