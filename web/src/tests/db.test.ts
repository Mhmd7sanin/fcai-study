import { beforeEach, describe, expect, it } from "vitest";
import { db } from "@/lib/db";
import {
  clearAllData,
  deleteGeneratedExam,
  discardSession,
  findActiveSession,
  getSetting,
  persistSession,
  saveGeneratedExam,
  setSetting,
  submitSession,
  toggleSavedQuestion,
  updateEssayAssessment,
} from "@/lib/attempts";
import { buildBackup, importBackupText } from "@/lib/backup";
import { createSession, selectOption, setEssayText } from "@/lib/session";
import { getBank } from "@/lib/content";
import { summarize } from "@/lib/grade";
import type { GeneratedExamRecord } from "@/lib/records";
import type { EssayQuestion, McqQuestion } from "@/lib/types";
import {
  loadStudySeconds,
  saveStudySeconds,
  subjectStudyTimeKey,
} from "@/lib/study-time";

const questions = getBank("coa")!.questions;
const essayQuestion = questions.find(
  (q): q is EssayQuestion => q.type === "essay" && q.marks >= 5
)!;
const mcqQuestion = questions.find((q): q is McqQuestion => q.type === "mcq")!;

function sessionFor(questionId: string, now = Date.now()) {
  return createSession({
    subjectId: "coa",
    subjectName: "Computer Architecture and Organization",
    origin: "practice",
    mode: "practice",
    examType: "practice",
    title: "Practice",
    questionIds: [questionId],
    now,
  });
}

beforeEach(async () => {
  await clearAllData();
});

it("erase-all clears both PDF and subject study-time totals", async () => {
  saveStudySeconds("coa:material:textbook", 600);
  saveStudySeconds(subjectStudyTimeKey("coa"), 900);
  window.localStorage.setItem("unrelated", "keep");

  await clearAllData();

  expect(loadStudySeconds("coa:material:textbook")).toBe(0);
  expect(loadStudySeconds(subjectStudyTimeKey("coa"))).toBe(0);
  expect(window.localStorage.getItem("unrelated")).toBe("keep");
});

describe("session persistence", () => {
  it("stores, finds and discards active sessions", async () => {
    const created = createSession({
      subjectId: "coa",
      subjectName: "CAO",
      examId: "midterm-2026-p1",
      origin: "historical",
      mode: "simulation",
      examType: "midterm",
      title: "Midterm 2026 — Part 1",
      questionIds: [mcqQuestion.id],
      durationMinutes: 60,
    });
    const stored = await persistSession(created);
    expect(stored.updatedAt).toBeGreaterThanOrEqual(created.updatedAt);
    expect((await db.sessions.get(created.id))?.title).toBe("Midterm 2026 — Part 1");

    const found = await findActiveSession("coa", {
      examId: "midterm-2026-p1",
      mode: "simulation",
    });
    expect(found?.id).toBe(created.id);
    expect(await findActiveSession("coa", { examId: "other" })).toBeUndefined();

    await discardSession(created.id);
    expect(await db.sessions.get(created.id)).toBeUndefined();
  });
});

describe("submitting an attempt", () => {
  it("snapshots the result, completes the session and updates progress once", async () => {
    const t0 = Date.now();
    const created = sessionFor(mcqQuestion.id, t0);
    const answered = selectOption(created, mcqQuestion, mcqQuestion.correctOptionIds[0], t0 + 1000);
    await persistSession(answered);

    const result = await submitSession(answered.id, { now: t0 + 5000 });
    const sum = summarize(result.questions, result.answers);
    expect(sum.correct).toBe(1);
    expect(sum.total).toBe(1);
    expect(sum.marksObtained).toBe(mcqQuestion.marks);
    expect(result.totalTimeMs).toBe(5000);
    expect(result.answers[mcqQuestion.id].timeSpentMs).toBe(5000);

    const done = await db.sessions.get(answered.id);
    expect(done?.status).toBe("completed");
    expect(done?.resultId).toBe(result.id);
    expect(await db.progress.get(mcqQuestion.id)).toMatchObject({
      attempts: 1,
      correct: 1,
      lastStatus: "correct",
    });

    // Submitting again returns the same snapshot and does not double-count progress.
    const again = await submitSession(answered.id);
    expect(again.id).toBe(result.id);
    expect((await db.progress.get(mcqQuestion.id))?.attempts).toBe(1);
  });

  it("keeps written answers pending until self-assessed", async () => {
    const created = sessionFor(essayQuestion.id);
    const answered = setEssayText(created, essayQuestion.id, "My attempt", Date.now());
    await persistSession(answered);
    const result = await submitSession(answered.id);

    let sum = summarize(result.questions, result.answers);
    expect(sum.pending).toBe(1);
    expect(sum.marksObtained).toBe(0);

    const updated = await updateEssayAssessment(result.id, essayQuestion.id, "partial");
    expect(updated).not.toBeNull();
    sum = summarize(updated!.questions, updated!.answers);
    expect(sum.partial).toBe(1);
    expect(sum.marksObtained).toBe(Math.round(essayQuestion.marks * 5) / 10);
    expect((await db.results.get(result.id))?.answers[essayQuestion.id].selfAssessment).toBe(
      "partial"
    );
  });
});

