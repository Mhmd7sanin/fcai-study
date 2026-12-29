import { getExamsIndex, getGuidesIndex, getMaterialsIndex, getSubjects } from "./content";

export function availableSubjects() {
  return getSubjects().filter((s) => s.status === "available");
}

export function materialParams() {
  return availableSubjects().flatMap((s) =>
    (getMaterialsIndex(s.id)?.materials ?? []).map((m) => ({ id: s.id, materialId: m.id }))
  );
}

export function guideParams() {
  return availableSubjects().flatMap((s) =>
    (getGuidesIndex(s.id)?.guides ?? []).map((g) => ({ id: s.id, guideId: g.id }))
  );
}

export function examParams() {
  return availableSubjects().flatMap((s) =>
    (getExamsIndex(s.id)?.exams ?? [])
      .filter((e) => e.group === "midterm" || e.group === "final")
      .map((e) => ({ id: s.id, examId: e.id }))
  );
}

export function mockParams() {
  return availableSubjects().flatMap((s) =>
    (getExamsIndex(s.id)?.exams ?? [])
      .filter((e) => e.group === "mock")
      .map((e) => ({ id: s.id, mockId: e.id }))
  );
}

export function practiceScopeParams() {
  return availableSubjects().flatMap((s) => [
    ...s.chapters.map((c) => ({ id: s.id, kind: "chapter", targetId: c.id })),
    ...s.lectures.map((l) => ({ id: s.id, kind: "lecture", targetId: l.id })),
  ]);
}
