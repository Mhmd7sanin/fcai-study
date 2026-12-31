import type { MockTemplate, Question, Subject } from "./types";
import type { ExamSession } from "./records";
import { hashSeed, mulberry32 } from "./seed";

export type ScopeKind = "full" | "chapter" | "lecture";
export interface Scope {
  kind: ScopeKind;
  id?: string;
}

export interface MockSlotResult {
  label: string;
  topics: string[];
  questionId: string | null;
  /** True when the slot was filled from a relaxed eligibility tier. */
  fallback: boolean;
}

export interface MockPaper {
  templateId: string;
  seed: number;
  slots: MockSlotResult[];
  questionIds: string[];
  totalMarks: number;
  missingSlots: number;
}

export function scopeLabel(subject: Subject, scope: Scope): string {
  if (scope.kind === "full" || !scope.id) return "Full subject";
  if (scope.kind === "chapter") {
    const ch = subject.chapters.find((c) => c.id === scope.id);
    return ch ? `Chapter ${ch.number} — ${ch.title}` : scope.id;
  }
  const lec = subject.lectures.find((l) => l.id === scope.id);
  return lec ? lec.title : scope.id;
}

export function poolForScope(questions: Question[], scope: Scope): Question[] {
  if (scope.kind === "chapter" && scope.id) {
    return questions.filter((q) => q.chapterId === scope.id);
  }
  if (scope.kind === "lecture" && scope.id) {
    return questions.filter((q) => q.lectureId === scope.id);
  }
  return [...questions];
}

function overlaps(a: string[], b: string[]): boolean {
  return a.some((t) => b.includes(t));
}

/**
 * Pick questions per template slot: one long-form essay per essay slot, or
 * `count` True/False / MCQ questions per objective slot. Essay tiers:
 * (1) essay ≥5 marks on a matching topic, (2) essay on a matching topic,
 * (3) any question on a matching topic, (4) any essay ≥5 marks, (5) anything left.
 * Fully deterministic for a given seed + template + scope + question bank version.
 */
export function generateMockPaper(
  template: MockTemplate,
  questions: Question[],
  scope: Scope,
  seed: number
): MockPaper {
  const pool = poolForScope(questions, scope);
  const rnd = mulberry32(hashSeed(`${seed}|${template.id}|${scope.kind}|${scope.id ?? "*"}`));
  const used = new Set<string>();
  const slots: MockSlotResult[] = [];

  for (const slot of template.slots) {
    const free = pool.filter((q) => !used.has(q.id));
    // Objective sections (True/False, MCQ/complete): draw `count` questions of
    // the slot's kind, shuffled deterministically by seeded random keys. In a
    // narrow scope (chapter/lecture) the section may come back short; it only
    // counts as missing when nothing of that kind is available at all.
    if (slot.kind === "mcq" || slot.kind === "true_false") {
      const want = slot.count ?? 1;
      const shuffled = free
        .filter((q) => q.type === slot.kind && overlaps(q.topics, slot.topics))
        .sort((a, b) => a.id.localeCompare(b.id))
        .map((q) => ({ q, k: rnd() }))
        .sort((a, b) => a.k - b.k || a.q.id.localeCompare(b.q.id))
        .map((x) => x.q)
        .slice(0, want);
      if (shuffled.length === 0) {
        slots.push({ label: slot.label, topics: slot.topics, questionId: null, fallback: true });
      } else {
        for (const q of shuffled) {
          used.add(q.id);
          slots.push({ label: slot.label, topics: slot.topics, questionId: q.id, fallback: false });
        }
      }
      continue;
    }
    const tiers: Question[][] = [
      free.filter((q) => q.type === "essay" && q.marks >= 5 && overlaps(q.topics, slot.topics)),
      free.filter((q) => q.type === "essay" && overlaps(q.topics, slot.topics)),
      free.filter((q) => overlaps(q.topics, slot.topics)),
      free.filter((q) => q.type === "essay" && q.marks >= 5),
      [...free].sort((a, b) => b.marks - a.marks || a.id.localeCompare(b.id)),
    ];
    let picked: Question | null = null;
    let tierUsed = -1;
    for (let t = 0; t < tiers.length; t++) {
      if (tiers[t].length > 0) {
        picked = tiers[t][Math.floor(rnd() * tiers[t].length)];
        tierUsed = t;
        break;
      }
    }
    if (picked) {
      used.add(picked.id);
      slots.push({
        label: slot.label,
        topics: slot.topics,
        questionId: picked.id,
        fallback: tierUsed > 0,
      });
    } else {
      slots.push({ label: slot.label, topics: slot.topics, questionId: null, fallback: true });
    }
  }

  const questionIds = slots
    .map((s) => s.questionId)
    .filter((id): id is string => Boolean(id));
  const byId = new Map(pool.map((q) => [q.id, q]));
  const totalMarks = questionIds.reduce((sum, id) => sum + (byId.get(id)?.marks ?? 0), 0);
  return {
    templateId: template.id,
    seed,
    slots,
    questionIds,
    totalMarks,
    missingSlots: slots.filter((s) => !s.questionId).length,
  };
}

/** Scope used for a session created from a mock paper. */
export function scopeForPaper(subject: Subject, scope: Scope): string {
  return scopeLabel(subject, scope);
}

/** True when every id exists in the current bank. */
export function idsResolvable(ids: string[], questions: Question[]): boolean {
  const known = new Set(questions.map((q) => q.id));
  return ids.length > 0 && ids.every((id) => known.has(id));
}

/** Find the active (not completed) session for an exam/mode/scope, newest first. */
export function pickActiveSession(
  sessions: ExamSession[],
  match: Partial<Pick<ExamSession, "examId" | "mode" | "title">> & { seed?: number }
): ExamSession | undefined {
  return sessions
    .filter((s) => s.status !== "completed")
    .filter((s) => (match.examId ? s.examId === match.examId : true))
    .filter((s) => (match.mode ? s.mode === match.mode : true))
    .filter((s) => (match.seed != null ? s.seed === match.seed : true))
    .sort((a, b) => b.updatedAt - a.updatedAt)[0];
}
