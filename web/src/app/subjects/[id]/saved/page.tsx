import Link from "next/link";

interface SavedPageProps {
  params: { id: string };
}

export function generateStaticParams() {
  return [
    { id: "computer-architecture" },
    { id: "operating-systems" },
  ];
}

export default function SavedPage({
  params,
}: SavedPageProps) {
  const subjectId = params.id;

  return (
    <div className="container py-8">
      <nav className="flex items-center gap-2 mb-6">
        <Link
          href={`/subjects/${subjectId}/practice`}
          className="text-sm text-muted-foreground hover:text-foreground transition-colors"
        >
          ← Back to Practice
        </Link>
      </nav>

      <h1 className="text-2xl font-serif font-bold text-foreground mb-2">
        Saved Questions
      </h1>
      <p className="text-muted-foreground mb-8">
        Questions you&apos;ve bookmarked during practice. Stored locally in your browser.
      </p>

      <div className="rounded-lg border border-border bg-card p-8 text-center">
        <p className="text-muted-foreground">No saved questions yet.</p>
        <p className="text-xs text-muted-foreground mt-2">
          Save questions during practice to review them here.
        </p>
      </div>
    </div>
  );
}
