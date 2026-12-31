/**
 * Process state machine (OS Ch 3.1): five states, event-driven transitions.
 * Pure machine — the FSM renderer draws whatever state this returns.
 */
import { draft, type OpResult, type StepDraft, type VizMachine } from "../../../core/step.types";

export type ProcessStateName = "new" | "ready" | "running" | "waiting" | "terminated";
export type ProcessEventType = "admit" | "dispatch" | "preempt" | "ioWait" | "ioComplete" | "exit";

export interface SimProcess { id: string; label: string; state: ProcessStateName; toneIndex: number }
export interface ProcessStatesState { processes: SimProcess[] }
export interface ProcessEventOp { type: "event"; processId: string; event: ProcessEventType }

export const PROCESS_LABELS: Record<ProcessStateName, string> = {
  new: "New", ready: "Ready", running: "Running", waiting: "Waiting", terminated: "Terminated",
};

/**
 * Trigger labels follow the textbook diagram (Silberschatz Fig. 3.2, as used
 * in the Ch 3 study guide): admitted · scheduler dispatch · interrupt ·
 * I/O or event wait · I/O or event completion · exit.
 */
export const EVENT_LABELS: Record<ProcessEventType, string> = {
  admit: "Admitted (new → ready)",
  dispatch: "Scheduler dispatch (ready → running)",
  preempt: "Interrupt — quantum expires (running → ready)",
  ioWait: "I/O or event wait (running → waiting)",
  ioComplete: "I/O or event completion (waiting → ready)",
  exit: "Exit (running → terminated)",
};

/** Legal (from-state -> to-state) per event. Dispatch auto-preempts the current runner. */
const TRANSITIONS: Record<ProcessEventType, { from: ProcessStateName; to: ProcessStateName }> = {
  admit: { from: "new", to: "ready" },
  dispatch: { from: "ready", to: "running" },
  preempt: { from: "running", to: "ready" },
  ioWait: { from: "running", to: "waiting" },
  ioComplete: { from: "waiting", to: "ready" },
  exit: { from: "running", to: "terminated" },
};

const clone = (s: ProcessStatesState): ProcessStatesState => ({
  processes: s.processes.map((p) => ({ ...p })),
});

export const processStatesMachine: VizMachine<ProcessStatesState, ProcessEventOp> = {
  initial: () => ({
    processes: [
      { id: "p1", label: "P1", state: "new", toneIndex: 0 },
      { id: "p2", label: "P2", state: "new", toneIndex: 1 },
      { id: "p3", label: "P3", state: "new", toneIndex: 2 },
    ],
  }),
  apply(from, op) {
    const steps: StepDraft<ProcessStatesState>[] = [];
    const state = clone(from);
    const proc = state.processes.find((p) => p.id === op.processId);
    const emit = (kind: string, narration: StepDraft<ProcessStatesState>["narration"], weight = 1.2) =>
      steps.push(draft({ kind, state: clone(state), narration, weight, highlight: proc ? [proc.state] : [] }));

    if (!proc) {
      emit("ps.invalid", { title: "Unknown process", body: "That process does not exist in this simulation." });
      return { steps, endState: state } satisfies OpResult<ProcessStatesState>;
    }

    const want = TRANSITIONS[op.event];
    if (proc.state !== want.from) {
      emit("ps.invalid", {
        title: `${proc.label} cannot do that from ${PROCESS_LABELS[proc.state]}`,
        body: `${EVENT_LABELS[op.event].split(" (")[0]} only applies while a process is ${PROCESS_LABELS[want.from]} — ${proc.label} is currently ${PROCESS_LABELS[proc.state]}. The operating system would never make this transition.`,
        why: "Process state diagrams are graded exactly: an arrow only exists between the states named in the textbook diagram.",
      }, 1.3);
      return { steps, endState: state } satisfies OpResult<ProcessStatesState>;
    }

    if (op.event === "dispatch") {
      const current = state.processes.find((p) => p.state === "running" && p.id !== proc.id);
      if (current) {
        current.state = "ready";
        steps.push(draft({
          kind: "ps.preempt-auto", state: clone(state), weight: 1.4, highlight: ["ready", "running"],
          narration: {
            title: `${current.label} preempted back to Ready`,
            body: `Only one process can run on this CPU. Before ${proc.label} can dispatch, ${current.label} returns to the Ready queue (an interrupt ends its slice, or the scheduler chose to switch).`,
          },
        }));
      }
      // Context switch (Ch 3): save outgoing state in its PCB, load incoming.
      steps.push(draft({
        kind: "ps.context-switch", state: clone(state), weight: 1.4, highlight: ["ready", "running"],
        narration: {
          title: current ? `Context switch: ${current.label} → ${proc.label}` : `Context switch: idle → ${proc.label}`,
          body: current
            ? `The dispatcher performs a context switch: ${current.label}'s execution state (program counter, registers) is saved into its PCB, then ${proc.label}'s saved state is loaded from its PCB. This switch is pure overhead — no instruction of either process runs during it (see the CPU scheduling visualizer, Lab 4).`
            : `The CPU was idle, so there is no outgoing context to save. The dispatcher loads ${proc.label}'s saved state from its PCB — program counter and registers — and execution resumes exactly where ${proc.label} left off.`,
          why: "A context switch stores the state of a process so it can be restored later and execution resumed from the same point (Lab 4). The PCB is where that state lives between slices.",
        },
      }));
    }

    const fromState = proc.state;
    proc.state = want.to;
    const bodies: Record<ProcessEventType, string> = {
      admit: `${proc.label} was created and is admitted into the ready queue (long-term scheduler). From now on it competes for the CPU like every other ready process.`,
      dispatch: `Scheduler dispatch: the dispatcher context-switches the CPU to ${proc.label}. This is the moment scheduling algorithms (Ch 6) actually decide.`,
      preempt: `An interrupt (the time slice / quantum expired) forcibly removes ${proc.label} from the CPU and puts it back in the ready queue.`,
      ioWait: `${proc.label} issued an I/O or event wait. It cannot use the CPU while waiting (the device is busy), so it blocks — and the CPU is given to someone else instead of idling.`,
      ioComplete: `The I/O or event completed for ${proc.label}. The process is now runnable again, so it rejoins the ready queue — it does NOT go straight back to Running; the scheduler must pick it.`,
      exit: `${proc.label} exits: it has finished execution. Its PCB and resources are released and it leaves the system. Terminated is final — the token stays on the diagram as history.`,
    };
    emit(`ps.${op.event}`, {
      title: `${proc.label}: ${PROCESS_LABELS[fromState]} → ${PROCESS_LABELS[want.to]}`,
      body: bodies[op.event],
      why: op.event === "ioComplete" ? "Waiting → Ready (not Running) is the most-tested arrow: I/O completion makes a process runnable, not running." : undefined,
    }, 1.5);
    return { steps, endState: state } satisfies OpResult<ProcessStatesState>;
  },
};
