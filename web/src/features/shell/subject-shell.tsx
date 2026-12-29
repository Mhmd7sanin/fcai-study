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
        className="sidebar-scroll sticky top-0 hidden h-dvh overflow-y-auto border-r border-sidebar-border bg-sidebar text-sidebar-foreground lg:block"
      >
        <SidebarContent subject={subject} path={path} />
      </aside>

      <div className="min-w-0">
        <header className="sticky top-0 z-30 flex h-14 items-center justify-between gap-3 border-b border-border bg-background/85 px-4 backdrop-blur supports-[backdrop-filter]:bg-background/70">
          <div className="flex min-w-0 flex-1 items-center gap-3">
            <button
              type="button"
              onClick={() => setOpen(true)}
              aria-label="Open subject navigation"
              aria-expanded={open}
              aria-controls="subject-drawer"
              className="inline-flex size-8 shrink-0 items-center justify-center rounded-lg border border-border bg-background shadow-sm transition-colors hover:bg-muted lg:hidden"
            >
              <Menu className="h-4 w-4" />
            </button>
            <nav aria-label="Breadcrumb" className="flex min-w-0 items-center gap-1.5 text-sm">
              <Link
                href="/"
                className="hidden shrink-0 text-muted-foreground transition-colors hover:text-foreground sm:block"
              >
                FCAI Study
              </Link>
              <span aria-hidden="true" className="hidden shrink-0 text-muted-foreground/60 sm:block">
                /
              </span>
              <Link
                href={`/subjects/${subject.id}/`}
                aria-current="page"
                className="min-w-0 truncate font-medium text-foreground"
              >
                {subject.name}
              </Link>
            </nav>
          </div>
          <CountdownChip schedule={subject.examSchedule} />
        </header>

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
          <div className="sidebar-scroll absolute inset-y-0 left-0 w-[300px] max-w-[86vw] overflow-y-auto border-r border-sidebar-border bg-sidebar shadow-lg">
            <button
              type="button"
              onClick={() => setOpen(false)}
              aria-label="Close navigation"
              className="absolute right-3 top-3 z-10 rounded-lg p-2 text-muted-foreground transition-colors hover:bg-sidebar-accent hover:text-sidebar-accent-foreground"
            >
              <X className="h-4 w-4" />
            </button>
            <SidebarContent subject={subject} path={path} onNavigate={() => setOpen(false)} />
          </div>
        </div>
      )}

        <main id="main" className="min-w-0 px-4 py-6 sm:px-8 md:p-6 lg:px-10 lg:py-8">
          <div className="mx-auto w-full max-w-5xl">{children}</div>
        </main>
      </div>
    </div>
  );
}
