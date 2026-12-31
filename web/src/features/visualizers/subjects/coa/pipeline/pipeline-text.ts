/**
 * "Why?" deepening lines for pipeline cycle narration (Lecture 10 model).
 * Stall vs forwarding (bypassing) vs register-file half-cycle read.
 */
export function whyForCycle(events: readonly string[]): string | undefined {
  if (events.some((e) => e.includes("stalls")))
    return "A load's data only exists after MEM. The dependent instruction must wait in ID — the pipeline inserts a bubble (a no-op) instead of forwarding a value that does not exist yet.";
  if (events.some((e) => e.includes("forward (bypass)")))
    return "Forwarding (bypassing) routes a pipeline register (EX/MEM or MEM/WB) straight back into the next EX stage, so ALU results are consumed before write-back — no bubble.";
  if (events.some((e) => e.includes("second half")))
    return "Register writes happen in the first half of WB and reads in the second half of ID (Lecture 10), so an instruction three places behind its producer reads the fresh value directly from the register file.";
  return undefined;
}
