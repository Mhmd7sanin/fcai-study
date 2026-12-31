import { describe, expect, it } from "vitest";
import { render, screen } from "@testing-library/react";
import { Markdown } from "@/components/ui/markdown";

describe("Markdown diagram fences", () => {
  it("renders a named OS preset diagram with its caption", () => {
    render(
      <Markdown
        text={"Intro.\n\n```visual\nos-process-states\n```\n\nOutro."}
      />
    );
    expect(screen.getByText("The five process states and their transitions")).toBeInTheDocument();
    expect(screen.getByText("Terminated")).toBeInTheDocument();
    expect(screen.getByText("Intro.")).toBeInTheDocument();
  });

  it("renders a gantt fence as a timeline with every segment", () => {
    const text = [
      "```gantt",
      "title: FCFS test",
      "P1:0-5",
      "P2:5-8",
      "```",
    ].join("\n");
    render(<Markdown text={text} />);
    expect(screen.getByText("FCFS test")).toBeInTheDocument();
    expect(screen.getByText("P1 0–5")).toBeInTheDocument();
    expect(screen.getByText("P2 5–8")).toBeInTheDocument();
  });

  it("renders a memmap fence with its segments", () => {
    const text = ["```memmap", "OS:20:navy", "hole:10:plain", "```"].join("\n");
    render(<Markdown text={text} />);
    expect(screen.getByText("Memory map")).toBeInTheDocument();
    expect(screen.getByTitle("OS · 20")).toBeInTheDocument();
  });

  it("renders COA presets and a bits field layout", () => {
    const { getByText } = render(
      <Markdown
        text={[
          "```visual",
          "coa-mips-formats",
          "```",
          "",
          "```bits",
          "title: add $t0,$t1,$t2",
          "op:6:000000|rs:5:01001|funct:6:100000",
          "```",
        ].join("\n")}
      />
    );
    expect(getByText("MIPS instruction formats")).toBeInTheDocument();
    expect(getByText("add $t0,$t1,$t2")).toBeInTheDocument();
    expect(getByText("000000")).toBeInTheDocument();
    expect(getByText("100000")).toBeInTheDocument();
  });

  it("leaves ordinary code fences as code and reports unknown visuals", () => {
    const { container, rerender } = render(
      <Markdown text={"```c\nwait(mutex);\n```"} />
    );
    expect(container.querySelector("pre code")).not.toBeNull();
    expect(container.textContent).toContain("wait(mutex);");

    rerender(<Markdown text={"```visual\nos-does-not-exist\n```"} />);
    expect(screen.getByText(/Unknown visual/)).toBeInTheDocument();
  });
});
