import { PdfViewer } from "@/components/pdf-viewer";
import Link from "next/link";

interface PdfViewPageProps {
  params: { id: string; materialId: string };
}

export function generateStaticParams() {
  return [
    { id: "computer-architecture", materialId: "textbook" },
    { id: "computer-architecture", materialId: "lecture-01" },
  ];
}

const MATERIAL_PDFS: Record<string, { title: string; src: string; pageCount: number }> = {
  textbook: {
    title: "Textbook — Computer Organization and Design",
    src: "/content/computer-architecture/originals/textbook.pdf",
    pageCount: 600,
  },
  "lecture-01": {
    title: "Lecture 01 — Ch1 Introduction part 1",
    src: "/content/computer-architecture/originals/lecture-01.pdf",
    pageCount: 40,
  },
} as const;

export default function PdfViewPage({
  params,
}: PdfViewPageProps) {
  const material = MATERIAL_PDFS[params.materialId];
  const subjectId = params.id;

  if (!material) {
    return (
      <div className="container py-12">
        <h1 className="text-2xl font-serif font-bold">Material not found</h1>
        <Link
          href={`/subjects/${subjectId}/materials`}
          className="text-primary hover:underline"
        >
          ← Back to materials
        </Link>
      </div>
    );
  }

  return (
    <div className="container py-8">
      <nav className="flex items-center gap-2 mb-6">
        <Link
          href={`/subjects/${subjectId}/materials`}
          className="text-sm text-muted-foreground hover:text-foreground transition-colors"
        >
          ← Back to Original Materials
        </Link>
      </nav>

      <div className="flex flex-col lg:flex-row gap-6">
        <div className="flex-1">
          <h1 className="text-2xl font-serif font-bold text-foreground mb-2">
            {material.title}
          </h1>
          <p className="text-muted-foreground mb-6">
            Page navigation · Zoom · Search · Thumbnails · Fullscreen
          </p>
          <PdfViewer src={material.src} />
        </div>

        <aside className="lg:w-72 hidden lg:block border-l border-border pl-6">
          <h3 className="text-sm font-semibold text-foreground mb-3">Document</h3>
          <p className="text-xs text-muted-foreground mb-4">
            {material.pageCount} pages
          </p>
          <div className="rounded-lg border border-border bg-card p-4">
            <p className="text-xs text-muted-foreground mb-3">
              Use keyboard shortcuts to navigate:
            </p>
            <ul className="text-xs text-muted-foreground space-y-1">
              <li>← / → Previous / Next page</li>
              <li>↑ / ↓ Scroll</li>
              <li>Ctrl + F Search</li>
              <li>F Fullscreen</li>
            </ul>
          </div>
        </aside>
      </div>
    </div>
  );
}
