import Link from "next/link";
import { Clapperboard } from "lucide-react";
import type { Subject } from "@/lib/types";
import { visualizersForSubject } from "./registry";

/** Gallery of a subject's visualizers, grouped in syllabus chapter order. */
export function VisualizerGallery({ subject }: { subject: Subject }) {
  const vizs = visualizersForSubject(subject.id);
  const chapterLabel = (chapterId?: string) => {
    const ch = subject.chapters.find((c) => c.id === chapterId);
    return ch ? `Chapter ${ch.number} — ${ch.title}` : "General";
  };
  const groups = new Map<string, typeof vizs>();
  for (const v of vizs) {
    const key = chapterLabel(v.chapterId);
    groups.set(key, [...(groups.get(key) ?? []), v]);
  }

  if (vizs.length === 0) {
    return (
      <div className="rounded-lg border border-rule bg-surface p-8 text-center shadow-sm">
        <Clapperboard className="mx-auto mb-3 size-8 text-muted-foreground" />
        <p className="font-semibold text-foreground">No visualizers for this subject yet</p>
        <p className="mt-1 text-sm text-ink-soft">
          Visualizers are added chapter by chapter from the subject spec in{" "}
          <code className="font-mono text-[13px]">docs/visualizers/subjects/{subject.id}.md</code>.
        </p>
      </div>
    );
  }

  return (
    <div className="space-y-8">
      {[...groups.entries()].map(([label, items]) => (
        <section key={label} aria-label={label}>
          <h2 className="mb-3 text-[13px] font-bold tracking-[0.12em] text-muted-foreground uppercase">{label}</h2>
          <div className="grid gap-3 sm:grid-cols-2">
            {items.map((v) => (
              <Link
                key={v.id}
                href={`/subjects/${subject.id}/visualizers/${v.id}/`}
                className="group rounded-lg border border-rule bg-surface p-4 shadow-sm transition hover:border-navy/40 hover:shadow-md"
              >
                <span className="flex items-center gap-2">
                  <Clapperboard className="size-4 shrink-0 text-navy" />
                  <span className="font-semibold text-foreground group-hover:text-navy">{v.title}</span>
                </span>
                <span className="mt-1.5 block text-sm leading-relaxed text-ink-soft">{v.blurb}</span>
                <span className="mt-3 inline-block rounded-full bg-navy-wash px-2 py-0.5 text-[11px] font-semibold text-navy">
                  ▶ Watch it run
                </span>
              </Link>
            ))}
          </div>
        </section>
      ))}
    </div>
  );
}
