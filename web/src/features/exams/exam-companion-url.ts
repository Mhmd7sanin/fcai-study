export function examCompanionPdfUrl(subjectId: string, examId: string): string {
  return `/content/${encodeURIComponent(subjectId)}/exam-companions/${encodeURIComponent(examId)}.pdf`;
}

/** In-site viewer route for a companion PDF (no new tab). */
export function examCompanionViewUrl(
  subjectId: string,
  kind: "exams" | "mocks",
  examId: string
): string {
  return `/subjects/${encodeURIComponent(subjectId)}/${kind}/${encodeURIComponent(examId)}/companion/`;
}
