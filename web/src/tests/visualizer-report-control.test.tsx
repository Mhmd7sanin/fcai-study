import { render, screen } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { describe, expect, it } from "vitest";
import { VisualizerReportControl } from "@/components/report/visualizer-report-control";

// jsdom does not implement <dialog> modal methods; browsers do.
if (!HTMLDialogElement.prototype.showModal) {
  HTMLDialogElement.prototype.showModal = function showModal() { this.open = true; };
  HTMLDialogElement.prototype.close = function close() { this.open = false; };
}

describe("VisualizerReportControl", () => {
  it("opens the shared dialog with the visualizer snapshot attached", async () => {
    const user = userEvent.setup();
    render(
      <VisualizerReportControl
        subjectId="os"
        visualizerId="os-cpu-scheduling"
        title="CPU Scheduling Player"
        chapterId="ch6"
        stepIndex={7}
        stepCount={31}
        stepKind="sched.context-switch"
        stepTitle="Context switch t=4 → 5"
        speed={3}
        status="playing"
      />,
    );

    await user.click(screen.getByRole("button", { name: /Report an issue with visualizer os-cpu-scheduling/ }));

    expect(screen.getByText("os-cpu-scheduling")).toBeInTheDocument();
    expect(screen.getByText("ch6")).toBeInTheDocument();
    expect(screen.getByText("step 8/31 · sched.context-switch")).toBeInTheDocument();
    expect(screen.getByText(/At step: Context switch t=4 → 5/)).toBeInTheDocument();

    const select = screen.getByLabelText("Issue type");
    const options = [...select.querySelectorAll("option")].map((o) => o.textContent);
    // Differentiated: ONLY visualizer-related types when opened from a visualizer.
    expect(options).toEqual([
      "Visualizer Bug (Playback/Controls/Input)",
      "Visualizer Content Issue (Wrong Step or Explanation)",
    ]);
  });

  it("renders the labeled button students look for", () => {
    render(<VisualizerReportControl subjectId="coa" visualizerId="coa-cache" />);
    expect(screen.getByRole("button", { name: /Report visualizer issue|Report an issue with visualizer coa-cache/ })).toBeInTheDocument();
  });
});
