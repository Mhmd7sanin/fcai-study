"use client";

import { useRef, useState } from "react";
import { Archive, Download, Trash2, Upload } from "lucide-react";
import { Button } from "@/components/ui/button";
import { Dialog } from "@/components/ui/dialog";
import { buildBackup, downloadBackup, importBackupText } from "@/lib/backup";
import { clearAllData } from "@/lib/attempts";
import { cn } from "@/lib/utils";

type Status = { tone: "ok" | "error"; text: string } | null;

export function BackupDialog({
  className,
  label = "Backup & restore",
}: {
  className?: string;
  label?: string;
}) {
  const [open, setOpen] = useState(false);
  const [mode, setMode] = useState<"merge" | "replace">("merge");
  const [status, setStatus] = useState<Status>(null);
  const [busy, setBusy] = useState(false);
  const [confirmClear, setConfirmClear] = useState(false);
  const fileRef = useRef<HTMLInputElement>(null);

  function close() {
    setOpen(false);
    setConfirmClear(false);
  }

  async function handleExport() {
    setBusy(true);
    setStatus(null);
    try {
      const file = await buildBackup();
      downloadBackup(file);
      setStatus({
        tone: "ok",
        text: `Backup downloaded — ${file.data.results.length} review(s), ${file.data.sessions.length} session(s), ${file.data.savedQuestions.length} saved question(s).`,
      });
    } catch {
      setStatus({ tone: "error", text: "Could not create the backup." });
    } finally {
      setBusy(false);
    }
  }

  async function handleFile(e: React.ChangeEvent<HTMLInputElement>) {
    const file = e.target.files?.[0];
    if (!file) return;
    setBusy(true);
    setStatus(null);
    try {
      const summary = await importBackupText(await file.text(), mode);
      setStatus({
        tone: "ok",
        text: `Imported (${summary.mode}): ${summary.results} review(s), ${summary.sessions} session(s), ${summary.generatedExams} mock(s), ${summary.savedQuestions} saved question(s).`,
      });
    } catch (err) {
      setStatus({
        tone: "error",
        text: err instanceof Error ? err.message : "Import failed.",
      });
    } finally {
      setBusy(false);
      if (fileRef.current) fileRef.current.value = "";
    }
  }

  async function handleClear() {
    if (!confirmClear) {
      setConfirmClear(true);
      return;
    }
    setBusy(true);
    await clearAllData();
    setBusy(false);
    setConfirmClear(false);
    setStatus({ tone: "ok", text: "All local sessions, reviews and saved questions were erased." });
  }

  return (
    <>
      <Button variant="ghost" size="sm" className={className} onClick={() => setOpen(true)}>
        <Archive className="h-4 w-4" aria-hidden="true" />
        {label}
      </Button>
      <Dialog
        open={open}
        onClose={close}
        title="Backup & restore"
        description="Your progress lives only in this browser. Export a JSON backup to move it to another device or keep it safe."
        footer={
          <Button variant="secondary" size="sm" onClick={close}>
            Close
          </Button>
        }
      >
        <div className="space-y-5">
          <section aria-label="Export">
            <h3 className="text-xs font-semibold uppercase tracking-[0.1em] text-ink-soft">
              Export my progress
            </h3>
            <p className="mt-1 text-[13px]">
              Includes sessions, result snapshots, generated mocks, saved questions and progress.
              Never includes the question bank or PDFs.
            </p>
            <Button className="mt-2.5" size="sm" onClick={handleExport} disabled={busy}>
              <Download className="h-4 w-4" aria-hidden="true" /> Download backup
            </Button>
          </section>

          <section aria-label="Import" className="border-t border-rule pt-4">
            <h3 className="text-xs font-semibold uppercase tracking-[0.1em] text-ink-soft">
              Restore a backup
            </h3>
            <fieldset className="mt-2 flex flex-wrap gap-4 text-[13px]">
              <legend className="sr-only">Import mode</legend>
              <label className="flex items-center gap-2">
                <input
                  type="radio"
                  name="import-mode"
                  checked={mode === "merge"}
                  onChange={() => setMode("merge")}
                />
                Merge (keep what is here)
              </label>
              <label className="flex items-center gap-2">
                <input
                  type="radio"
                  name="import-mode"
                  checked={mode === "replace"}
                  onChange={() => setMode("replace")}
                />
                Replace everything
              </label>
            </fieldset>
            <input
              ref={fileRef}
              type="file"
              accept="application/json,.json"
              className="sr-only"
              id="backup-file-input"
              onChange={handleFile}
            />
            <Button
              className="mt-2.5"
              size="sm"
              variant="secondary"
              disabled={busy}
              onClick={() => fileRef.current?.click()}
            >
              <Upload className="h-4 w-4" aria-hidden="true" /> Choose backup file…
            </Button>
          </section>

          <section aria-label="Erase" className="border-t border-rule pt-4">
            <h3 className="text-xs font-semibold uppercase tracking-[0.1em] text-ink-soft">
              Erase local data
            </h3>
            <p className="mt-1 text-[13px]">
              Deletes every session, review, saved question and generated mock in this browser.
            </p>
            <Button
              className="mt-2.5"
              size="sm"
              variant={confirmClear ? "danger" : "secondary"}
              disabled={busy}
              onClick={handleClear}
              onBlur={() => setConfirmClear(false)}
            >
              <Trash2 className="h-4 w-4" aria-hidden="true" />
              {confirmClear ? "Click again to erase everything" : "Erase everything…"}
            </Button>
          </section>

          {status && (
            <p
              role="status"
              className={cn(
                "rounded-[3px] border px-3 py-2 text-[13px]",
                status.tone === "ok"
                  ? "border-moss/30 bg-moss-wash text-moss"
                  : "border-rust/30 bg-rust-wash text-rust"
              )}
            >
              {status.text}
            </p>
          )}
        </div>
      </Dialog>
    </>
  );
}
