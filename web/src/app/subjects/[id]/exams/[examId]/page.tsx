export function generateStaticParams() {
  return [
    { id: "computer-architecture", examId: "midterm-2026-p1" },
    { id: "computer-architecture", examId: "midterm-2026-p2" },
    { id: "computer-architecture", examId: "final-2017" },
    { id: "computer-architecture", examId: "final-2016" },
    { id: "computer-architecture", examId: "final-2014" },
    { id: "computer-architecture", examId: "final-2013" },
    { id: "computer-architecture", examId: "final-2012" },
    { id: "computer-architecture", examId: "final-2011" },
    { id: "computer-architecture", examId: "final-2009" },
  ];
}

export default function ExamSetupPage({
  params,
  searchParams,
}: {
  params: { id: string; examId: string };
  searchParams: { mode?: string; shuffle?: string; timer?: string };
}) {
  const subjectId = params.id;
  const examId = params.examId;
  const mode = (searchParams.mode as "practice" | "simulation") || "simulation";

  const examConfigs: Record<string, { title: string; type: string; questions: number; duration: number }> = {
    "midterm-2026-p1": { title: "Midterm 2026 (Part 1)", type: "Midterm", questions: 25, duration: 60 },
    "midterm-2026-p2": { title: "Midterm 2026 (Part 2)", type: "Midterm", questions: 25, duration: 60 },
    "final-2017": { title: "Final Exam 2017", type: "Final", questions: 50, duration: 120 },
    "final-2016": { title: "Final Exam 2016", type: "Final", questions: 50, duration: 120 },
    "final-2014": { title: "Final Exam 2014", type: "Final", questions: 50, duration: 120 },
    "final-2013": { title: "Final Exam 2013", type: "Final", questions: 50, duration: 120 },
    "final-2012": { title: "Final Exam 2012", type: "Final", questions: 50, duration: 120 },
    "final-2011": { title: "Final Exam 2011", type: "Final", questions: 50, duration: 120 },
    "final-2009": { title: "Final Exam 2009", type: "Final", questions: 50, duration: 120 },
  };

  const config = examConfigs[examId];

  if (!config) {
    return (
      <div className="container py-12">
        <h1 className="text-2xl font-serif font-bold">Exam not found</h1>
      </div>
    );
  }

  const startUrl = `/subjects/${subjectId}/take/${examId}?mode=${mode}&shuffle=true&timer=true`;

  return (
    <div className="container py-8 max-w-2xl">
      <nav className="flex items-center gap-2 mb-6">
        <a
          href={`/subjects/${subjectId}/exams`}
          className="text-sm text-muted-foreground hover:text-foreground transition-colors"
        >
          ← Back to Exams
        </a>
      </nav>

      <div className="rounded-xl border border-border bg-card p-6 mb-6">
        <div className="flex items-center justify-between mb-4">
          <div>
            <h1 className="text-xl font-serif font-bold text-foreground">
              {config.title}
            </h1>
            <p className="text-xs text-muted-foreground uppercase tracking-wider">
              {config.type} · {config.questions} questions · {config.duration} minutes
            </p>
          </div>
        </div>

        <div className="space-y-4">
          <div className="p-3 rounded-lg border border-border bg-muted/30">
            <p className="text-xs font-semibold uppercase tracking-wider text-muted-foreground mb-3">
              Choose mode
            </p>
            <label className="flex items-center gap-2 cursor-pointer block">
              <input
                type="radio"
                name="mode"
                value="practice"
                defaultChecked={mode === "practice"}
                className="rounded text-primary focus:ring-primary"
              />
              <span className="text-sm">Practice mode — check answers as you go</span>
            </label>
            <label className="flex items-center gap-2 cursor-pointer block mt-2">
              <input
                type="radio"
                name="mode"
                value="simulation"
                defaultChecked={mode === "simulation"}
                className="rounded text-primary focus:ring-primary"
              />
              <span className="text-sm">Exam simulation — timed, no feedback until submit</span>
            </label>
          </div>
        </div>

        <div className="mt-6 flex items-center justify-between">
          <div className="text-sm text-muted-foreground">
            Progress saved locally in your browser
          </div>
          <a
            href={startUrl}
            className="flex items-center gap-2 rounded-lg bg-primary px-4 py-2 text-sm font-medium text-primary-foreground hover:bg-primary/90 transition-colors"
          >
            <span className="w-4 h-4" />
            <span>Start Exam</span>
          </a>
        </div>
      </div>
    </div>
  );
}
