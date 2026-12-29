import { z } from "zod";
import { db } from "./db";
import { clearAllData } from "./attempts";
import type {
  ExamSession,
  GeneratedExamRecord,
  ResultRecord,
  SavedQuestionRecord,
  SettingRecord,
  StudyProgressRecord,
} from "./records";

export const BACKUP_FORMAT = "qb-student-backup";
export const BACKUP_VERSION = 1;

export interface BackupFile {
  format: typeof BACKUP_FORMAT;
  formatVersion: number;
  exportedAt: string;
  app: string;
  data: {
    sessions: ExamSession[];
    results: ResultRecord[];
    generatedExams: GeneratedExamRecord[];
    savedQuestions: SavedQuestionRecord[];
    progress: StudyProgressRecord[];
    settings: SettingRecord[];
  };
}

export async function buildBackup(): Promise<BackupFile> {
  const [sessions, results, generatedExams, savedQuestions, progress, settings] =
    await Promise.all([
      db.sessions.toArray(),
      db.results.toArray(),
      db.generatedExams.toArray(),
      db.savedQuestions.toArray(),
      db.progress.toArray(),
      db.settings.toArray(),
    ]);
  return {
    format: BACKUP_FORMAT,
    formatVersion: BACKUP_VERSION,
    exportedAt: new Date().toISOString(),
    app: "FCAI Study",
    data: { sessions, results, generatedExams, savedQuestions, progress, settings },
  };
}

export function backupFileName(now = new Date()): string {
  return `qb-backup-${now.toISOString().slice(0, 10)}.json`;
}

/** Trigger a browser download of the student's local progress (no app source data). */
export function downloadBackup(file: BackupFile, filename = backupFileName()): void {
  const blob = new Blob([JSON.stringify(file, null, 2)], { type: "application/json" });
  const url = URL.createObjectURL(blob);
  const a = document.createElement("a");
  a.href = url;
  a.download = filename;
  document.body.appendChild(a);
  a.click();
  a.remove();
  URL.revokeObjectURL(url);
}

const questionSchema = z
  .object({
    id: z.string().min(1),
    type: z.enum(["mcq", "msq", "true_false", "essay"]),
    marks: z.number(),
  })
  .passthrough();

const backupSchema = z.object({
  format: z.literal(BACKUP_FORMAT),
  formatVersion: z.number().int().min(1),
  exportedAt: z.string().optional(),
  app: z.string().optional(),
  data: z.object({
    sessions: z.array(
      z
        .object({
          id: z.string().min(1),
          subjectId: z.string().min(1),
          questionIds: z.array(z.string()),
          answers: z.record(z.string(), z.unknown()),
          mode: z.enum(["practice", "simulation"]),
        })
        .passthrough()
    ),
    results: z.array(
      z
        .object({
          id: z.string().min(1),
          subjectId: z.string().min(1),
          title: z.string(),
          questions: z.array(questionSchema),
          answers: z.record(z.string(), z.unknown()),
        })
        .passthrough()
    ),
    generatedExams: z.array(
      z
        .object({
          id: z.string().min(1),
          subjectId: z.string().min(1),
          seed: z.number(),
          questionIds: z.array(z.string()),
        })
        .passthrough()
    ),
    savedQuestions: z.array(
      z.object({ questionId: z.string().min(1), subjectId: z.string().min(1) }).passthrough()
    ),
    progress: z.array(z.object({ questionId: z.string().min(1) }).passthrough()),
    settings: z.array(z.object({ key: z.string().min(1), value: z.string() }).passthrough()),
  }),
});

export interface ImportSummary {
  mode: "merge" | "replace";
  sessions: number;
  results: number;
  generatedExams: number;
  savedQuestions: number;
  progress: number;
  settings: number;
}

export async function importBackupText(
  text: string,
  mode: "merge" | "replace" = "merge"
): Promise<ImportSummary> {
  let raw: unknown;
  try {
    raw = JSON.parse(text);
  } catch {
    throw new Error("That file is not valid JSON.");
  }
  const parsed = backupSchema.safeParse(raw);
  if (!parsed.success) {
    throw new Error("This file is not an FCAI Study backup (format check failed).");
  }
  if (parsed.data.formatVersion > BACKUP_VERSION) {
    throw new Error(
      `This backup uses format version ${parsed.data.formatVersion}, which is newer than this app supports.`
    );
  }
  const d = parsed.data.data;
  const sessions = d.sessions as unknown as ExamSession[];
  const results = d.results as unknown as ResultRecord[];
  const generatedExams = d.generatedExams as unknown as GeneratedExamRecord[];
  const savedQuestions = d.savedQuestions as unknown as SavedQuestionRecord[];
  const progress = d.progress as unknown as StudyProgressRecord[];
  const settings = d.settings as unknown as SettingRecord[];

  if (mode === "replace") await clearAllData();
  await db.transaction(
    "rw",
    [db.sessions, db.results, db.generatedExams, db.savedQuestions, db.progress, db.settings],
    async () => {
      await db.sessions.bulkPut(sessions);
      await db.results.bulkPut(results);
      await db.generatedExams.bulkPut(generatedExams);
      await db.savedQuestions.bulkPut(savedQuestions);
      await db.progress.bulkPut(progress);
      await db.settings.bulkPut(settings);
    }
  );
  return {
    mode,
    sessions: sessions.length,
    results: results.length,
    generatedExams: generatedExams.length,
    savedQuestions: savedQuestions.length,
    progress: progress.length,
    settings: settings.length,
  };
}
