import Link from "next/link";
import { Save } from "lucide-react";

interface PracticePageProps {
  params: { id: string };
}

export function generateStaticParams() {
  return [
    { id: "computer-architecture" },
    { id: "operating-systems" },
  ];
}

const CHAPTERS = [
  { id: "ch1", title: "Chapter 1 — Introduction", range: "Sections 1.1–1.15" },
  { id: "ch2", title: "Chapter 2 — Arithmetic for Computers", range: "Sections 2.1–2.14 (no 2.8, 2.9)" },
  { id: "ch4", title: "Chapter 4 — The Processor", range: "Sections 4.1–4.10" },
  { id: "ch5", title: "Chapter 5 — Large and Fast: Exploiting Memory Hierarchy", range: "Sections 5.1–5.5" },
] as const;

const LECTURES = [
  { id: "lec-01", title: "Lecture 01 — Ch1 Introduction part 1" },
  { id: "lec-02", title: "Lecture 02 — Computer Performance and MIPS Instruction" },
  { id: "lec-03", title: "Lecture 03 — MIPS Instruction" },
  { id: "lec-04", title: "Lecture 04 — Branch and Loop" },
  { id: "lec-05", title: "Lecture 05 — MIPS Representation" },
  { id: "lec-06", title: "Lecture 06 — The Processor Introduction and Single Cycle" },
  { id: "lec-07", title: "Lecture 07 — Processor single cycle control" },
  { id: "lec-08", title: "Lecture 08 — Jump and Performance" },
  { id: "lec-09", title: "Lecture 09 — Pipeline" },
  { id: "lec-10", title: "Lecture 10 — Hazards" },
  { id: "lec-11", title: "Lecture 11 — Hazards Datapath" },
] as const;

export default function PracticePage({
  params,
}: PracticePageProps) {
  const subjectId = params.id;

  return (
    <div className="container py-8">
      <nav className="flex items-center gap-2 mb-6">
        <Link
          href={`/subjects/${subjectId}`}
          className="text-sm text-muted-foreground hover:text-foreground transition-colors"
        >
          ← Back to {subjectId}
        </Link>
      </nav>

      <h1 className="text-2xl font-serif font-bold text-foreground mb-2">
        Practice
      </h1>
      <p className="text-muted-foreground mb-8">
        Practice by chapter or lecture, or review your saved questions.
      </p>

      <section className="mb-12">
        <h2 className="text-lg font-serif font-semibold text-foreground mb-4">
          By Chapter
        </h2>
        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-4">
          {CHAPTERS.map((chapter) => (
            <a
              key={chapter.id}
              href={`/subjects/${subjectId}/practice/chapter/${chapter.id}`}
              className="rounded-lg border border-border bg-card p-4 hover:border-primary/50 transition-colors"
            >
              <h3 className="font-medium text-foreground">{chapter.title}</h3>
              <p className="text-xs text-muted-foreground mt-1">{chapter.range}</p>
            </a>
          ))}
        </div>
      </section>

      <section className="mb-12">
        <h2 className="text-lg font-serif font-semibold text-foreground mb-4">
          By Lecture
        </h2>
        <div className="grid grid-cols-1 md:grid-cols-3 lg:grid-cols-4 gap-4">
          {LECTURES.map((lecture) => (
            <a
              key={lecture.id}
              href={`/subjects/${subjectId}/practice/lecture/${lecture.id}`}
              className="rounded-lg border border-border bg-card p-4 hover:border-primary/50 transition-colors"
            >
              <h3 className="font-medium text-foreground">{lecture.title}</h3>
            </a>
          ))}
        </div>
      </section>

      <section>
        <h2 className="text-lg font-serif font-semibold text-foreground mb-4">
          Saved Questions
        </h2>
        <a
          href={`/subjects/${subjectId}/saved`}
          className="flex items-center gap-2 rounded-lg border border-border bg-card p-4 hover:border-primary/50 transition-colors"
        >
          <Save className="w-4 h-4 text-muted-foreground" />
          <span>View saved questions</span>
        </a>
      </section>
    </div>
  );
}
