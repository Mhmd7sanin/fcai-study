import { describe, expect, it } from "vitest";
import {
  processStatesMachine, type ProcessEventType, type ProcessStatesState,
} from "../process-states-machine";

const fire = (s: ProcessStatesState, processId: string, event: ProcessEventType) =>
  processStatesMachine.apply(s, { type: "event", processId, event });

const stateOf = (s: ProcessStatesState, id: string) => s.processes.find((p) => p.id === id)!.state;

describe("process states machine — golden lifecycle", () => {
  it("walks P1 through new → ready → running → waiting → ready → running → terminated", () => {
    let s = processStatesMachine.initial();
    expect(stateOf(s, "p1")).toBe("new");
    s = fire(s, "p1", "admit").endState;
    expect(stateOf(s, "p1")).toBe("ready");
    s = fire(s, "p1", "dispatch").endState;
    expect(stateOf(s, "p1")).toBe("running");
    s = fire(s, "p1", "ioWait").endState;
    expect(stateOf(s, "p1")).toBe("waiting");
    s = fire(s, "p1", "ioComplete").endState;
    expect(stateOf(s, "p1")).toBe("ready");
    s = fire(s, "p1", "dispatch").endState;
    s = fire(s, "p1", "exit").endState;
    expect(stateOf(s, "p1")).toBe("terminated");
  });

  it("dispatching a second process auto-preempts the runner first", () => {
    let s = processStatesMachine.initial();
    s = fire(s, "p1", "admit").endState;
    s = fire(s, "p2", "admit").endState;
    s = fire(s, "p1", "dispatch").endState;
    const { steps, endState } = fire(s, "p2", "dispatch");
    expect(steps.map((x) => x.kind)).toEqual(["ps.preempt-auto", "ps.context-switch", "ps.dispatch"]);
    expect(steps[1].narration.title).toBe("Context switch: P1 → P2");
    expect(stateOf(endState, "p1")).toBe("ready");
    expect(stateOf(endState, "p2")).toBe("running");
  });

  it("illegal transitions are refused with a narration step and no state change", () => {
    const s0 = processStatesMachine.initial();
    const { steps, endState } = fire(s0, "p1", "dispatch"); // p1 is new, not ready
    expect(steps).toHaveLength(1);
    expect(steps[0].kind).toBe("ps.invalid");
    expect(steps[0].narration.title).toMatch(/cannot/);
    expect(stateOf(endState, "p1")).toBe("new");
  });

  it("a waiting process cannot exit or dispatch; a terminated one cannot admit", () => {
    let s = processStatesMachine.initial();
    s = fire(s, "p1", "admit").endState;
    s = fire(s, "p1", "dispatch").endState;
    s = fire(s, "p1", "ioWait").endState;
    expect(fire(s, "p1", "exit").steps[0].kind).toBe("ps.invalid");
    expect(fire(s, "p1", "dispatch").steps[0].kind).toBe("ps.invalid");
    const done = fire(fire(s, "p1", "ioComplete").endState, "p1", "dispatch").endState;
    const exited = fire(done, "p1", "exit").endState;
    expect(fire(exited, "p1", "admit").steps[0].kind).toBe("ps.invalid");
    expect(stateOf(exited, "p1")).toBe("terminated");
  });

  it("every emitted snapshot keeps at most one running process", () => {
    let s = processStatesMachine.initial();
    const seq: [string, ProcessEventType][] = [
      ["p1", "admit"], ["p2", "admit"], ["p3", "admit"],
      ["p1", "dispatch"], ["p2", "dispatch"], ["p3", "dispatch"],
      ["p3", "ioWait"], ["p1", "dispatch"], ["p1", "preempt"],
      ["p2", "ioWait"], ["p3", "ioComplete"], ["p3", "dispatch"], ["p3", "exit"],
    ];
    for (const [id, ev] of seq) {
      const { steps, endState } = fire(s, id, ev);
      for (const step of steps) {
        expect(step.state.processes.filter((p) => p.state === "running").length).toBeLessThanOrEqual(1);
      }
      s = endState;
    }
    // p2's ioWait in the sequence fired while p2 was Ready (invalid, refused),
    // so p2 correctly remains ready — refused events change nothing.
    expect(s.processes.map((p) => p.state)).toEqual(["ready", "ready", "terminated"]);
  });
});
