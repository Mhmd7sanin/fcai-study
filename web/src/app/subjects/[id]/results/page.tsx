export function generateStaticParams() {
  return [
    { id: "computer-architecture" },
    { id: "operating-systems" },
  ];
}

export default function ResultsPage({
  params,
  searchParams,
}: {
  params: { id: string };
  searchParams: { resultId?: string };
}) {
  const subjectId = params.id;
  const resultId = searchParams.resultId;

  if (!resultId) {
    return (
      <div className="container py-12">
        <h1 className="text-2xl font-serif font-bold">No result specified</h1>
        <a
          href={`/subjects/${subjectId}/exams`}
          className="text-primary hover:underline"
        >
          ← Back to Exams
        </a>
      </div>
    );
  }

  return (
    <div className="container py-8 max-w-3xl mx-auto">
      <nav className="flex items-center gap-2 mb-6">
        <a
          href={`/subjects/${subjectId}/exams`}
          className="text-sm text-muted-foreground hover:text-foreground transition-colors"
        >
          ← Back to Exams
        </a>
      </nav>

      <div className="rounded-xl border border-border bg-card p-6">
        <h1 className="text-xl font-serif font-bold text-foreground mb-2">
          Exam Results
        </h1>
        <p className="text-muted-foreground mb-4">
          Loading result {resultId} from your local browser storage…
        </p>
        <p className="text-xs text-muted-foreground">
          Result data is loaded from IndexedDB. No data is transmitted anywhere.
        </p>
      </div>

      <div className="mt-6 flex items-center gap-2">
        <a
          href={`/subjects/${subjectId}/exams`}
          className="text-sm text-muted-foreground hover:text-foreground transition-colors"
        >
          Review other exams
        </a>
        <a
          href={`/subjects/${subjectId}`}
          className="ml-4 text-sm text-primary hover:underline"
        >
          Back to subject workspace
        </a>
      </div>
    </div>
  );
}
