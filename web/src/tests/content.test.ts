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

describe("content registry", () => {
  it("exposes coa as available and os as coming soon", () => {
    const subjects = getSubjects();
    expect(subjects.map((s) => s.id)).toEqual(["coa", "os"]);
    const coa = getSubject("coa")!;
    expect(coa.status).toBe("available");
    expect(coa.courseCode).toBe("CS331");
    expect(coa.chapters.map((c) => c.id)).toEqual(["ch1", "ch2", "ch4", "ch5"]);
    expect(coa.lectures.length).toBeGreaterThan(0);
    expect(coa.examSchedule.examDate).toBeTruthy();
    expect(getSubject("os")?.status).toBe("coming-soon");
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
});