describe("saved questions, generated papers and settings", () => {
  it("toggles saved questions", async () => {
    expect(await toggleSavedQuestion("coa", mcqQuestion.id)).toBe(true);
    expect((await db.savedQuestions.get(mcqQuestion.id))?.subjectId).toBe("coa");
    expect(await toggleSavedQuestion("coa", mcqQuestion.id)).toBe(false);
    expect(await db.savedQuestions.get(mcqQuestion.id)).toBeUndefined();
  });

  it("stores and deletes generated papers and settings", async () => {
    const rec: GeneratedExamRecord = {
      id: "gen-test",
      subjectId: "coa",
      templateId: "final",
      templateTitle: "Final",
      seed: 42,
      bankVersion: 2,
      scopeKind: "full",
      scopeLabel: "Full subject",
      questionIds: [mcqQuestion.id],
      durationMinutes: 120,
      createdAt: Date.now(),
    };
    await saveGeneratedExam(rec);
    expect((await db.generatedExams.get("gen-test"))?.seed).toBe(42);
    await deleteGeneratedExam("gen-test");
    expect(await db.generatedExams.get("gen-test")).toBeUndefined();

    expect(await getSetting("backup-reminder")).toBeUndefined();
    await setSetting("backup-reminder", "2026-12-29");
    expect(await getSetting("backup-reminder")).toBe("2026-12-29");
  });
});

describe("backup and restore", () => {
  it("exports progress, wipes it and restores it in merge mode", async () => {
    const created = sessionFor(mcqQuestion.id);
    const answered = selectOption(created, mcqQuestion, mcqQuestion.correctOptionIds[0], Date.now());
    await persistSession(answered);
    await submitSession(answered.id);
    await toggleSavedQuestion("coa", mcqQuestion.id);
    await setSetting("theme", "paper");

    const backup = await buildBackup();
    expect(backup.format).toBe("qb-student-backup");
    expect(backup.formatVersion).toBe(1);
    expect(backup.data.results).toHaveLength(1);
    expect(backup.data.sessions).toHaveLength(1);
    expect(backup.data.savedQuestions).toHaveLength(1);

    await clearAllData();
    expect(await db.results.count()).toBe(0);
    expect(await db.sessions.count()).toBe(0);

    const summary = await importBackupText(JSON.stringify(backup), "merge");
    expect(summary).toMatchObject({
      mode: "merge",
      results: 1,
      sessions: 1,
      savedQuestions: 1,
      settings: 1,
    });
    expect(await db.results.count()).toBe(1);
    expect((await db.savedQuestions.get(mcqQuestion.id))?.subjectId).toBe("coa");
    expect(await getSetting("theme")).toBe("paper");
  });

  it("replaces existing data in replace mode", async () => {
    await toggleSavedQuestion("coa", mcqQuestion.id);
    const backup = await buildBackup();
    await toggleSavedQuestion("coa", essayQuestion.id);
    expect(await db.savedQuestions.count()).toBe(2);

    const summary = await importBackupText(JSON.stringify(backup), "replace");
    expect(summary.mode).toBe("replace");
    expect(await db.savedQuestions.count()).toBe(1);
    expect(await db.savedQuestions.get(essayQuestion.id)).toBeUndefined();
  });

  it("rejects malformed or incompatible files", async () => {
    await expect(importBackupText("{not json")).rejects.toThrow(/valid JSON/);
    await expect(importBackupText(JSON.stringify({ hello: "world" }))).rejects.toThrow(
      /not an FCAI Study backup/
    );
    const base = await buildBackup();
    await expect(
      importBackupText(JSON.stringify({ ...base, formatVersion: 99 }))
    ).rejects.toThrow(/newer than this app supports/);
  });
});
