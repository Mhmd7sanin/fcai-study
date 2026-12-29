import { describe, expect, it } from "vitest";
import { getBank, getExamsIndex, getSubject } from "@/lib/content";
import {
  generateMockPaper,
  idsResolvable,
  pickActiveSession,
  poolForScope,
  scopeLabel,
} from "@/lib/mocks";
import { createSession } from "@/lib/session";

const subject = getSubject("coa")!;
const index = getExamsIndex("coa")!;
const questions = getBank("coa")!.questions;
const finalTemplate = index.mockTemplates.find((t) => t.id === "final")!;
const midtermTemplate = index.mockTemplates.find((t) => t.id === "midterm")!;

describe("generateMockPaper", () => {
  it("is deterministic for the same seed, template and scope", () => {
    const a = generateMockPaper(finalTemplate, questions, { kind: "full" }, 1001);
    const b = generateMockPaper(finalTemplate, questions, { kind: "full" }, 1001);
    expect(a.questionIds).toEqual(b.questionIds);
    expect(a.slots.map((s) => s.questionId)).toEqual(b.slots.map((s) => s.questionId));
    expect(a.questionIds).toHaveLength(finalTemplate.slots.length);
    expect(new Set(a.questionIds).size).toBe(a.questionIds.length);
    expect(a.missingSlots).toBe(0);
    expect(idsResolvable(a.questionIds, questions)).toBe(true);
  });

  it("changes the paper when the seed changes", () => {
    const a = generateMockPaper(finalTemplate, questions, { kind: "full" }, 1001);
    const b = generateMockPaper(finalTemplate, questions, { kind: "full" }, 2002);
    expect(a.questionIds.join("|")).not.toBe(b.questionIds.join("|"));
  });

  it("reproduces the seeded predefined mocks", () => {
    const mock = index.exams.find((e) => e.id === "mock-001")!;
    const paper = generateMockPaper(finalTemplate, questions, { kind: "full" }, mock.seed!);
    expect(paper.questionIds.length).toBe(6);
    const mid = generateMockPaper(midtermTemplate, questions, { kind: "full" }, 500);
    expect(mid.questionIds.length).toBe(4);
    expect(mid.missingSlots).toBe(0);
  });

  it("restricts chapter and lecture scopes to their pool", () => {
    const ch1 = generateMockPaper(midtermTemplate, questions, { kind: "chapter", id: "ch1" }, 77);
    expect(ch1.questionIds.length).toBeGreaterThan(0);
    for (const id of ch1.questionIds) {
      expect(questions.find((q) => q.id === id)?.chapterId).toBe("ch1");
    }
    const lec = poolForScope(questions, { kind: "lecture", id: "lec-07" });
    expect(lec.length).toBeGreaterThan(0);
    expect(lec.every((q) => q.lectureId === "lec-07")).toBe(true);
    const scoped = generateMockPaper(midtermTemplate, questions, { kind: "lecture", id: "lec-07" }, 9);
    expect(scoped.questionIds.length).toBeLessThanOrEqual(4);
  });

  it("labels scopes from the subject config", () => {
    expect(scopeLabel(subject, { kind: "full" })).toBe("Full subject");
    expect(scopeLabel(subject, { kind: "chapter", id: "ch1" })).toContain("Chapter 1");
    expect(scopeLabel(subject, { kind: "lecture", id: "lec-07" })).toBe(
      subject.lectures.find((l) => l.id === "lec-07")!.title
    );
  });
});

describe("pickActiveSession", () => {
  function session(examId: string, mode: "practice" | "simulation", seed?: number) {
    return createSession({
      subjectId: "coa",
      subjectName: "CAO",
      examId,
      origin: "mock",
      mode,
      examType: "mock",
      title: `T ${examId}`,
      questionIds: ["q"],
      seed,
      now: Date.now(),
    });
  }

  it("matches exam, mode and seed, ignoring completed sessions", () => {
    const a = { ...session("m1", "simulation", 1), updatedAt: 10 };
    const b = { ...session("m1", "simulation", 1), id: "newer", updatedAt: 20 };
    const done = { ...session("m1", "simulation", 1), id: "done", status: "completed" as const, updatedAt: 99 };
    const otherSeed = { ...session("m1", "simulation", 2), id: "seed2", updatedAt: 50 };
    const practice = { ...session("m1", "practice", 1), id: "prac", updatedAt: 60 };
    const picked = pickActiveSession([a, b, done, otherSeed, practice], {
      examId: "m1",
      mode: "simulation",
      seed: 1,
    });
    expect(picked?.id).toBe("newer");
    expect(
      pickActiveSession([a, b], { examId: "m2", mode: "simulation" })
    ).toBeUndefined();
  });
});
