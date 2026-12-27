export function generateStaticParams() {
  return [{ id: "computer-architecture" }];
}

export default function MaterialsPage({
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
        Original Materials
      </h1>
      <p className="text-muted-foreground mb-8">
        Professor&apos;s original course resources — textbook, lectures, labs,
        and past exams. These documents remain unchanged.
      </p>

      <div className="space-y-4">
        <a
          href={`/subjects/${subjectId}/materials/textbook/view`}
          className="flex items-center gap-4 rounded-lg border border-border bg-card p-4 hover:border-primary/50 transition-colors"
        >
          <div className="flex-shrink-0 w-12 h-12 rounded-lg flex items-center justify-center border border-border">
            <svg
              xmlns="http://www.w3.org/2000/svg"
              width="24"
              height="24"
              viewBox="0 0 24 24"
              fill="none"
              stroke="currentColor"
              strokeWidth="2"
              strokeLinecap="round"
              strokeLinejoin="round"
              className="w-5 h-5 text-muted-foreground"
            >
              <path d="M2 3h6a4 4 0 0 1 4 4v14a3 3 0 0 0-3-3H2z" />
              <path d="M22 3h-6a4 4 0 0 0-4 4v14a3 3 0 0 1 3-3h7z" />
            </svg>
          </div>
          <div className="flex-1">
            <h3 className="font-medium text-foreground">
              Textbook — Computer Organization and Design
            </h3>
            <p className="text-xs text-muted-foreground">
              Textbook · The Hardware/Software Interface — primary knowledge source.
            </p>
          </div>
          <div className="flex items-center gap-2 text-xs text-muted-foreground">
            <svg
              xmlns="http://www.w3.org/2000/svg"
              width="24"
              height="24"
              viewBox="0 0 24 24"
              fill="none"
              stroke="currentColor"
              strokeWidth="2"
              strokeLinecap="round"
              strokeLinejoin="round"
              className="w-3 h-3"
            >
              <path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z" />
              <polyline points="14 2 14 8 20 8" />
            </svg>
            <span>Open PDF</span>
          </div>
        </a>
        <a
          href={`/subjects/${subjectId}/materials/final-2017/view`}
          className="flex items-center gap-4 rounded-lg border border-border bg-card p-4 hover:border-primary/50 transition-colors"
        >
          <div className="flex-shrink-0 w-12 h-12 rounded-lg flex items-center justify-center border border-border">
            <svg
              xmlns="http://www.w3.org/2000/svg"
              width="24"
              height="24"
              viewBox="0 0 24 24"
              fill="none"
              stroke="currentColor"
              strokeWidth="2"
              strokeLinecap="round"
              strokeLinejoin="round"
              className="w-5 h-5 text-muted-foreground"
            >
              <path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z" />
              <polyline points="14 2 14 8 20 8" />
            </svg>
          </div>
          <div className="flex-1">
            <h3 className="font-medium text-foreground">
              Final Exam 2017
            </h3>
            <p className="text-xs text-muted-foreground">
              Past Exam · Professor's Final Exam 2017 — actual examination paper.
            </p>
          </div>
          <div className="flex items-center gap-2 text-xs text-muted-foreground">
            <svg
              xmlns="http://www.w3.org/2000/svg"
              width="24"
              height="24"
              viewBox="0 0 24 24"
              fill="none"
              stroke="currentColor"
              strokeWidth="2"
              strokeLinecap="round"
              strokeLinejoin="round"
              className="w-3 h-3"
            >
              <path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z" />
              <polyline points="14 2 14 8 20 8" />
            </svg>
            <span>Open PDF</span>
          </div>
        </a>
      </div>
    </div>
  );
}
