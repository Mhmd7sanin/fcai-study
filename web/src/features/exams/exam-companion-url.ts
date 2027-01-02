export function examCompanionPdfUrl(subjectId: string, examId: string): string {
  return `/content/${encodeURIComponent(subjectId)}/exam-companions/${encodeURIComponent(examId)}.pdf`;
}
