import { notFound } from "next/navigation";
import { getBank, getSubject } from "@/lib/content";
import { practiceScopeParams } from "@/lib/route-params";
import { SubjectShell } from "@/features/shell/subject-shell";
import { PracticeScope } from "@/features/practice/practice-scope";

export function generateStaticParams() {
  return practiceScopeParams();
}

export default async function PracticeScopePage({
  params,
}: {
  params: Promise<{ id: string; kind: string; targetId: string }>;
}) {
  const { id, kind, targetId } = await params;
  const subject = getSubject(id);
  if (!subject || subject.status !== "available") notFound();
  const questions = getBank(id)?.questions ?? [];
  const backHref = `/subjects/${subject.id}/practice/`;

  if (kind === "chapter") {
    const chapter = subject.chapters.find((c) => c.id === targetId);
    if (!chapter) notFound();
    const scoped = questions.filter((q) => q.chapterId === chapter.id);
    return (
      <SubjectShell subject={subject}>
        <PracticeScope
          subject={subject}
          eyebrow={`Practice · Chapter ${chapter.number} · Sections ${chapter.range}`}
          title={chapter.title}
          backHref={backHref}
          backLabel="Practice"
          questions={scoped}
        />
      </SubjectShell>
    );
  }

  if (kind === "lecture") {
    const lecture = subject.lectures.find((l) => l.id === targetId);
    if (!lecture) notFound();
    const scoped = questions.filter((q) => q.lectureId === lecture.id);
    const chapter = subject.chapters.find((c) => c.id === lecture.chapterId);
    return (
      <SubjectShell subject={subject}>
        <PracticeScope
          subject={subject}
          eyebrow={`Practice · Lecture · Chapter ${chapter?.number ?? ""}`}
          title={lecture.title}
          backHref={backHref}
          backLabel="Practice"
          questions={scoped}
        />
      </SubjectShell>
    );
  }

  notFound();
}
