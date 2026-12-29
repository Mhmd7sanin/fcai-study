import { describe, expect, it } from "vitest";
import {
  createSession,
  goToQuestion,
  markChecked,
  selectOption,
  toggleFlag,
} from "@/lib/session";
import {
  activeMs,
  isExpired,
  pauseSession,
  rehydrateSession,
  remainingMs,
  resumeSession,
} from "@/lib/session-clock";
import { completeSession } from "@/lib/session-result";
import type { McqQuestion, MsqQuestion } from "@/lib/types";
import type { CreateSessionInput } from "@/lib/session";

const base = {
  subjectId: "coa",
  chapterId: "ch1",
  topics: ["concepts"],
  difficulty: "easy" as const,
  questionText: "Q?",
  explanation: "Because.",
  source: { type: "textbook" },
  concepts: [],
  status: "verified",
  createdAt: "2026-01-01T00:00:00Z",
  updatedAt: "2026-01-01T00:00:00Z",
};

const mcq1: McqQuestion = {
  ...base,
  id: "q1",
  type: "mcq",
  marks: 1,
  options: [
    { id: "a", text: "A" },
    { id: "b", text: "B" },
  ],
  correctOptionIds: ["b"],
};

const msq2: MsqQuestion = {
  ...base,
  id: "q2",
  type: "msq",
  marks: 2,
  options: [
    { id: "a", text: "A" },
    { id: "b", text: "B" },
    { id: "c", text: "C" },
  ],
  correctOptionIds: ["a", "c"],
  optionExplanations: {},
};

function input(overrides: Partial<CreateSessionInput> = {}): CreateSessionInput {
  return {
    subjectId: "coa",
    subjectName: "Computer Architecture",
    origin: "mock",
    mode: "simulation",
    examType: "mock",
    title: "Mock paper",
    questionIds: ["q1", "q2"],
    durationMinutes: 60,
    now: 0,
    ...overrides,
  };
}

describe("session creation and answering", () => {
  it("sets the deadline only for timed simulations", () => {
    const sim = createSession(input());
    expect(sim.deadlineAt).toBe(60 * 60_000);
    expect(sim.status).toBe("active");
    expect(sim.answers.q1.segmentStartedAt).toBe(0);
    expect(sim.answers.q2.segmentStartedAt).toBeUndefined();

    const practice = createSession(input({ mode: "practice" }));
    expect(practice.deadlineAt).toBeUndefined();
    expect(practice.durationMinutes).toBeUndefined();
  });

  it("selects single choice, toggles multi-select and locks after checking", () => {
    let s = createSession(input());
    s = selectOption(s, mcq1, "a", 1000);
    expect(s.answers.q1.selectedOptionIds).toEqual(["a"]);
    s = selectOption(s, mcq1, "b", 2000);
    expect(s.answers.q1.selectedOptionIds).toEqual(["b"]);

    let m = createSession(input({ questionIds: ["q2"] }));
    m = selectOption(m, msq2, "a", 1000);
    m = selectOption(m, msq2, "c", 2000);
    expect(m.answers.q2.selectedOptionIds).toEqual(["a", "c"]);
    m = selectOption(m, msq2, "a", 3000);
    expect(m.answers.q2.selectedOptionIds).toEqual(["c"]);

    m = markChecked(m, "q2", 4000);
    expect(m.answers.q2.checked).toBe(true);
    const locked = selectOption(m, msq2, "b", 5000);
    expect(locked).toBe(m);
  });

  it("tracks per-question time while navigating", () => {
    let s = createSession(input());
    s = goToQuestion(s, 1, 5000);
    expect(s.currentIndex).toBe(1);
    expect(s.answers.q1.timeSpentMs).toBe(5000);
    expect(s.answers.q1.segmentStartedAt).toBeUndefined();
    expect(s.answers.q2.segmentStartedAt).toBe(5000);

    s = goToQuestion(s, 0, 12000);
    expect(s.answers.q2.timeSpentMs).toBe(7000);
    expect(s.answers.q1.segmentStartedAt).toBe(12000);

    // Out-of-range or same-index jumps are no-ops.
    expect(goToQuestion(s, 0, 13000)).toBe(s);
    expect(goToQuestion(s, 5, 13000)).toBe(s);
  });

  it("toggles review flags", () => {
    let s = createSession(input());
    s = toggleFlag(s, "q1");
    expect(s.flagged.q1).toBe(true);
    s = toggleFlag(s, "q1");
    expect(s.flagged.q1).toBe(false);
  });
});

