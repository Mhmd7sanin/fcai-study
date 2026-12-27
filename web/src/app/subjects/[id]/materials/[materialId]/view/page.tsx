export function generateStaticParams() {
  return [
    { id: "computer-architecture", materialId: "textbook" },
    { id: "computer-architecture", materialId: "midterm-2026-p1" },
    { id: "computer-architecture", materialId: "midterm-2026-p2" },
    { id: "computer-architecture", materialId: "final-2017" },
  ];
}

export default function PdfViewPage({
  params,
}: {
  params: { id: string; materialId: string };
}) {
  const subjectId = params.id;
  const materialId = params.materialId;

  const materialMap: Record<string, { title: string; src: string }> = {
    textbook: {
      title: "Textbook — Computer Organization and Design",
      src: "/content/computer-architecture/originals/textbook.pdf",
    },
    "midterm-2026-p1": {
      title: "Midterm 2026 (Part 1)",
      src: "/content/computer-architecture/originals/exams/midterm/Midterm 2026(part1).pdf",
    },
    "midterm-2026-p2": {
      title: "Midterm 2026 (Part 2)",
      src: "/content/computer-architecture/originals/exams/midterm/Midterm 2026(part2).pdf",
    },
    "final-2017": {
      title: "Final Exam 2017",
      src: "/content/computer-architecture/originals/exams/final/2017.jpg",
    },
  };

  const material = materialMap[materialId];

  if (!material) {
    return (
      <div className="container py-12">
        <nav className="flex items-center gap-2 mb-6">
          <a
            href={`/subjects/${subjectId}/materials`}
            className="text-sm text-muted-foreground hover:text-foreground transition-colors"
          >
            ← Back to Original Materials
          </a>
        </nav>
        <h1 className="text-2xl font-serif font-bold text-foreground">
          Material not found
        </h1>
      </div>
    );
  }

  return (
    <div className="container py-8">
      <nav className="flex items-center gap-2 mb-6">
        <a
          href={`/subjects/${subjectId}/materials`}
          className="text-sm text-muted-foreground hover:text-foreground transition-colors"
        >
          ← Back to Original Materials
        </a>
      </nav>

      <div className="flex flex-col lg:flex-row gap-6">
        <div className="flex-1">
          <h1 className="text-2xl font-serif font-bold text-foreground mb-2">
            {material.title}
          </h1>
          <p className="text-muted-foreground mb-6">
            Original course material — unchanged
          </p>
          <div className="rounded-lg border border-border bg-card overflow-hidden flex flex-col" style={{ height: "min(85vh, 900px)" }}>
            <embed
              src={material.src}
              type="application/pdf"
              className="w-full h-full"
            />
          </div>
        </div>
      </div>
    </div>
  );
}
