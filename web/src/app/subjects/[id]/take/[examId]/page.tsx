import { ExamTakeClient } from "@/components/exam-take-client";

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

export default function ExamTakePage({
  params,
  searchParams,
}: {
  params: { id: string; examId: string };
  searchParams: { mode?: string; shuffle?: string; timer?: string };
}) {
  return (
    <ExamTakeClient
      subjectId={params.id}
      examId={params.examId}
      mode={(searchParams.mode as "practice" | "simulation") || "simulation"}
      shuffleQuestions={searchParams.shuffle === "true"}
      showTimer={searchParams.timer === "true"}
    />
  );
}
