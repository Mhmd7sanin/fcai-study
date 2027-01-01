import { db } from "./db";
import type {
  ExamSession,
  GeneratedExamRecord,
  ResultRecord,
  SavedQuestionRecord,
  SessionMode,
} from "./records";
import type { Question } from "./types";
import { getBank } from "./content";
import { completeSession } from "./session-result";
import { statusFor, type SelfAssessment } from "./grade";
import { pickActiveSession } from "./mocks";
import { clearAllStudySeconds } from "./study-time";

export function questionsByIds(subjectId: string, ids: string[]): Question[] {
  const map = new Map((getBank(subjectId)?.questions ?? []).map((q) => [q.id, q]));
  return ids.map((id) => map.get(id)).filter((q): q is Question => Boolean(q));
}

export async function persistSession(s: ExamSession): Promise<ExamSession> {
  const stamped = { ...s, updatedAt: Date.now() };
  await db.sessions.put(stamped);
  return stamped;
}

export async function discardSession(id: string): Promise<void> {
  await db.sessions.delete(id);
}

export async function findActiveSession(
  subjectId: string,
  match: { examId?: string; mode?: SessionMode; seed?: number }
): Promise<ExamSession | undefined> {
  const all = await db.sessions.where("subjectId").equals(subjectId).toArray();
  return pickActiveSession(all, match);
}

/**
 * Grade and store a completed attempt: immutable result snapshot + per-question
 * study progress, all in one transaction.
 */
export async function submitSession(
  sessionId: string,
  opts: { auto?: boolean; now?: number } = {}
): Promise<ResultRecord> {
  const stored = await db.sessions.get(sessionId);
  if (!stored) throw new Error(`Session not found: ${sessionId}`);
  if (stored.status === "completed" && stored.resultId) {
    const existing = await db.results.get(stored.resultId);
    if (existing) return existing;
  }
  const questions = questionsByIds(stored.subjectId, stored.questionIds);
  const { session: done, result } = completeSession(stored, questions, {
    autoSubmitted: opts.auto,
    now: opts.now,
  });
  await db.transaction("rw", db.sessions, db.results, db.progress, async () => {
    await db.sessions.put(done);
    await db.results.put(result);
    for (const q of result.questions) {
      const ans = result.answers[q.id];
      if (!ans) continue;
      const st = statusFor(q, ans);
      const cur = await db.progress.get(q.id);
      await db.progress.put({
        questionId: q.id,
        subjectId: stored.subjectId,
        attempts: (cur?.attempts ?? 0) + 1,
        correct: (cur?.correct ?? 0) + (st === "correct" ? 1 : 0),
        lastStatus: st,
        lastPracticedAt: result.completedAt,
      });
    }
  });
  return result;
}

/** Record or change an essay self-assessment on a completed result. */
export async function updateEssayAssessment(
  resultId: string,
  questionId: string,
  assessment: SelfAssessment
): Promise<ResultRecord | null> {
  const res = await db.results.get(resultId);
  const ans = res?.answers[questionId];
  if (!res || !ans) return null;
  const updated: ResultRecord = {
    ...res,
    answers: { ...res.answers, [questionId]: { ...ans, selfAssessment: assessment } },
  };
  await db.results.put(updated);
  return updated;
}

export async function toggleSavedQuestion(
  subjectId: string,
  questionId: string
): Promise<boolean> {
  const existing = await db.savedQuestions.get(questionId);
  if (existing) {
    await db.savedQuestions.delete(questionId);
    return false;
  }
  const rec: SavedQuestionRecord = { questionId, subjectId, savedAt: Date.now() };
  await db.savedQuestions.put(rec);
  return true;
}

export async function saveGeneratedExam(record: GeneratedExamRecord): Promise<void> {
  await db.generatedExams.put(record);
}

export async function deleteGeneratedExam(id: string): Promise<void> {
  await db.generatedExams.delete(id);
}

export async function getSetting(key: string): Promise<string | undefined> {
  return (await db.settings.get(key))?.value;
}

export async function setSetting(key: string, value: string): Promise<void> {
  await db.settings.put({ key, value });
}

export async function clearAllData(): Promise<void> {
  clearAllStudySeconds();
  await db.transaction(
    "rw",
    [db.sessions, db.results, db.generatedExams, db.savedQuestions, db.progress, db.settings],
    async () => {
      await Promise.all([
        db.sessions.clear(),
        db.results.clear(),
        db.generatedExams.clear(),
        db.savedQuestions.clear(),
        db.progress.clear(),
        db.settings.clear(),
      ]);
    }
  );
}
