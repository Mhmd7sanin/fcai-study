import { SubjectSidebar } from "@/components/subject-sidebar";
import { ExamCountdown } from "@/components/exam-countdown";

interface SubjectWorkspaceProps {
  params: { id: string };
}

export function generateStaticParams() {
  return [
    { id: "computer-architecture" },
    { id: "operating-systems" },
  ];
}

// Mock subject config — replaced by real ingestion data in Phase 2
const SUBJECT_CONFIGS: Record<string, { name: string; examDate?: string }> = {
  "computer-architecture": {
    name: "Computer Architecture and Organization",
    examDate: "2027-01-15T10:00:00+02:00",
  },
};

const EXAM_GROUPS: Record<string, { label: string; items: { label: string; href: string }[] }[]> = {
  "computer-architecture": [
    {
      label: "Midterms",
      items: [
        { label: "Midterm 2026 (Part 1)", href: "/subjects/computer-architecture/exams/midterm-2026-p1" },
        { label: "Midterm 2026 (Part 2)", href: "/subjects/computer-architecture/exams/midterm-2026-p2" },
      ],
    },
    {
      label: "Finals",
      items: [
        { label: "Final 2017", href: "/subjects/computer-architecture/exams/final-2017" },
        { label: "Final 2016", href: "/subjects/computer-architecture/exams/final-2016" },
        { label: "Final 2014", href: "/subjects/computer-architecture/exams/final-2014" },
        { label: "Final 2013", href: "/subjects/computer-architecture/exams/final-2013" },
        { label: "Final 2012", href: "/subjects/computer-architecture/exams/final-2012" },
        { label: "Final 2011", href: "/subjects/computer-architecture/exams/final-2011" },
        { label: "Final 2009", href: "/subjects/computer-architecture/exams/final-2009" },
      ],
    },
    {
      label: "Mocks",
      items: [],
    },
  ],
};

export default function SubjectWorkspace({
  params,
}: SubjectWorkspaceProps) {
  const subjectId = params.id;
  const config = SUBJECT_CONFIGS[subjectId];
  const exams = EXAM_GROUPS[subjectId] || [];

  if (!config) {
    return (
      <div className="container py-12">
        <h1 className="text-2xl font-serif font-bold">Subject not found</h1>
        <p className="text-muted-foreground">The subject "{subjectId}" is not configured.</p>
      </div>
    );
  }

  return (
    <div className="flex flex-col lg:flex-row min-h-screen bg-background">
      <SubjectSidebar
        subjectId={subjectId}
        subjectName={config.name}
        examDate={config.examDate}
        exams={exams}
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
          <div className="flex items-center gap-2">
            <ExamCountdown examDate={config.examDate} className="hidden lg:block" />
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
                    <FileTextIcon className="w-5 h-5 text-muted-foreground" />
                    <span className="font-medium">Original Materials</span>
                  </div>
                  <p className="text-sm text-muted-foreground">Textbook, lectures, labs, past exams</p>
                </a>
                <a
                  href={`/subjects/${subjectId}/study-guides`}
                  className="rounded-lg border border-border bg-card p-6 hover:border-primary/50 transition-colors"
                >
                  <div className="flex items-center gap-3 mb-3">
                    <BookOpenIcon className="w-5 h-5 text-muted-foreground" />
                    <span className="font-medium">Visual Study Guides</span>
                  </div>
                  <p className="text-sm text-muted-foreground">Generated chapter explanations (PDF)</p>
                </a>
                <a
                  href={`/subjects/${subjectId}/practice`}
                  className="rounded-lg border border-border bg-card p-6 hover:border-primary/50 transition-colors"
                >
                  <div className="flex items-center gap-3 mb-3">
                    <PlayIcon className="w-5 h-5 text-muted-foreground" />
                    <span className="font-medium">Practice</span>
                  </div>
                  <p className="text-sm text-muted-foreground">Chapter/lecture practice &amp; saved questions</p>
                </a>
              </section>
            </div>
          </div>
        </main>
      </div>
    </div>
  );
}

function FileTextIcon({ className }: { className?: string }) {
  return (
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
      className={className}
    >
      <path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z" />
      <polyline points="14 2 14 8 20 8" />
      <line x1="16" y1="13" x2="8" y2="13" />
      <line x1="16" y1="17" x2="8" y2="17" />
      <polyline points="10 9 9 9 8 9" />
    </svg>
  );
}

function BookOpenIcon({ className }: { className?: string }) {
  return (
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
      className={className}
    >
      <path d="M2 3h6a4 4 0 0 1 4 4v14a3 3 0 0 0-3-3H2z" />
      <path d="M22 3h-6a4 4 0 0 0-4 4v14a3 3 0 0 1 3-3h7z" />
    </svg>
  );
}

function PlayIcon({ className }: { className?: string }) {
  return (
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
      className={className}
    >
      <polygon points="5 3 19 12 5 21 5 3" />
    </svg>
  );
}
