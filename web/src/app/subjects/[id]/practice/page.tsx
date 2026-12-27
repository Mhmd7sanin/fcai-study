export function generateStaticParams() {
  return [
    { id: "computer-architecture" },
    { id: "operating-systems" },
  ];
}

export default function PracticePage({
  params,
}: {
  params: { id: string };
}) {
  const subjectId = params.id;

  return (
    <div className="container py-8">
      <nav className="flex items-center gap-2 mb-6">
        <a
          href={`/subjects/${subjectId}`}
          className="text-sm text-muted-foreground hover:text-foreground transition-colors"
        >
          ← Back to {subjectId}
        </a>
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
          <a
            href={`/subjects/${subjectId}/practice/chapter/ch1`}
            className="rounded-lg border border-border bg-card p-4 hover:border-primary/50 transition-colors"
          >
            <h3 className="font-medium text-foreground">
              Chapter 1 — Introduction
            </h3>
            <p className="text-xs text-muted-foreground mt-1">
              Sections 1.1–1.15
            </p>
          </a>
          <a
            href={`/subjects/${subjectId}/practice/chapter/ch2`}
            className="rounded-lg border border-border bg-card p-4 hover:border-primary/50 transition-colors"
          >
            <h3 className="font-medium text-foreground">
              Chapter 2 — Arithmetic
            </h3>
            <p className="text-xs text-muted-foreground mt-1">
              Sections 2.1–2.14 (no 2.8, 2.9)
            </p>
          </a>
          <a
            href={`/subjects/${subjectId}/practice/chapter/ch4`}
            className="rounded-lg border border-border bg-card p-4 hover:border-primary/50 transition-colors"
          >
            <h3 className="font-medium text-foreground">
              Chapter 4 — The Processor
            </h3>
            <p className="text-xs text-muted-foreground mt-1">
              Sections 4.1–4.10
            </p>
          </a>
          <a
            href={`/subjects/${subjectId}/practice/chapter/ch5`}
            className="rounded-lg border border-border bg-card p-4 hover:border-primary/50 transition-colors"
          >
            <h3 className="font-medium text-foreground">
              Chapter 5 — Memory Hierarchy
            </h3>
            <p className="text-xs text-muted-foreground mt-1">
              Sections 5.1–5.5
            </p>
          </a>
        </div>
      </section>

      <section className="mb-12">
        <h2 className="text-lg font-serif font-semibold text-foreground mb-4">
          By Lecture
        </h2>
        <div className="grid grid-cols-1 md:grid-cols-3 lg:grid-cols-4 gap-4">
          {[1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11].map((n) => (
            <a
              key={n}
              href={`/subjects/${subjectId}/practice/lecture/lec-${String(n).padStart(2, "0")}`}
              className="rounded-lg border border-border bg-card p-4 hover:border-primary/50 transition-colors"
            >
              <h3 className="font-medium text-foreground">
                Lecture {String(n).padStart(2, "0")}
              </h3>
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
          className="rounded-lg border border-border bg-card p-4 hover:border-primary/50 transition-colors"
        >
          <span className="w-4 h-4" />
          <span>View saved questions</span>
        </a>
      </section>
    </div>
  );
}
