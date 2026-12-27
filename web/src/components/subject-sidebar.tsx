"use client";

import { useState } from "react";
import Link from "next/link";
import {
  BookOpen,
  FileText,
  ChevronRight,
  ChevronDown,
  Save,
  Settings,
  LayoutList,
} from "lucide-react";
import { ExamCountdown } from "./exam-countdown";
import { cn } from "@/lib/utils";

interface NavItem {
  label: string;
  href: string;
  icon: React.ReactNode;
}

interface ExamGroup {
  label: string;
  items: { label: string; href: string }[];
}

interface SubjectSidebarProps {
  subjectId: string;
  subjectName: string;
  examDate?: string;
  exams?: ExamGroup[];
  className?: string;
}

export function SubjectSidebar({
  subjectId,
  subjectName,
  examDate,
  exams = [],
  className,
}: SubjectSidebarProps) {
  const [expandedGroups, setExpandedGroups] = useState<Set<string>>(new Set());

  const studyItems: NavItem[] = [
    {
      label: "Original Materials",
      href: `/subjects/${subjectId}/materials`,
      icon: <FileText className="w-4 h-4" />,
    },
    {
      label: "Visual Study Guides",
      href: `/subjects/${subjectId}/study-guides`,
      icon: <BookOpen className="w-4 h-4" />,
    },
  ];

  const practiceItems: NavItem[] = [
    {
      label: "By Chapter or Lecture",
      href: `/subjects/${subjectId}/practice`,
      icon: <LayoutList className="w-4 h-4" />,
    },
    {
      label: "Saved Questions",
      href: `/subjects/${subjectId}/saved`,
      icon: <Save className="w-4 h-4" />,
    },
  ];

  const toggleGroup = (label: string) => {
    setExpandedGroups((prev) => {
      const next = new Set(prev);
      if (next.has(label)) next.delete(label);
      else next.add(label);
      return next;
    });
  };

  const isExpanded = (label: string) => expandedGroups.has(label);

  return (
    <aside
      className={cn(
        "hidden lg:flex lg:w-72 flex-col border-r border-border bg-sidebar",
        className,
      )}
    >
      <div className="flex flex-col gap-0">
        {/* Subject header + countdown */}
        <div className="p-4 border-b border-border">
          <h2 className="text-sm font-serif font-bold text-foreground tracking-tight">
            {subjectName}
          </h2>
          <p className="mt-1 text-xs text-muted-foreground">
            {subjectId}
          </p>
          <ExamCountdown examDate={examDate} className="mt-3" />
        </div>

        {/* Study section */}
        <div className="px-4 py-3">
          <h3 className="text-[10px] font-semibold uppercase tracking-wider text-muted-foreground mb-3">
            Study
          </h3>
          <nav className="space-y-1">
            {studyItems.map((item) => (
              <Link
                key={item.label}
                href={item.href}
                className="flex items-center gap-3 rounded-lg px-3 py-2 text-sm text-muted-foreground hover:bg-accent hover:text-foreground transition-colors"
              >
                {item.icon}
                <span>{item.label}</span>
              </Link>
            ))}
          </nav>
        </div>

        {/* Exams section (expandable groups) */}
        <div className="px-4 py-3">
          <h3 className="text-[10px] font-semibold uppercase tracking-wider text-muted-foreground mb-3">
            Exams
          </h3>
          <nav className="space-y-1">
            {exams.map((group) => {
              const expanded = isExpanded(group.label);
              return (
                <div key={group.label}>
                  <button
                    onClick={() => toggleGroup(group.label)}
                    className="flex w-full items-center gap-2 rounded-lg px-3 py-2 text-sm text-muted-foreground hover:bg-accent transition-colors"
                    aria-expanded={expanded}
                  >
                    {expanded ? (
                      <ChevronDown className="w-4 h-4" />
                    ) : (
                      <ChevronRight className="w-4 h-4" />
                    )}
                    <span>{group.label}</span>
                  </button>
                  {expanded && (
                    <div className="ml-3 space-y-0.5">
                      {group.items.map((item) => (
                        <Link
                          key={item.label}
                          href={item.href}
                          className="flex items-center gap-2 rounded-lg px-3 py-1.5 text-xs text-muted-foreground hover:bg-accent/50 transition-colors"
                        >
                          <span className="w-1.5 h-1.5 rounded-full bg-muted"></span>
                          <span>{item.label}</span>
                        </Link>
                      ))}
                    </div>
                  )}
                </div>
              );
            })}
          </nav>
        </div>

        {/* Practice section */}
        <div className="px-4 py-3">
          <h3 className="text-[10px] font-semibold uppercase tracking-wider text-muted-foreground mb-3">
            Practice
          </h3>
          <nav className="space-y-1">
            {practiceItems.map((item) => (
              <Link
                key={item.label}
                href={item.href}
                className="flex items-center gap-3 rounded-lg px-3 py-2 text-sm text-muted-foreground hover:bg-accent hover:text-foreground transition-colors"
              >
                {item.icon}
                <span>{item.label}</span>
              </Link>
            ))}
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
