import Link from "next/link";
import { FileText, File } from "lucide-react";

interface MaterialsPageProps {
  params: { id: string };
}

export function generateStaticParams() {
  return [
    { id: "computer-architecture" },
    { id: "operating-systems" },
  ];
}

const MATERIALS = [
  {
    id: "textbook",
    title: "Textbook — Computer Organization and Design",
    type: "textbook",
    pdfUrl: "/content/computer-architecture/originals/textbook.pdf",
    description: "The Hardware/Software Interface — primary knowledge source.",
  },
  {
    id: "lecture-01",
    title: "Lecture 01 — Ch1 Introduction part 1",
    type: "lecture",
    pdfUrl: "/content/computer-architecture/originals/lecture-01.pdf",
    pageCount: 40,
    description: "Introduction to computer architecture.",
  },
] as const;

export default function MaterialsPage({
  params,
}: MaterialsPageProps) {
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
        Original Materials
      </h1>
      <p className="text-muted-foreground mb-8">
        Professor&apos;s original course resources — textbook, lectures, labs, and past exams.
        These documents remain unchanged.
      </p>

      <div className="space-y-4">
        {MATERIALS.map((material) => (
          <a
            key={material.id}
            href={`/subjects/${subjectId}/materials/${material.id}/view`}
            className="flex items-center gap-4 rounded-lg border border-border bg-card p-4 hover:border-primary/50 transition-colors"
          >
            <div className="flex-shrink-0 w-12 h-12 rounded-lg flex items-center justify-center border border-border">
              <File className="w-5 h-5 text-muted-foreground" />
            </div>
            <div className="flex-1">
              <h3 className="font-medium text-foreground">{material.title}</h3>
              <p className="text-xs text-muted-foreground">
                {material.type} &bull; {material.description}
              </p>
            </div>
            <div className="flex items-center gap-2 text-xs text-muted-foreground">
              <FileText className="w-3 h-3" />
              <span>Open PDF</span>
            </div>
          </a>
        ))}
      </div>
    </div>
  );
}
