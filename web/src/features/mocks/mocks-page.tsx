"use client";

import Link from "next/link";
import { Shuffle } from "lucide-react";
import type { Subject } from "@/lib/types";
import { getBank, getExamsIndex } from "@/lib/content";
import { PageHeader } from "@/components/ui/page-header";
import { Badge } from "@/components/ui/badge";
import { EmptyState } from "@/components/ui/empty-state";
import { MockBuilder } from "./mock-builder";
import { GeneratedList } from "./generated-list";

export function MocksPage({ subject }: { subject: Subject }) {
  const base = `/subjects/${subject.id}`;
  const index = getExamsIndex(subject.id);
  const questions = getBank(subject.id)?.questions ?? [];

  if (!index || index.mockTemplates.length === 0) {
    return (
      <div>
        <PageHeader eyebrow="Exams" title="Mocks" />
        <EmptyState icon={Shuffle} title="No mock templates yet">
          Mock templates have not been configured for this subject.
        </EmptyState>
      </div>
    );
  }

  const predefined = index.exams.filter((e) => e.group === "mock");
  const template = index.mockTemplates[0];
  const objectiveCount = (template?.slots ?? []).reduce(
    (n, s) => n + (s.kind && s.kind !== "essay" ? (s.count ?? 1) : 0),
    0
  );
  const writtenCount = (template?.slots ?? []).filter((s) => !s.kind || s.kind === "essay").length;

  return (
    <div>
      <PageHeader
        eyebrow="Exams"
        title="Mocks"
        description={
          template
            ? `Seeded, generated papers modelled on the real final blueprint — ${objectiveCount > 0 ? `${objectiveCount} objective questions plus ` : ""}${writtenCount} long questions, ${template.durationMinutes} minutes. Every mock supports a timed simulation and an untimed practice run.`
            : "Seeded, generated papers modelled on the real final blueprint. Every mock supports a timed simulation and an untimed practice run."
        }
      />

      <section aria-labelledby="ready-heading" className="mb-12">
        <h2 id="ready-heading" className="font-serif text-xl text-ink">
          Ready-made mocks
        </h2>
        <p className="mt-1 text-[13px] text-ink-soft">
          Fixed seeds, generated on the fly from the current question bank (v{index.bankVersion}).
        </p>
        <ul className="mt-3 grid gap-3 sm:grid-cols-2 lg:grid-cols-3">
          {predefined.map((mock) => {
            const template = index.mockTemplates.find((t) => t.id === mock.templateId);
            return (
              <li
                key={mock.id}
                className="flex h-full flex-col rounded-lg border border-border bg-card shadow-sm p-4"
              >
                <div className="flex items-start justify-between gap-2">
                  <h3 className="font-serif text-lg leading-snug text-ink">{mock.title}</h3>
                  <Badge tone="gold">Seed {mock.seed}</Badge>
                </div>
                <p className="mt-1 text-xs text-muted-foreground">
                  {template?.title ?? mock.templateId} · {mock.durationMinutes} min
                </p>
                {template && (
                  <ul className="mt-3 space-y-1 text-[13px] leading-snug text-ink-soft">
                    {template.slots.map((slot) => (
                      <li key={slot.label} className="flex gap-2">
                        <span className="text-rule-strong" aria-hidden="true">
                          —
                        </span>
                        {slot.label}
                      </li>
                    ))}
                  </ul>
                )}
                <div className="mt-auto pt-4 text-[13px]">
                  <Link
                    href={`${base}/mocks/${mock.id}/`}
                    className="font-medium text-navy underline-offset-2 hover:underline"
                  >
                    Open setup →
                  </Link>
                </div>
              </li>
            );
          })}
        </ul>
      </section>

      <section id="builder" aria-labelledby="builder-heading" className="mb-12 scroll-mt-6">
        <div className="border-b border-rule pb-2">
          <h2 id="builder-heading" className="font-serif text-xl text-ink">
            Build a mock
          </h2>
        </div>
        <p className="mt-2 mb-4 text-sm text-ink-soft">
          Pick a template, scope and seed. The paper is selected deterministically — publish the
          seed with a paper and anyone gets the exact same questions in the same order.
        </p>
        <MockBuilder subject={subject} questions={questions} index={index} />
      </section>

      <section aria-labelledby="mine-heading">
        <div className="border-b border-rule pb-2">
          <h2 id="mine-heading" className="font-serif text-xl text-ink">
            Your generated papers
          </h2>
        </div>
        <p className="mt-2 mb-4 text-sm text-ink-soft">
          Stored locally in this browser. Practice or simulate them as often as you like.
        </p>
        <GeneratedList subject={subject} questions={questions} index={index} />
      </section>
    </div>
  );
}
