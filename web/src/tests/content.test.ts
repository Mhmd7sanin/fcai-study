import * as fs from "node:fs";
import * as path from "node:path";
import { describe, expect, it } from "vitest";
import {
  getBank,
  getExamsIndex,
  getGuidesIndex,
  getMaterialsIndex,
  getSubject,
  getSubjects,
} from "@/lib/content";
import { generateMockPaper, idsResolvable } from "@/lib/mocks";
import { examCompanionPdfUrl, examCompanionViewUrl } from "@/features/exams/exam-companion-url";

describe("content registry", () => {
  it("exposes coa and os as available", () => {
    const subjects = getSubjects();
    expect(subjects.map((s) => s.id)).toEqual(["coa", "os"]);
    const coa = getSubject("coa")!;
    expect(coa.status).toBe("available");
    expect(coa.courseCode).toBe("CS331");
    expect(coa.chapters.map((c) => c.id)).toEqual(["ch1", "ch2", "ch4", "ch5"]);
    expect(coa.lectures.length).toBeGreaterThan(0);
    expect(coa.examSchedule.examDate).toBeTruthy();
    const os = getSubject("os")!;
    expect(os.status).toBe("available");
    expect(os.courseCode).toBe("CS341");
    expect(os.chapters.map((c) => c.id)).toEqual(["ch1", "ch2", "ch3", "ch5", "ch6", "ch8", "ch9"]);
    expect(os.lectures).toHaveLength(7);
    expect(os.labs).toHaveLength(6);
    expect(os.examSchedule.examDate).toBe("2027-01-02T09:00:00+02:00");
    expect(getSubject("unknown")).toBeNull();
  });
});

describe("question bank", () => {
  const subject = getSubject("coa")!;
  const bank = getBank("coa")!;

  it("contains a unique, well-formed set of questions", () => {
    expect(bank.questions).toHaveLength(126);
    const ids = new Set(bank.questions.map((q) => q.id));
    expect(ids.size).toBe(bank.questions.length);
    const chapterIds = new Set(subject.chapters.map((c) => c.id));
    for (const q of bank.questions) {
      expect(chapterIds.has(q.chapterId)).toBe(true);
      expect(q.questionText.trim().length).toBeGreaterThan(10);
      expect(q.explanation.trim().length).toBeGreaterThan(0);
      if (q.type === "essay") {
        expect(q.modelAnswer.trim().length).toBeGreaterThan(0);
        const scheme = q.markingScheme.reduce((sum, row) => sum + row.marks, 0);
        expect(scheme).toBe(q.marks);
      } else {
        expect(q.options.length).toBeGreaterThanOrEqual(2);
        const optionIds = new Set(q.options.map((o) => o.id));
        expect(q.correctOptionIds.length).toBeGreaterThan(0);
        for (const id of q.correctOptionIds) expect(optionIds.has(id)).toBe(true);
      }
    }
  });

  it("has questions in every chapter for practice", () => {
    for (const chapter of subject.chapters) {
      const count = bank.questions.filter((q) => q.chapterId === chapter.id).length;
      expect(count).toBeGreaterThanOrEqual(6);
    }
  });
});

describe("exams and mock templates", () => {
  const bank = getBank("coa")!;
  const index = getExamsIndex("coa")!;
  const ids = new Set(bank.questions.map((q) => q.id));

  it("references only existing questions in historical papers", () => {
    const examIds = new Set(index.exams.map((e) => e.id));
    expect(examIds.size).toBe(index.exams.length);
    const historical = index.exams.filter((e) => e.group !== "mock");
    expect(historical.length).toBeGreaterThanOrEqual(9);
    for (const exam of historical) {
      expect(exam.questionIds.length).toBeGreaterThan(0);
      for (const qid of exam.questionIds) expect(ids.has(qid)).toBe(true);
      expect(exam.durationMinutes).toBeGreaterThan(0);
    }
  });

  it("defines only the final mock template with five seeded mocks", () => {
    const final = index.mockTemplates.find((t) => t.id === "final")!;
    expect(index.mockTemplates).toEqual([final]);
    expect(final.durationMinutes).toBeGreaterThan(0);
    expect(final.slots.length).toBeGreaterThan(0);
    // The blueprint profile must point at real final exams sharing its duration.
    expect(index.generation?.blueprintSource).toBe("professor-uploaded-finals");
    expect(index.generation?.sourceExamIds.length).toBeGreaterThan(0);
    for (const sourceId of index.generation!.sourceExamIds) {
      const source = index.exams.find((e) => e.id === sourceId)!;
      expect(source.group).toBe("final");
      expect(source.durationMinutes).toBe(final.durationMinutes);
    }

    const mocks = index.exams.filter((e) => e.group === "mock");
    expect(mocks).toHaveLength(5);
    expect(new Set(mocks.map((m) => m.seed)).size).toBe(5);
    for (const m of mocks) expect(m.id).toMatch(/^mock-\d{3}$/);
    for (const mock of mocks) {
      expect(mock.seed).toBeTypeOf("number");
      expect(mock.questionIds).toEqual([]);
      const template = index.mockTemplates.find((t) => t.id === mock.templateId)!;
      const paper = generateMockPaper(template, bank.questions, { kind: "full" }, mock.seed!);
      expect(paper.missingSlots).toBe(0);
      expect(paper.questionIds).toHaveLength(template.slots.length);
      expect(idsResolvable(paper.questionIds, bank.questions)).toBe(true);
    }
  });
});

