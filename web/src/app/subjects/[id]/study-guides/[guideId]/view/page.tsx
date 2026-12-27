export function generateStaticParams() {
  return [
    { id: "computer-architecture", guideId: "ch1-introduction" },
  ];
}

export default function StudyGuideViewPage({
  params,
}: {
  params: { id: string; guideId: string };
}) {
  const subjectId = params.id;

  return (
    <div className="container py-8">
      <nav className="flex items-center gap-2 mb-6">
        <a
          href={`/subjects/${subjectId}/study-guides`}
          className="text-sm text-muted-foreground hover:text-foreground transition-colors"
        >
          ← Back to Study Guides
        </a>
      </nav>

      <h1 className="text-2xl font-serif font-bold text-foreground mb-2">
        Study Guide
      </h1>
      <p className="text-muted-foreground mb-6">
        Generated educational explanation. Separate from the professor&apos;s
        original documents.
      </p>

      <div className="rounded-lg border border-border bg-card overflow-hidden flex flex-col" style={{ height: "min(85vh, 900px)" }}>
        <embed
          src="/content/computer-architecture/study-guides/ch1-introduction.pdf"
          type="application/pdf"
          className="w-full h-full"
        />
      </div>

      <div className="mt-6 flex items-center gap-2">
        <a
          href={`/subjects/${subjectId}/study-guides`}
          className="text-sm text-muted-foreground hover:text-foreground transition-colors"
        >
          Review other study guides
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
