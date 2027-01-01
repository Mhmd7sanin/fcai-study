"use client";

/** Current-page dropdown in the breadcrumb trail: switch between sibling pages. */
import { useEffect, useRef, useState } from "react";
import Link from "next/link";
import { Check, ChevronDown } from "lucide-react";
import { cn } from "@/lib/utils";

export interface SwitchOption {
  label: string;
  href: string;
  current: boolean;
}

export function BreadcrumbSwitcher({ label, options }: { label: string; options: SwitchOption[] }) {
  const [open, setOpen] = useState(false);
  const wrapRef = useRef<HTMLSpanElement>(null);
  const buttonRef = useRef<HTMLButtonElement>(null);

  useEffect(() => {
    if (!open) return;
    const onPointerDown = (e: MouseEvent) => {
      if (wrapRef.current && !wrapRef.current.contains(e.target as Node)) setOpen(false);
    };
    const onKey = (e: KeyboardEvent) => {
      if (e.key === "Escape") {
        setOpen(false);
        buttonRef.current?.focus();
      }
    };
    document.addEventListener("mousedown", onPointerDown);
    document.addEventListener("keydown", onKey);
    return () => {
      document.removeEventListener("mousedown", onPointerDown);
      document.removeEventListener("keydown", onKey);
    };
  }, [open]);

  return (
    <span ref={wrapRef} className="relative inline-flex min-w-0">
      <button
        ref={buttonRef}
        type="button"
        aria-haspopup="menu"
        aria-expanded={open}
        aria-current="page"
        onClick={() => setOpen((v) => !v)}
        className="inline-flex min-w-0 max-w-[150px] items-center gap-1 rounded-md px-1 py-0.5 font-medium text-foreground transition-colors hover:bg-muted focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-navy/40 min-[480px]:max-w-[280px]"
      >
        <span className="truncate">{label}</span>
        <ChevronDown
          className={cn("size-3.5 shrink-0 text-muted-foreground transition-transform", open && "rotate-180")}
          aria-hidden="true"
        />
      </button>
      {open ? (
        <span
          role="menu"
          aria-label={`Switch page (${label})`}
          className="absolute top-full left-0 z-50 mt-1 block max-h-72 w-64 max-w-[calc(100vw-2rem)] overflow-y-auto rounded-xl border border-border bg-popover p-1 shadow-lg"
        >
          {options.map((o) => (
            <Link
              key={o.href}
              role="menuitem"
              href={o.href}
              aria-current={o.current ? "true" : undefined}
              onClick={() => setOpen(false)}
              className={cn(
                "flex items-center gap-2 rounded-lg px-2 py-1.5 text-sm transition-colors hover:bg-muted",
                o.current ? "bg-navy-wash font-medium text-navy" : "text-foreground",
              )}
            >
              <span className="min-w-0 flex-1 truncate">{o.label}</span>
              {o.current ? <Check className="size-4 shrink-0" aria-hidden="true" /> : null}
            </Link>
          ))}
        </span>
      ) : null}
    </span>
  );
}
