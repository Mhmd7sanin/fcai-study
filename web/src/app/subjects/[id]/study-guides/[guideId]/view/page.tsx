import { PdfViewer } from "@/components/pdf-viewer";
import Link from "next/link";

interface StudyGuideViewPageProps {
  params: { id: string; guideId: string };
}

export function generateStaticParams() {
  return [
    { id: "computer-architecture", guideId: "ch1-introduction" },
  ];
}

export default function StudyGuideViewPage({
  params,
}: StudyGuideViewPageProps) {
  const subjectId = params.id;

  return (
    <div className="container py-8">
      <nav className="flex items-center gap-2 mb-6">
        <Link
          href={`/subjects/${subjectId}/study-guides`}
          className="text-sm text-muted-foreground hover:text-foreground transition-colors"
        >
          ← Back to Study Guides
        </Link>
      </nav>

      <h1 className="text-2xl font-serif font-bold text-foreground mb-2">
        Study Guide
      </h1>
      <p className="text-muted-foreground mb-6">
        Generated educational explanation. Separate from the professor&apos;s
        original documents.
      </p>

      <PdfViewer src="/content/computer-architecture/study-guides/ch1-introduction.pdf" />

      <div className="mt-8 border-t border-border pt-6">
        <p className="text-xs text-muted-foreground uppercase tracking-widest">
          Generated document · Not a replacement for original course materials
        </p>
      </div>
    </div>
  );
}
