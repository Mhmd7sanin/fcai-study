import Link from "next/link";
import { BookOpen, File } from "lucide-react";

interface StudyGuidesPageProps {
  params: { id: string };
}

export function generateStaticParams() {
  return [
    { id: "computer-architecture" },
    { id: "operating-systems" },
  ];
}

const STUDY_GUIDES = [
  {
    id: "ch1-introduction",
    title: "Chapter 1 — Introduction",
    chapterId: "ch1",
    sectionRange: "1.1–1.15",
    description: "Fundamentals of computer architecture, technology trends, and cost.",
    generatedAt: "2026-12-27",
    pdfUrl: "/content/computer-architecture/study-guides/ch1-introduction.pdf",
  },
] as const;

export default function StudyGuidesPage({
  params,
}: StudyGuidesPageProps) {
  const subjectId = params.id;

  return (
    <div className="container py-8">
      <nav className="flex items-center gap-2 mb-6">
        <Link
          href={`/subjects/${subjectId}`}
          className="text-sm text-muted-foreground hover:text-foreground transition-colors"
        >
          ← Back to {subjectId}
        </Link>
      </nav>

      <h1 className="text-2xl font-serif font-bold text-foreground mb-2">
        Visual Study Guides
      </h1>
      <p className="text-muted-foreground mb-8">
        Professionally generated explanations — separate from the professor&apos;s
        original documents. Designed for clarity, not just summary.
      </p>

      <div className="space-y-4">
        {STUDY_GUIDES.map((guide) => (
          <a
            key={guide.id}
            href={`/subjects/${subjectId}/study-guides/${guide.id}/view`}
            className="flex items-center gap-4 rounded-lg border border-border bg-card p-4 hover:border-primary/50 transition-colors"
          >
            <div className="flex-shrink-0 w-12 h-12 rounded-lg flex items-center justify-center border border-border">
              <BookOpen className="w-5 h-5 text-muted-foreground" />
            </div>
            <div className="flex-1">
              <h3 className="font-medium text-foreground">{guide.title}</h3>
              <div className="flex items-center gap-2 text-xs text-muted-foreground mt-1">
                <span>{guide.chapterId}</span>
                <span>·</span>
                <span>{guide.sectionRange}</span>
              </div>
              <p className="text-sm text-muted-foreground mt-2">
                {guide.description}
              </p>
            </div>
            <div className="flex items-center gap-2 text-xs text-muted-foreground">
              <File className="w-3 h-3" />
              <span>Open PDF</span>
            </div>
          </a>
        ))}
      </div>
    </div>
  );
}
