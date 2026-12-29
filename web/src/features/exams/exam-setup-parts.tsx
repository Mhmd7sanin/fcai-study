"use client";

import Link from "next/link";
import { Clock } from "lucide-react";
import type { ResultRecord } from "@/lib/records";
import { summarize } from "@/lib/grade";
import { Badge } from "@/components/ui/badge";
import { cn, formatDateTime, formatDuration } from "@/lib/utils";

export function ModeOption({
  name,
  checked,
  onChange,
  title,
  badge,
  children,
}: {
  name: string;
  checked: boolean;
  onChange: () => void;
  title: string;
  badge: string;
  children: React.ReactNode;
}) {
  return (
    <label
      className={cn(
        "block cursor-pointer rounded-lg border p-4 transition-colors has-[:focus-visible]:outline-2 has-[:focus-visible]:outline-offset-2 has-[:focus-visible]:outline-navy",
        checked ? "border-navy bg-navy-wash/70" : "border-rule bg-surface hover:border-rule-strong"
      )}
    >
      <input
        type="radio"
        name={name}
        className="sr-only"
        checked={checked}
        onChange={onChange}
      />
      <span className="flex items-center justify-between gap-3">
        <span className="font-medium text-ink">{title}</span>
        <Badge tone={checked ? "navy" : "neutral"}>{badge}</Badge>
      </span>
      <span className="mt-1.5 block text-[13px] leading-relaxed text-ink-soft">{children}</span>
    </label>
  );
}

export interface BlueprintItem {
  label: string;
  detail: string;
  fallback: boolean;
}

export function BlueprintList({ items }: { items: BlueprintItem[] }) {
  return (
    <ol className="mt-3 divide-y divide-rule rounded-lg border border-border bg-card shadow-sm">
      {items.map((item, i) => (
        <li key={`${item.label}-${i}`} className="flex items-baseline gap-3 px-4 py-2.5 text-sm">
          <span className="w-5 shrink-0 font-mono text-xs text-muted-foreground">{i + 1}</span>
          <span className="min-w-0 flex-1">
            <span className="font-medium text-ink">{item.label}</span>
            <span className="block text-xs leading-relaxed text-muted-foreground">
              {item.detail}
              {item.fallback ? " · filled from a related question" : ""}
            </span>
          </span>
        </li>
      ))}
    </ol>
  );
}

export function AttemptHistory({ history }: { history: ResultRecord[] | undefined }) {
  if (!history) return null;
  if (history.length === 0) {
    return <p className="text-sm text-muted-foreground">No attempts yet — your completed runs will be listed here.</p>;
  }
  return (
    <ul className="divide-y divide-rule border-y border-rule">
      {history.map((r) => {
        const sum = summarize(r.questions, r.answers);
        return (
          <li key={r.id} className="flex flex-wrap items-center justify-between gap-3 py-3">
            <div className="min-w-0">
              <p className="flex flex-wrap items-center gap-2 text-sm font-medium text-ink">
                {r.mode === "simulation" ? "Simulation" : "Practice"}
                <Badge tone={sum.percent >= 60 ? "moss" : "rust"}>
                  {sum.marksObtained}/{sum.totalMarks} · {Math.round(sum.percent)}%
                </Badge>
                {sum.pending > 0 && <Badge tone="gold">{sum.pending} essay to self-assess</Badge>}
              </p>
              <p className="mt-1 flex flex-wrap items-center gap-x-2 text-xs text-muted-foreground">
                <Clock className="h-3 w-3" aria-hidden="true" />
                {formatDateTime(r.completedAt)} · {formatDuration(r.totalTimeMs)} ·{" "}
                {sum.correct} correct, {sum.incorrect} wrong, {sum.unanswered} blank
              </p>
            </div>
            <Link
              href={`/results/?resultId=${encodeURIComponent(r.id)}`}
              className="text-[13px] font-medium text-navy underline-offset-2 hover:underline"
            >
              Open review →
            </Link>
          </li>
        );
      })}
    </ul>
  );
}
