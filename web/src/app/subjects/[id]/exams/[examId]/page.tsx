import Link from "next/link";
import { Clock, FileText, Play } from "lucide-react";
import { notFound } from "next/navigation";

const MODES = [
  { value: "practice", label: "Practice mode", description: "Check answers as you go. See explanations immediately." },
  { value: "simulation", label: "Exam simulation", description: "Timed exam. No feedback until you submit. Results after." },
] as const;

interface ExamSetupPageProps {
  params: { id: string; examId: string };
  searchParams: { mode?: string; shuffle?: string; timer?: string };
}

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
}: ExamSetupPageProps) {
  const subjectId = params.id;
  const examId = params.examId;
  const mode = (searchParams.mode as "practice" | "simulation") || "simulation";
  const shuffleQuestions = searchParams.shuffle === "true";
  const showTimer = searchParams.timer === "true";

  const config = examConfigs[examId];

  if (!config) {
    notFound();
  }

  const startUrl = `/subjects/${subjectId}/take/${examId}?mode=${mode}&shuffle=${shuffleQuestions}&timer=${showTimer}`;

  return (
    <div className="container py-8 max-w-2xl">
      <nav className="flex items-center gap-2 mb-6">
        <Link
          href={`/subjects/${subjectId}/exams`}
          className="text-sm text-muted-foreground hover:text-foreground transition-colors"
        >
          ← Back to Exams
        </Link>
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
          <div className="flex items-center gap-2">
            <Clock className="w-4 h-4 text-muted-foreground" />
            <span className="text-sm font-medium text-foreground">{config.duration} min</span>
          </div>
        </div>

        <div className="space-y-4">
          <div className="p-3 rounded-lg border border-border bg-muted/30">
            <p className="text-xs font-semibold uppercase tracking-wider text-muted-foreground mb-3">
              Choose mode
            </p>
            {MODES.map((m) => (
              <label
                key={m.value}
                className={`cursor-pointer rounded-lg p-2 transition-colors ${
                  mode === m.value
                    ? "bg-primary/10 border border-primary/20"
                    : "bg-transparent hover:bg-accent"
                }`}
              >
                <input
                  type="radio"
                  name="mode"
                  value={m.value}
                  defaultChecked={mode === m.value}
                  className="sr-only peer"
                />
                <div className="flex items-center gap-2 peer-checked:text-primary">
                  <FileText className={`w-4 h-4 ${mode === m.value ? "text-primary" : "text-muted-foreground"}`} />
                  <div>
                    <div className="text-sm font-medium">{m.label}</div>
                    <div className="text-xs text-muted-foreground">{m.description}</div>
                  </div>
                </div>
              </label>
            ))}
          </div>

          <div className="p-3 rounded-lg border border-border bg-muted/30">
            <p className="text-xs font-semibold uppercase tracking-wider text-muted-foreground mb-3">
              Session options
            </p>
            <label className="flex items-center gap-2 cursor-pointer">
              <input
                type="checkbox"
                defaultChecked={shuffleQuestions}
                className="rounded-md text-primary focus:ring-primary"
              />
              <span className="text-sm">Shuffle question order</span>
            </label>
            <label className="flex items-center gap-2 cursor-pointer">
              <input
                type="checkbox"
                defaultChecked={showTimer}
                className="rounded-md text-primary focus:ring-primary"
              />
              <span className="text-sm">Show session timer</span>
            </label>
          </div>
        </div>

        <div className="mt-6 flex items-center justify-between">
          <div className="text-sm text-muted-foreground">
            No accounts &bull; Progress saved locally in your browser
          </div>
          <a
            href={startUrl}
            className="flex items-center gap-2 rounded-lg bg-primary px-4 py-2 text-sm font-medium text-primary-foreground hover:bg-primary/90 transition-colors"
          >
            <Play className="w-4 h-4" />
            <span>Start Exam</span>
          </a>
        </div>
      </div>

      <div className="rounded-lg border border-border bg-card p-6">
        <h3 className="text-sm font-semibold text-foreground mb-3">
          Important instructions
        </h3>
        <ul className="text-sm text-muted-foreground space-y-2 list-disc pl-6">
          <li>Your progress is saved automatically as you work.</li>
          <li>You can refresh or close the browser and resume later.</li>
          <li>For timed exams, the deadline is fixed — it does not reset on refresh.</li>
          <li>Answers are never transmitted anywhere. All data stays in your browser.</li>
          <li>No answers are revealed until you check (practice) or submit (simulation).</li>
        </ul>
      </div>
    </div>
  );
}
