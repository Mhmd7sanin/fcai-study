/** Narration templates for the CPU-scheduling machine (values interpolated, never variables). */

export const arriveText = (label: string, t: number) => ({
  title: `${label} arrives at t=${t}`,
  body: `${label} joins the ready queue at time ${t} (waiting time starts counting from arrival). It cannot run before this moment, whatever the algorithm.`,
});

export const idleText = (from: number, to: number) => ({
  title: `CPU idle t=${from} → ${to}`,
  body: `No process is ready between t=${from} and t=${to}, so the CPU idles. Watch how an algorithm that picks badly elsewhere creates gaps like this.`,
});

export const dispatchText = (label: string, t: number, until: number, why: string, remainingAfter: number) => ({
  title: `Dispatch ${label} at t=${t}`,
  body: `The dispatcher picks ${label}. ${why} It will run until t=${until}${remainingAfter > 0 ? `, then still needs ${remainingAfter} more time unit${remainingAfter === 1 ? "" : "s"}` : " and finish"}.`,
  why: "The Gantt segment is drawn for the whole slice up-front so you can see where this decision leads before the next step plays.",
});

export const completeText = (label: string, t: number, wait: number, turnaround: number) => ({
  title: `${label} completes at t=${t}`,
  body: `${label} finishes. Waiting time = finish − arrival − burst = ${wait}; turnaround time (latency) = waiting + burst = ${turnaround} (Lab 4 criteria).`,
});

export const preemptText = (label: string, t: number, reason: string) => ({
  title: `${label} preempted at t=${t}`,
  body: `Running ${label} is stopped at t=${t} and returned to the ready queue. ${reason}`,
});

export const contextSwitchText = (prevLabel: string, nextLabel: string, from: number, to: number, cost: number) => ({
  title: `Context switch t=${from} → ${to}`,
  body: `The CPU moves from ${prevLabel} to ${nextLabel}: the dispatcher saves ${prevLabel}'s state and loads ${nextLabel}'s. This switch costs ${cost} time unit${cost === 1 ? "" : "s"} of pure overhead (Lab 4) and does no useful work — but it counts in everyone's waiting time.`,
  why: "Context-switching stores the state of a process so it can be reloaded and resumed at the same point. The cost comes from TLB flushes, cache sharing and running the scheduler (Lab 4).",
});

export const summaryText = (avgWait: number, avgTurn: number, makespan: number, csNote?: string) => ({
  title: "Schedule complete",
  body: `All processes finished by t=${makespan}. Average waiting time is ${avgWait.toFixed(2)} and average turnaround is ${avgTurn.toFixed(2)}.${csNote ?? ""} Run it again with another algorithm on the same processes and compare these numbers.`,
  why: "Lab 4 criteria: waiting = start − arrival; turnaround (latency) = waiting + processing (burst) = finish − arrival; response = first run − arrival. In general one optimizes the averages: maximize CPU utilization and throughput, minimize waiting, turnaround and response.",
});