describe("materials and study guides", () => {
  it("publishes materials with valid categories and files", () => {
    const index = getMaterialsIndex("coa")!;
    const categoryIds = new Set(index.categories.map((c) => c.id));
    expect(index.materials.length).toBeGreaterThan(20);
    for (const m of index.materials) {
      expect(categoryIds.has(m.category)).toBe(true);
      if (m.kind === "text") {
        expect((m.text ?? "").length).toBeGreaterThan(0);
      } else {
        expect(m.url).toMatch(/^\/content\/coa\//);
      }
    }
  });

  it("publishes one study guide per chapter as PDF", () => {
    const subject = getSubject("coa")!;
    const guides = getGuidesIndex("coa")!.guides;
    expect(guides).toHaveLength(4);
    const chapterIds = new Set(subject.chapters.map((c) => c.id));
    for (const g of guides) {
      expect(chapterIds.has(g.chapterId)).toBe(true);
      expect(g.pdfUrl).toMatch(/^\/content\/coa\/study-guides\/.+\.pdf$/);
      expect(g.pageCount).toBeGreaterThan(0);
    }
  });

  it("attributes COA lecture slides to Dr. Laila Al-Safoury, not the course professor", () => {
    const materials = getMaterialsIndex("coa")!;
    const lectures = materials.materials.filter((m) => m.category === "lecture");
    expect(lectures.length).toBeGreaterThan(0);
    for (const lec of lectures) {
      expect(lec.instructor).toMatch(/Laila/i);
      expect(lec.instructor).not.toMatch(/Ahmed/i);
    }
    // The subject-level professor remains the course professor/examiner.
    expect(getSubject("coa")!.professor).toMatch(/Ahmed/i);
  });
});

describe("exam companion PDFs", () => {
  it("derives and publishes one PDF for every indexed historical exam and fixed mock", () => {
    for (const subjectId of ["coa", "os"]) {
      const index = getExamsIndex(subjectId)!;
      const exams = index.exams.filter(
        (exam) => exam.group === "midterm" || exam.group === "final" || exam.group === "mock"
      );
      expect(exams.length).toBeGreaterThan(0);

      for (const exam of exams) {
        const url = examCompanionPdfUrl(subjectId, exam.id);
        expect(url).toBe(`/content/${subjectId}/exam-companions/${exam.id}.pdf`);
        expect(examCompanionViewUrl(subjectId, exam.group === "mock" ? "mocks" : "exams", exam.id)).toBe(
          `/subjects/${subjectId}/${exam.group === "mock" ? "mocks" : "exams"}/${exam.id}/companion/`
        );
        expect(
          fs.existsSync(path.join(process.cwd(), "public", url.replace(/^\//, "")))
        ).toBe(true);
      }
    }
  });

  it("uses the same deterministic question order as the fixed seeded mock route", () => {
    for (const subjectId of ["coa", "os"]) {
      const index = getExamsIndex(subjectId)!;
      const bank = getBank(subjectId)!;
      const byId = new Map(bank.questions.map((question) => [question.id, question]));

      for (const exam of index.exams.filter((entry) => entry.group === "mock")) {
        const template = index.mockTemplates.find((entry) => entry.id === exam.templateId)!;
        const paper = generateMockPaper(template, bank.questions, { kind: "full" }, exam.seed!);
        expect(paper.missingSlots).toBe(0);
        expect(paper.questionIds).toEqual(paper.slots.map((slot) => slot.questionId));
        expect(paper.questionIds.map((questionId) => byId.get(questionId)?.id)).toEqual(
          paper.questionIds
        );
      }
    }
  });
});

describe("os content", () => {
  const subject = getSubject("os")!;
  const bank = getBank("os")!;
  const index = getExamsIndex("os")!;

  it("contains a unique, well-formed question bank covering every chapter", () => {
    expect(bank.questions).toHaveLength(371);
    const ids = new Set(bank.questions.map((q) => q.id));
    expect(ids.size).toBe(bank.questions.length);
    const chapterIds = new Set(subject.chapters.map((c) => c.id));
    for (const q of bank.questions) {
      expect(chapterIds.has(q.chapterId)).toBe(true);
      expect(q.questionText.trim().length).toBeGreaterThan(10);
      expect(q.explanation.trim().length).toBeGreaterThan(0);
      if (q.type === "essay") {
        expect(q.modelAnswer.trim().length).toBeGreaterThan(0);
        const scheme = q.markingScheme.reduce((sum, row) => sum + row.marks, 0);
        expect(scheme).toBe(q.marks);
      } else {
        expect(q.options.length).toBeGreaterThanOrEqual(2);
        expect(q.correctOptionIds.length).toBeGreaterThan(0);
      }
    }
    for (const chapter of subject.chapters) {
      const count = bank.questions.filter((q) => q.chapterId === chapter.id).length;
      expect(count).toBeGreaterThanOrEqual(6);
    }
  });

  it("references existing questions in all eight historical papers, including Final 2025", () => {
    const ids = new Set(bank.questions.map((q) => q.id));
    const historical = index.exams.filter((e) => e.group !== "mock");
    expect(historical).toHaveLength(8);
    expect(historical.map((e) => e.id)).toContain("final-2025");
    for (const exam of historical) {
      expect(exam.questionIds.length).toBeGreaterThan(0);
      for (const qid of exam.questionIds) expect(ids.has(qid)).toBe(true);
    }

    const final2025 = historical.find((exam) => exam.id === "final-2025")!;
    expect(final2025.durationMinutes).toBe(120);
    expect(new Set(final2025.questionIds).size).toBe(45);
    const finalQuestions = bank.questions.filter((q) => final2025.questionIds.includes(q.id));
    expect(finalQuestions).toHaveLength(45);
    expect(finalQuestions.reduce((total, q) => total + q.marks, 0)).toBe(60);
    expect(new Set(finalQuestions.map((q) => q.chapterId))).toEqual(
      new Set(subject.chapters.map((chapter) => chapter.id))
    );
  });

  it("defines the final mock template with five seeded mocks", () => {
    const final = index.mockTemplates.find((t) => t.id === "final")!;
    expect(index.mockTemplates).toEqual([final]);
    expect(final.durationMinutes).toBe(120);
    expect(final.slots).toHaveLength(8);
    const mocks = index.exams.filter((e) => e.group === "mock");
    expect(mocks).toHaveLength(5);
    for (const mock of mocks) {
      const paper = generateMockPaper(final, bank.questions, { kind: "full" }, mock.seed!);
      expect(paper.missingSlots).toBe(0);
      expect(paper.questionIds).toHaveLength(46);
      const byId = new Map(bank.questions.map((q) => [q.id, q]));
      const picked = paper.questionIds.map((id) => byId.get(id)!);
      expect(picked.filter((q) => q.type === "true_false")).toHaveLength(20);
      expect(picked.filter((q) => q.type === "mcq")).toHaveLength(20);
      expect(picked.filter((q) => q.type === "essay")).toHaveLength(6);
      expect(idsResolvable(paper.questionIds, bank.questions)).toBe(true);
    }
  });

  it("publishes OS materials with valid categories and files", () => {
    const materials = getMaterialsIndex("os")!;
    const categoryIds = new Set(materials.categories.map((c) => c.id));
    expect(materials.materials).toHaveLength(28);
    const final2025 = materials.materials.find((material) => material.id === "final-2025");
    expect(final2025?.sourceFile).toBe("exams/final/OS Final 2025.pdf");
    expect(final2025?.pageCount).toBe(7);
    for (const m of materials.materials) {
      expect(categoryIds.has(m.category)).toBe(true);
      if (m.kind === "text") {
        expect((m.text ?? "").length).toBeGreaterThan(0);
      } else {
        expect(m.url).toMatch(/^\/content\/os\//);
      }
    }
    for (const lec of materials.materials.filter((m) => m.category === "lecture")) {
      expect(lec.instructor).toMatch(/Khaled/i);
    }
  });

  it("publishes one study guide per OS chapter as PDF", () => {
    const guides = getGuidesIndex("os")!.guides;
    expect(guides).toHaveLength(7);
    const chapterIds = new Set(subject.chapters.map((c) => c.id));
    for (const g of guides) {
      expect(chapterIds.has(g.chapterId)).toBe(true);
      expect(g.pdfUrl).toMatch(/^\/content\/os\/study-guides\/.+\.pdf$/);
      expect(g.pageCount).toBeGreaterThan(0);
    }
  });
});
