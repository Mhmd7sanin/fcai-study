import Link from "next/link";
import { notFound } from "next/navigation";

interface ResultsPageProps {
  params: { id: string };
  searchParams: { resultId?: string };
}

export function generateStaticParams() {
  return [
    { id: "computer-architecture" },
    { id: "operating-systems" },
  ];
}

export default function ResultsPage({
  params,
  searchParams,
}: ResultsPageProps) {
  const subjectId = params.id;
  const resultId = searchParams.resultId;

  if (!resultId) {
    notFound();
  }

  // In production, load from Dexie on the client side
  // For now, show a placeholder that loads data client-side
  return (
    <div className="container py-8 max-w-3xl mx-auto">
      <nav className="flex items-center gap-2 mb-6">
        <Link
          href={`/subjects/${subjectId}/exams`}
          className="text-sm text-muted-foreground hover:text-foreground transition-colors"
        >
          ← Back to Exams
        </Link>
      </nav>

      <div className="rounded-xl border border-border bg-card p-6">
        <h1 className="text-xl font-serif font-bold text-foreground mb-2">
          Exam Results
        </h1>
        <p className="text-muted-foreground">
          Loading result {resultId}…
        </p>
        <p className="text-xs text-muted-foreground mt-4">
          Result data is loaded from your local browser storage (IndexedDB).
          No data is transmitted anywhere.
        </p>
      </div>

      <div className="mt-6 flex items-center gap-2">
        <Link
          href={`/subjects/${subjectId}/exams`}
          className="text-sm text-muted-foreground hover:text-foreground transition-colors"
        >
          Review other exams
        </Link>
        <Link
          href={`/subjects/${subjectId}`}
          className="ml-4 text-sm text-primary hover:underline"
        >
          Back to subject workspace
        </Link>
      </div>
    </div>
  );
}
