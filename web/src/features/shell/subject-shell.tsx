"use client";

import { useEffect, useState, type ReactNode } from "react";
import Link from "next/link";
import { usePathname } from "next/navigation";
import { Menu, X } from "lucide-react";
import type { Subject } from "@/lib/types";
import { normalizePath } from "@/lib/utils";
import { SidebarContent } from "./sidebar-content";
import { CountdownChip } from "./countdown";

/**
 * Persistent-sidebar workspace frame. Rendered per page (not as a layout) so
 * focus-mode screens such as /take stay distraction-free.
 */
export function SubjectShell({
  subject,
  children,
}: {
  subject: Subject;
  children: ReactNode;
}) {
  const pathname = usePathname();
  const path = normalizePath(pathname);
  const [open, setOpen] = useState(false);

  useEffect(() => {
    setOpen(false);
  }, [path]);

  useEffect(() => {
    if (!open) return;
    const onKey = (e: KeyboardEvent) => {
      if (e.key === "Escape") setOpen(false);
    };
    document.addEventListener("keydown", onKey);
    document.body.style.overflow = "hidden";
    return () => {
      document.removeEventListener("keydown", onKey);
      document.body.style.overflow = "";
    };
  }, [open]);

  return (
    <div className="min-h-dvh lg:grid lg:grid-cols-[292px_minmax(0,1fr)]">
      <a href="#main" className="skip-link">
        Skip to content
      </a>

      <aside
        aria-label="Subject sidebar"
        className="sticky top-0 hidden h-dvh overflow-y-auto border-r border-rule bg-surface lg:block"
      >
        <SidebarContent subject={subject} path={path} />
      </aside>

      <div className="sticky top-0 z-30 flex h-14 items-center justify-between gap-3 border-b border-rule bg-paper px-4 lg:hidden">
        <button
          type="button"
          onClick={() => setOpen(true)}
          aria-label="Open subject navigation"
          aria-expanded={open}
          aria-controls="subject-drawer"
          className="rounded-[3px] border border-rule-strong bg-surface p-2 text-ink"
        >
          <Menu className="h-4 w-4" />
        </button>
        <Link
          href={`/subjects/${subject.id}/`}
          className="min-w-0 truncate font-serif text-base text-ink"
        >
          {subject.name}
        </Link>
        <CountdownChip schedule={subject.examSchedule} />
      </div>

      {open && (
        <div
          id="subject-drawer"
          role="dialog"
          aria-modal="true"
          aria-label="Subject navigation"
          className="fixed inset-0 z-50 lg:hidden"
        >
          <button
            type="button"
            aria-label="Close navigation"
            className="absolute inset-0 cursor-default bg-ink/40"
            onClick={() => setOpen(false)}
          />
          <div className="absolute inset-y-0 left-0 w-[300px] max-w-[86vw] overflow-y-auto border-r border-rule bg-surface shadow-xl">
            <button
              type="button"
              onClick={() => setOpen(false)}
              aria-label="Close navigation"
              className="absolute right-3 top-3 z-10 rounded-[3px] p-2 text-muted hover:bg-ink/5 hover:text-ink"
            >
              <X className="h-4 w-4" />
            </button>
            <SidebarContent subject={subject} path={path} onNavigate={() => setOpen(false)} />
          </div>
        </div>
      )}

      <main id="main" className="min-w-0 px-5 py-8 sm:px-8 lg:px-12 lg:py-10">
        <div className="mx-auto w-full max-w-5xl">{children}</div>
      </main>
    </div>
  );
}
