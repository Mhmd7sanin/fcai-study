"use client";

import { useEffect, useMemo, useState } from "react";
import {
  AlertTriangle,
  CheckCircle2,
  ExternalLink,
  Loader2,
  MessageSquareWarning,
  Send,
} from "lucide-react";
import { Dialog } from "@/components/ui/dialog";
import { Button } from "@/components/ui/button";
import {
  BUG_ISSUE_TYPES,
  ISSUE_TYPES,
  VISUALIZER_CONTENT_TYPE,
  VISUALIZER_ISSUE_TYPES,
  WRONG_ANSWER_TYPE,
  buildReport,
  submitReportDirect,
  type ReportTarget,
} from "@/lib/report-issue";

const inputClass =
  "w-full rounded-lg border border-rule-strong bg-surface px-3 py-2 text-[13.5px] text-ink shadow-sm transition-shadow placeholder:text-muted-foreground/70 focus:border-navy focus:outline-none focus:ring-3 focus:ring-navy/15";

export function ReportIssueDialog({
  open,
  onClose,
  target,
}: {
  open: boolean;
  onClose: () => void;
  target: ReportTarget | null;
}) {
  const [issueType, setIssueType] = useState<string>(ISSUE_TYPES[0]);
  const [description, setDescription] = useState("");
  const [expectedAnswer, setExpectedAnswer] = useState("");
  const [steps, setSteps] = useState("");
  const [email, setEmail] = useState("");
  const [status, setStatus] = useState<"idle" | "sending" | "sent">("idle");
  const [prefillUrl, setPrefillUrl] = useState("");
  const [error, setError] = useState("");

  const viz = target?.visualizer;
  const isVisualizer = Boolean(viz);
  // Visualizer reports are differentiated: only visualizer-related types.
  const issueTypeOptions: readonly string[] = isVisualizer
    ? [...VISUALIZER_ISSUE_TYPES]
    : [...ISSUE_TYPES];

  // Reset the form every time the dialog opens.
  useEffect(() => {
    if (open) {
      setIssueType(isVisualizer ? VISUALIZER_ISSUE_TYPES[0] : ISSUE_TYPES[0]);
      setDescription("");
      setExpectedAnswer("");
      setSteps("");
      setEmail("");
      setStatus("idle");
      setError("");
      setPrefillUrl("");
    }
  }, [open, target]);

  const q = target?.question;
  const showExpected = issueType === WRONG_ANSWER_TYPE || issueType === VISUALIZER_CONTENT_TYPE;
  const showSteps = BUG_ISSUE_TYPES.has(issueType);
  const canSubmit = description.trim().length >= 10 && status !== "sending";

  const contextChips = useMemo(() => {
    if (!target) return [] as string[];
    const chips = [target.subjectName ?? target.subjectId];
    if (q) {
      chips.push(q.id);
      chips.push(`${q.chapterId}${q.sectionId ? ` §${q.sectionId}` : ""}`);
      const examRef = (q.source as { examRef?: string } | undefined)?.examRef;
      if (examRef) chips.push(examRef);
    }
    if (viz) {
      chips.push(viz.id);
      if (viz.chapterId) chips.push(viz.chapterId);
      if (viz.stepIndex != null) {
        chips.push(
          `step ${viz.stepIndex + 1}${viz.stepCount ? `/${viz.stepCount}` : ""}` +
            (viz.stepKind ? ` · ${viz.stepKind}` : ""),
        );
      }
    }
    return chips;
  }, [target, q, viz]);

  function handleSubmit() {
    if (!target || description.trim().length < 10) {
      setError("Please describe the issue in at least 10 characters.");
      return;
    }
    setError("");
    setStatus("sending");
    const built = buildReport(target, { issueType, description, expectedAnswer, steps, contactEmail: email });
    setPrefillUrl(built.prefillUrl);
    try {
      submitReportDirect(built.form, built.fields);
    } catch {
      // Cross-origin iframe POST cannot throw meaningfully; the fallback link remains.
    }
    // The formResponse endpoint is cross-origin so success is optimistic.
    window.setTimeout(() => setStatus("sent"), 900);
  }

  return (
    <Dialog
      open={open}
      onClose={onClose}
      title="Report an issue"
      description={
        isVisualizer
          ? "Found a wrong step, confusing explanation, playback bug or layout issue in this visualizer? The visualizer and current step are attached automatically."
          : "Found a wrong answer, typo, broken link or bug? The question details are attached automatically."
      }
      size="md"
    >
      {status === "sent" ? (
        <div className="px-5 py-6 text-center sm:px-6">
          <span className="mx-auto flex h-12 w-12 items-center justify-center rounded-full bg-moss-wash text-moss">
            <CheckCircle2 className="h-6 w-6" aria-hidden="true" />
          </span>
          <h3 className="mt-3 text-base font-bold text-ink">Report sent — thank you</h3>
          <p className="mx-auto mt-1.5 max-w-sm text-[13px] leading-relaxed text-ink-soft">
            Your report was submitted directly to the content team with the attached context.
            We review reports before each content update.
          </p>
          <div className="mt-5 flex flex-col items-center justify-center gap-2.5">
            <Button onClick={onClose} className="w-full sm:w-auto">
              Done
            </Button>
            <a
              href={prefillUrl}
              target="_blank"
              rel="noopener noreferrer"
              className="inline-flex items-center gap-1 text-[11.5px] font-medium text-muted-foreground underline-offset-2 transition-colors hover:text-navy hover:underline"
            >
              <ExternalLink className="h-3 w-3" aria-hidden="true" />
              Didn&apos;t go through? Open the pre-filled form
            </a>
          </div>
        </div>
      ) : (
        <div className="space-y-4 px-5 py-5 sm:px-6">
          {contextChips.length > 0 && (
            <div className="rounded-lg border border-navy/20 bg-navy-wash/60 px-3 py-2.5">
              <p className="flex items-center gap-1.5 text-[10px] font-bold uppercase tracking-[0.12em] text-navy">
                <MessageSquareWarning className="h-3.5 w-3.5" aria-hidden="true" />
                Attached automatically
              </p>
              <div className="mt-1.5 flex flex-wrap gap-1.5">
                {contextChips.map((chip) => (
                  <span
                    key={chip}
                    className="rounded-md border border-navy/20 bg-surface px-1.5 py-0.5 font-mono text-[10.5px] font-semibold text-navy"
                  >
                    {chip}
                  </span>
                ))}
              </div>
              {q && (
                <p className="mt-1.5 line-clamp-2 text-[11.5px] leading-snug text-ink-soft">
                  {q.questionText.replace(/[*_#`]/g, "").slice(0, 220)}
                </p>
              )}
              {viz?.stepTitle && (
                <p className="mt-1.5 line-clamp-2 text-[11.5px] leading-snug text-ink-soft">
                  At step: {viz.stepTitle}
                </p>
              )}
            </div>
          )}

          <div>
            <label htmlFor="report-type" className="mb-1.5 block text-[12.5px] font-semibold text-ink">
              Issue type
            </label>
            <select
              id="report-type"
              value={issueType}
              onChange={(e) => setIssueType(e.target.value)}
              className={inputClass}
            >
              {issueTypeOptions.map((t) => (
                <option key={t} value={t}>
                  {t}
                </option>
              ))}
            </select>
          </div>

          <div>
            <label htmlFor="report-description" className="mb-1.5 block text-[12.5px] font-semibold text-ink">
              Describe the issue <span className="text-rust">*</span>
            </label>
            <textarea
              id="report-description"
              value={description}
              onChange={(e) => setDescription(e.target.value)}
              rows={4}
              placeholder={
                isVisualizer
                  ? "What is wrong? e.g. at the current step the explanation or diagram state does not match the lecture, playback controls misbehave…"
                  : "What is wrong? For example: the marked answer contradicts the explanation, a formula is missing, a link is broken…"
              }
              className={inputClass}
            />
            <p className="mt-1 text-[11px] text-muted-foreground">
              {description.trim().length < 10
                ? `${Math.max(0, 10 - description.trim().length)} more characters needed`
                : "Thank you — enough detail to investigate."}
            </p>
          </div>

          {showExpected && (
            <div>
              <label htmlFor="report-expected" className="mb-1.5 block text-[12.5px] font-semibold text-ink">
                {isVisualizer ? "Expected correct step / result" : "Expected correct answer / result"}
              </label>
              <textarea
                id="report-expected"
                value={expectedAnswer}
                onChange={(e) => setExpectedAnswer(e.target.value)}
                rows={2}
                placeholder={
                  isVisualizer
                    ? "What should this step show or say instead, and why?"
                    : "Which option/value do you believe is correct, and why?"
                }
                className={inputClass}
              />
            </div>
          )}

          {showSteps && (
            <div>
              <label htmlFor="report-steps" className="mb-1.5 block text-[12.5px] font-semibold text-ink">
                Steps to reproduce
              </label>
              <textarea
                id="report-steps"
                value={steps}
                onChange={(e) => setSteps(e.target.value)}
                rows={2}
                placeholder="e.g. Open OS → Practice → Chapter 8 → question 6 → click Check answer"
                className={inputClass}
              />
            </div>
          )}

          <div>
            <label htmlFor="report-email" className="mb-1.5 block text-[12.5px] font-semibold text-ink">
              Contact email <span className="font-normal text-muted-foreground">(optional)</span>
            </label>
            <input
              id="report-email"
              type="email"
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              placeholder="you@example.com — only if you want a reply"
              className={inputClass}
            />
          </div>

          {error && (
            <p role="alert" className="flex items-center gap-1.5 text-[12.5px] font-medium text-rust">
              <AlertTriangle className="h-4 w-4" aria-hidden="true" />
              {error}
            </p>
          )}

          <div className="flex flex-col-reverse gap-2 border-t border-rule pt-4 sm:flex-row sm:justify-end">
            <Button variant="secondary" onClick={onClose} disabled={status === "sending"}>
              Cancel
            </Button>
            <Button onClick={handleSubmit} disabled={!canSubmit} className="gap-1.5">
              {status === "sending" ? (
                <Loader2 className="h-4 w-4 animate-spin" aria-hidden="true" />
              ) : (
                <Send className="h-3.5 w-3.5" aria-hidden="true" />
              )}
              {status === "sending" ? "Sending…" : "Submit report"}
            </Button>
          </div>
        </div>
      )}
    </Dialog>
  );
}
