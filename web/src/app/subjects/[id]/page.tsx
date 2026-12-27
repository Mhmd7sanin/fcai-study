import { SubjectSidebar } from "@/components/subject-sidebar";

export function generateStaticParams() {
  return [
    { id: "computer-architecture" },
    { id: "operating-systems" },
  ];
}

export default function SubjectWorkspace({
  params,
}: {
  params: { id: string };
}) {
  const subjectId = params.id;
  const configs: Record<string, { name: string; examDate?: string }> = {
    "computer-architecture": {
      name: "Computer Architecture and Organization",
      examDate: "2027-01-15T10:00:00+02:00",
    },
  };

  const config = configs[subjectId];

  if (!config) {
    return (
      <div className="container py-12">
        <h1 className="text-2xl font-serif font-bold">Subject not found</h1>
      </div>
    );
  }

  return (
    <div className="flex flex-col lg:flex-row min-h-screen bg-background">
      <SubjectSidebar
        subjectId={subjectId}
        subjectName={config.name}
        examDate={config.examDate}
      />

      <div className="flex-1 flex flex-col">
        <header className="border-b border-border px-4 py-4 flex items-center justify-between">
          <div>
            <h1 className="text-xl font-serif font-bold text-foreground">
              {config.name}
            </h1>
            <p className="text-xs text-muted-foreground">
              Subject workspace · {subjectId}
            </p>
          </div>
        </header>

        <main className="flex-1 p-6 lg:p-8 overflow-y-auto">
          <div className="container">
            <div className="space-y-6">
              <section>
                <h2 className="text-2xl font-serif font-bold text-foreground mb-4">
                  Welcome to {config.name}
                </h2>
                <p className="text-muted-foreground">
                  Select a section from the sidebar to begin studying. Use
                  <strong>Original Materials</strong> to read the professor&apos;s
                  documents, or <strong>Visual Study Guides</strong> for generated
                  explanations.
                </p>
              </section>

              <section className="grid grid-cols-1 md:grid-cols-3 gap-6">
                <a
                  href={`/subjects/${subjectId}/materials`}
                  className="rounded-lg border border-border bg-card p-6 hover:border-primary/50 transition-colors"
                >
                  <div className="flex items-center gap-3 mb-3">
                    <span className="w-5 h-5" />
                    <span className="font-medium">Original Materials</span>
                  </div>
                  <p className="text-sm text-muted-foreground">
                    Textbook, lectures, labs, past exams
                  </p>
                </a>
                <a
                  href={`/subjects/${subjectId}/study-guides`}
                  className="rounded-lg border border-border bg-card p-6 hover:border-primary/50 transition-colors"
                >
                  <div className="flex items-center gap-3 mb-3">
                    <span className="w-5 h-5" />
                    <span className="font-medium">Visual Study Guides</span>
                  </div>
                  <p className="text-sm text-muted-foreground">
                    Generated chapter explanations (PDF)
                  </p>
                </a>
                <a
                  href={`/subjects/${subjectId}/practice`}
                  className="rounded-lg border border-border bg-card p-6 hover:border-primary/50 transition-colors"
                >
                  <div className="flex items-center gap-3 mb-3">
                    <span className="w-5 h-5" />
                    <span className="font-medium">Practice</span>
                  </div>
                  <p className="text-sm text-muted-foreground">
                    Chapter/lecture practice &amp; saved questions
                  </p>
                </a>
              </section>
            </div>
          </div>
        </main>
      </div>
    </div>
  );
}