describe("pause, resume and expiry", () => {
  it("freezes the clock while paused and extends the deadline on resume", () => {
    let s = createSession(input());
    s = goToQuestion(s, 1, 10_000);
    const paused = pauseSession(s, 15_000);
    expect(paused.status).toBe("paused");
    expect(paused.pausedAt).toBe(15_000);
    expect(paused.answers.q2.timeSpentMs).toBe(5000);
    expect(remainingMs(paused, 20_000)).toBe(3_585_000);
    expect(remainingMs(paused, 500_000)).toBe(3_585_000);
    expect(isExpired(paused, 99_999_999)).toBe(false);
    expect(activeMs(paused, 500_000)).toBe(15_000);

    const resumed = resumeSession(paused, 40_000);
    expect(resumed.status).toBe("active");
    expect(resumed.pausedAt).toBeUndefined();
    expect(resumed.totalPausedMs).toBe(25_000);
    expect(resumed.deadlineAt).toBe(3_600_000 + 25_000);
    expect(resumed.answers.q2.segmentStartedAt).toBe(40_000);
    expect(remainingMs(resumed, 40_000)).toBe(3_585_000);
    expect(activeMs(resumed, 40_000)).toBe(15_000);
    expect(isExpired(resumed, 3_624_999)).toBe(false);
    expect(isExpired(resumed, 3_625_000)).toBe(true);
  });

  it("is never expired in practice mode", () => {
    const s = createSession(input({ mode: "practice" }));
    expect(isExpired(s, 10 ** 12)).toBe(false);
    expect(remainingMs(s, 0)).toBeNull();
  });

  it("does not count closed-tab time after rehydration", () => {
    const s = createSession(input());
    const re = rehydrateSession(s, 50_000);
    expect(re.answers.q1.segmentStartedAt).toBe(50_000);
    expect(re.answers.q1.timeSpentMs).toBe(0);
    const paused = pauseSession(s, 10_000);
    expect(rehydrateSession(paused, 50_000)).toBe(paused);
  });
});

describe("completeSession", () => {
  it("builds an immutable snapshot with timing and answers", () => {
    const created = createSession(input());
    let s = selectOption(created, mcq1, "b", 5000);
    s = pauseSession(s, 10_000);
    s = resumeSession(s, 40_000);
    const { session, result } = completeSession(s, [mcq1, msq2], {
      now: 100_000,
      autoSubmitted: true,
    });

    expect(session.status).toBe("completed");
    expect(session.resultId).toBe(result.id);
    expect(result.sessionId).toBe(created.id);
    expect(result.autoSubmitted).toBe(true);
    expect(result.timed).toBe(true);
    expect(result.totalTimeMs).toBe(70_000);
    expect(result.pausedMs).toBe(30_000);
    expect(result.questions.map((q) => q.id)).toEqual(["q1", "q2"]);
    expect(result.answers.q1.selectedOptionIds).toEqual(["b"]);
    expect(result.answers.q1.timeSpentMs).toBe(70_000);
    expect(result.answers.q2.selectedOptionIds).toEqual([]);
  });

  it("caps timed attempts at the paper duration", () => {
    const s = createSession(input({ durationMinutes: 1 }));
    const { result } = completeSession(s, [mcq1, msq2], {
      now: 10 * 60_000,
      autoSubmitted: true,
    });
    expect(result.totalTimeMs).toBe(60_000);
  });
});
