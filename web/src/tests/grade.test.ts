import { describe, expect, it } from "vitest";
import {
  marksObtained,
  objectiveCorrect,
  statusFor,
  summarize,
  timingStats,
} from "@/lib/grade";
import type { EssayQuestion, McqQuestion, MsqQuestion } from "@/lib/types";

const base = {
  subjectId: "coa",
  chapterId: "ch1",
  topics: ["concepts"],
  difficulty: "easy" as const,
  questionText: "Question?",
  explanation: "Because.",
  source: { type: "textbook" },
  concepts: [],
  status: "verified",
  createdAt: "2026-01-01T00:00:00Z",
  updatedAt: "2026-01-01T00:00:00Z",
};

function mcq(id: string, marks = 1): McqQuestion {
  return {
    ...base,
    id,
    type: "mcq",
    marks,
    options: [
      { id: "a", text: "A" },
      { id: "b", text: "B" },
    ],
    correctOptionIds: ["a"],
  };
}

function msq(id: string, marks = 2): MsqQuestion {
  return {
    ...base,
    id,
    type: "msq",
    marks,
    options: [
      { id: "a", text: "A" },
      { id: "b", text: "B" },
      { id: "c", text: "C" },
    ],
    correctOptionIds: ["a", "c"],
    optionExplanations: { a: "Yes", b: "No", c: "Yes" },
  };
}

function essay(id: string, marks = 10): EssayQuestion {
  return {
    ...base,
    id,
    type: "essay",
    marks,
    modelAnswer: "Model",
    markingScheme: [{ criterion: "All", marks }],
    commonMistakes: [],
  };
}

describe("objective grading", () => {
  it("checks exact set equality for single and multi-select", () => {
    expect(objectiveCorrect(mcq("q"), ["a"])).toBe(true);
    expect(objectiveCorrect(mcq("q"), ["b"])).toBe(false);
    expect(objectiveCorrect(mcq("q"), [])).toBe(false);
    expect(objectiveCorrect(msq("q"), ["c", "a"])).toBe(true);
    expect(objectiveCorrect(msq("q"), ["a"])).toBe(false);
    expect(objectiveCorrect(msq("q"), ["a", "b", "c"])).toBe(false);
  });

  it("derives answer status and marks", () => {
    const m = mcq("q1");
    const e = essay("q2", 10);
    expect(statusFor(m, { selectedOptionIds: [] })).toBe("unanswered");
    expect(statusFor(m, { selectedOptionIds: ["a"] })).toBe("correct");
    expect(statusFor(m, { selectedOptionIds: ["b"] })).toBe("incorrect");
    expect(marksObtained(m, { selectedOptionIds: ["a"] })).toBe(1);
    expect(marksObtained(m, { selectedOptionIds: ["b"] })).toBe(0);

    expect(statusFor(e, { selectedOptionIds: [] })).toBe("unanswered");
    expect(statusFor(e, { selectedOptionIds: [], essayText: "   " })).toBe("unanswered");
    expect(statusFor(e, { selectedOptionIds: [], essayText: "attempt" })).toBe("pending");
    expect(statusFor(e, { selectedOptionIds: [], essayText: "x", selfAssessment: "correct" })).toBe("correct");
    expect(statusFor(e, { selectedOptionIds: [], selfAssessment: "partial" })).toBe("partial");
    expect(statusFor(e, { selectedOptionIds: [], essayText: "x", selfAssessment: "incorrect" })).toBe("incorrect");

    expect(marksObtained(e, { selectedOptionIds: [], essayText: "x" })).toBe(0);
    expect(marksObtained(e, { selectedOptionIds: [], selfAssessment: "correct" })).toBe(10);
    expect(marksObtained(e, { selectedOptionIds: [], selfAssessment: "partial" })).toBe(5);
    expect(marksObtained(e, { selectedOptionIds: [], selfAssessment: "incorrect" })).toBe(0);
    expect(marksObtained(essay("odd", 5), { selectedOptionIds: [], selfAssessment: "partial" })).toBe(2.5);
  });
});

describe("summarize", () => {
  it("aggregates counts, marks and percent", () => {
    const questions = [mcq("q1", 1), msq("q2", 2), essay("q3", 10), essay("q4", 10)];
    const answers = {
      q1: { selectedOptionIds: ["a"] },
      q2: { selectedOptionIds: ["a"] },
      q3: { selectedOptionIds: [], essayText: "attempt", selfAssessment: "partial" as const },
      q4: { selectedOptionIds: [], essayText: "" },
    };
    const s = summarize(questions, answers);
    expect(s.total).toBe(4);
    expect(s.correct).toBe(1);
    expect(s.incorrect).toBe(1);
    expect(s.partial).toBe(1);
    expect(s.unanswered).toBe(1);
    expect(s.pending).toBe(0);
    expect(s.totalMarks).toBe(23);
    expect(s.marksObtained).toBe(6);
    expect(s.percent).toBe(26.1);
  });

  it("reports pending essays and handles an empty set", () => {
    const s = summarize([essay("q1", 10)], {
      q1: { selectedOptionIds: [], essayText: "written" },
    });
    expect(s.pending).toBe(1);
    expect(s.marksObtained).toBe(0);
    expect(s.percent).toBe(0);
    expect(summarize([], {}).percent).toBe(0);
  });
});

describe("timingStats", () => {
  it("computes total, average, fastest and slowest rows", () => {
    const questions = [mcq("q1"), mcq("q2"), mcq("q3")];
    const stats = timingStats(questions, {
      q1: { timeSpentMs: 1000 },
      q2: { timeSpentMs: 5000 },
      q3: { timeSpentMs: 3000 },
    });
    expect(stats.totalAnsweringMs).toBe(9000);
    expect(stats.averageMs).toBe(3000);
    expect(stats.fastest?.questionId).toBe("q1");
    expect(stats.fastest?.index).toBe(0);
    expect(stats.slowest?.questionId).toBe("q2");
    expect(stats.rows).toHaveLength(3);
    expect(timingStats([], {}).averageMs).toBe(0);
  });
});
