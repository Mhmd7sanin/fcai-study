"use client";

import { useState, type ReactNode } from "react";
import Link from "next/link";
import { BookOpen, Bookmark, ChevronRight, Compass, Library, Shuffle } from "lucide-react";
import type { ExamDef, Subject } from "@/lib/types";
import { cn } from "@/lib/utils";

interface NavProps {
  subject: Subject;
  path: string;
  exams: ExamDef[];
  onNavigate?: () => void;
}

function linkClass(active: boolean): string {
  return cn(
    "flex items-center gap-2.5 rounded-[3px] px-2 py-1.5 text-[13.5px] leading-snug transition-colors",
    active ? "bg-navy-wash font-medium text-navy" : "text-ink-soft hover:bg-ink/5 hover:text-ink"
  );
}

function SectionTitle({ children }: { children: ReactNode }) {
  return (
    <p className="px-2 pb-1 text-[10.5px] font-semibold uppercase tracking-[0.16em] text-muted">
      {children}
    </p>
  );
}

function ExamGroup({
  label,
  items,
  baseHref,
  path,
  onNavigate,
  extra,
}: {
  label: string;
  items: ExamDef[];
  baseHref: string;
  path: string;
  onNavigate?: () => void;
  extra?: ReactNode;
}) {
  const hrefFor = (exam: ExamDef) => `${baseHref}/${exam.id}`;
  const hasActive = items.some((it) => path === hrefFor(it) || path.startsWith(hrefFor(it) + "/"));
  const [open, setOpen] = useState(hasActive);

  return (
    <div>
      <button
        type="button"
        aria-expanded={open}
        onClick={() => setOpen((v) => !v)}
        className="flex w-full items-center gap-2 rounded-[3px] px-2 py-1.5 text-left text-[13px] font-semibold text-ink-soft transition-colors hover:bg-ink/5 hover:text-ink"
      >
        <ChevronRight
          className={cn("h-3.5 w-3.5 text-muted transition-transform", open && "rotate-90")}
          aria-hidden="true"
        />
        <span>{label}</span>
        <span className="ml-auto text-[11px] font-normal text-muted">{items.length}</span>
      </button>
      {open && (
        <ul className="mb-1 ml-[15px] mt-0.5 space-y-0.5 border-l border-rule pl-2">
          {items.map((exam) => {
            const active = path === hrefFor(exam) || path.startsWith(hrefFor(exam) + "/");
            return (
              <li key={exam.id}>
                <Link
                  href={`${hrefFor(exam)}/`}
                  onClick={onNavigate}
                  aria-current={active ? "page" : undefined}
                  className={linkClass(active)}
                >
                  <span className="truncate">{exam.title}</span>
                  {exam.duplicateOf && (
                    <span className="ml-auto text-[10px] uppercase tracking-wide text-muted">dup</span>
                  )}
                </Link>
              </li>
            );
          })}
          {extra}
        </ul>
      )}
    </div>
  );
}

export function SidebarNav({ subject, path, exams, onNavigate }: NavProps) {
  const base = `/subjects/${subject.id}`;
  const midterms = exams.filter((e) => e.group === "midterm");
  const finals = exams.filter((e) => e.group === "final");
  const mocks = exams.filter((e) => e.group === "mock");
  const isActive = (href: string) => path === href || path.startsWith(href + "/");

  return (
    <nav aria-label="Subject sections" className="mt-6 space-y-5">
      <div className="space-y-0.5">
        <SectionTitle>Study</SectionTitle>
        <Link href={`${base}/materials/`} onClick={onNavigate} aria-current={isActive(`${base}/materials`) ? "page" : undefined} className={linkClass(isActive(`${base}/materials`))}>
          <Library className="h-4 w-4 shrink-0" aria-hidden="true" /> Original Materials
        </Link>
        <Link href={`${base}/guides/`} onClick={onNavigate} aria-current={isActive(`${base}/guides`) ? "page" : undefined} className={linkClass(isActive(`${base}/guides`))}>
          <BookOpen className="h-4 w-4 shrink-0" aria-hidden="true" /> Visual Study Guides
        </Link>
      </div>

      <div className="space-y-0.5">
        <SectionTitle>Exams</SectionTitle>
        <ExamGroup label="Midterms" items={midterms} baseHref={`${base}/exams`} path={path} onNavigate={onNavigate} />
        <ExamGroup label="Finals" items={finals} baseHref={`${base}/exams`} path={path} onNavigate={onNavigate} />
        <ExamGroup
          label="Mocks"
          items={mocks}
          baseHref={`${base}/mocks`}
          path={path}
          onNavigate={onNavigate}
          extra={
            <li>
              <Link href={`${base}/mocks/#builder`} onClick={onNavigate} className={linkClass(false)}>
                <Shuffle className="h-3.5 w-3.5 shrink-0" aria-hidden="true" /> Generate a mock
              </Link>
            </li>
          }
        />
      </div>

      <div className="space-y-0.5">
        <SectionTitle>Practice</SectionTitle>
        <Link href={`${base}/practice/`} onClick={onNavigate} aria-current={isActive(`${base}/practice`) ? "page" : undefined} className={linkClass(isActive(`${base}/practice`))}>
          <Compass className="h-4 w-4 shrink-0" aria-hidden="true" /> By Chapter or Lecture
        </Link>
        <Link href={`${base}/saved/`} onClick={onNavigate} aria-current={isActive(`${base}/saved`) ? "page" : undefined} className={linkClass(isActive(`${base}/saved`))}>
          <Bookmark className="h-4 w-4 shrink-0" aria-hidden="true" /> Saved Questions
        </Link>
      </div>
    </nav>
  );
}
