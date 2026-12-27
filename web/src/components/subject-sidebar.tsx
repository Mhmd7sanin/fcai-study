"use client";

import {
  BookOpen,
  FileText,
  Save,
  Settings,
  LayoutList,
} from "lucide-react";
import { ExamCountdown } from "./exam-countdown";
import { cn } from "@/lib/utils";

interface SubjectSidebarProps {
  subjectId: string;
  subjectName: string;
  examDate?: string;
  className?: string;
}

export function SubjectSidebar({
  subjectId,
  subjectName,
  examDate,
  className,
}: SubjectSidebarProps) {
  return (
    <aside
      className={cn(
        "hidden lg:flex lg:w-72 flex-col border-r border-border bg-sidebar",
        className,
      )}
    >
      <div className="flex flex-col gap-0">
        <div className="p-4 border-b border-border">
          <h2 className="text-sm font-serif font-bold text-foreground tracking-tight">
            {subjectName}
          </h2>
          <p className="mt-1 text-xs text-muted-foreground">{subjectId}</p>
          <ExamCountdown examDate={examDate} className="mt-3" />
        </div>

        <div className="px-4 py-3">
          <h3 className="text-[10px] font-semibold uppercase tracking-wider text-muted-foreground mb-3">
            Study
          </h3>
          <nav className="space-y-1">
            <a
              href={`/subjects/${subjectId}/materials`}
              className="flex items-center gap-3 rounded-lg px-3 py-2 text-sm text-muted-foreground hover:bg-accent transition-colors"
            >
              <FileText className="w-4 h-4" />
              <span>Original Materials</span>
            </a>
            <a
              href={`/subjects/${subjectId}/study-guides`}
              className="flex items-center gap-3 rounded-lg px-3 py-2 text-sm text-muted-foreground hover:bg-accent transition-colors"
            >
              <BookOpen className="w-4 h-4" />
              <span>Visual Study Guides</span>
            </a>
          </nav>
        </div>

        <div className="px-4 py-3">
          <h3 className="text-[10px] font-semibold uppercase tracking-wider text-muted-foreground mb-3">
            Exams
          </h3>
          <nav className="space-y-1">
            <details className="group">
              <summary className="flex items-center gap-2 rounded-lg px-3 py-2 text-sm text-muted-foreground hover:bg-accent transition-colors list-none">
                <span>▾</span> Midterms
              </summary>
              <div className="ml-3 space-y-0.5">
                <a
                  href={`/subjects/${subjectId}/exams/midterm-2026-p1`}
                  className="flex items-center gap-2 rounded-lg px-3 py-1.5 text-xs text-muted-foreground hover:bg-accent/50 transition-colors"
                >
                  <span className="w-1.5 h-1.5 rounded-full bg-muted" />
                  <span>Midterm 2026 (Part 1)</span>
                </a>
                <a
                  href={`/subjects/${subjectId}/exams/midterm-2026-p2`}
                  className="flex items-center gap-2 rounded-lg px-3 py-1.5 text-xs text-muted-foreground hover:bg-accent/50 transition-colors"
                >
                  <span className="w-1.5 h-1.5 rounded-full bg-muted" />
                  <span>Midterm 2026 (Part 2)</span>
                </a>
              </div>
            </details>
            <details className="group">
              <summary className="flex items-center gap-2 rounded-lg px-3 py-2 text-sm text-muted-foreground hover:bg-accent transition-colors list-none">
                <span>▾</span> Finals
              </summary>
              <div className="ml-3 space-y-0.5">
                <a
                  href={`/subjects/${subjectId}/exams/final-2017`}
                  className="flex items-center gap-2 rounded-lg px-3 py-1.5 text-xs text-muted-foreground hover:bg-accent/50 transition-colors"
                >
                  <span className="w-1.5 h-1.5 rounded-full bg-muted" />
                  <span>Final 2017</span>
                </a>
                <a
                  href={`/subjects/${subjectId}/exams/final-2016`}
                  className="flex items-center gap-2 rounded-lg px-3 py-1.5 text-xs text-muted-foreground hover:bg-accent/50 transition-colors"
                >
                  <span className="w-1.5 h-1.5 rounded-full bg-muted" />
                  <span>Final 2016</span>
                </a>
                <a
                  href={`/subjects/${subjectId}/exams/final-2014`}
                  className="flex items-center gap-2 rounded-lg px-3 py-1.5 text-xs text-muted-foreground hover:bg-accent/50 transition-colors"
                >
                  <span className="w-1.5 h-1.5 rounded-full bg-muted" />
                  <span>Final 2014</span>
                </a>
              </div>
            </details>
            <details className="group">
              <summary className="flex items-center gap-2 rounded-lg px-3 py-2 text-sm text-muted-foreground hover:bg-accent transition-colors list-none">
                <span>▾</span> Mocks
              </summary>
              <div className="ml-3 space-y-0.5">
                <p className="text-xs text-muted-foreground">Coming soon</p>
              </div>
            </details>
          </nav>
        </div>

        <div className="px-4 py-3">
          <h3 className="text-[10px] font-semibold uppercase tracking-wider text-muted-foreground mb-3">
            Practice
          </h3>
          <nav className="space-y-1">
            <a
              href={`/subjects/${subjectId}/practice`}
              className="flex items-center gap-3 rounded-lg px-3 py-2 text-sm text-muted-foreground hover:bg-accent transition-colors"
            >
              <LayoutList className="w-4 h-4" />
              <span>By Chapter or Lecture</span>
            </a>
            <a
              href={`/subjects/${subjectId}/saved`}
              className="flex items-center gap-3 rounded-lg px-3 py-2 text-sm text-muted-foreground hover:bg-accent transition-colors"
            >
              <Save className="w-4 h-4" />
              <span>Saved Questions</span>
            </a>
          </nav>
        </div>

        <div className="mt-auto p-4 border-t border-border">
          <button className="flex items-center gap-2 rounded-lg px-3 py-2 text-xs text-muted-foreground hover:bg-accent transition-colors w-full">
            <Settings className="w-4 h-4" />
            <span>Settings</span>
          </button>
        </div>
      </div>
    </aside>
  );
}
