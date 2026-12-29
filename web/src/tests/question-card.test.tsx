import { useState } from "react";
import { describe, expect, it, vi } from "vitest";
import { render, screen } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { QuestionCard } from "@/features/engine/question-card";
import type { SessionAnswer } from "@/lib/records";
import type { EssayQuestion, McqQuestion, MsqQuestion } from "@/lib/types";

const base = {
  subjectId: "coa",
  chapterId: "ch4",
  sectionId: "4.3",
  topics: ["datapath-control"],
  difficulty: "medium" as const,
  marks: 1,
  questionText: "Which option is correct?",
  explanation: "Because option A is the documented answer.",
  source: { type: "textbook", section: "§4.3" },
  concepts: ["control"],
  status: "verified",
  createdAt: "2026-01-01T00:00:00Z",
  updatedAt: "2026-01-01T00:00:00Z",
};

const mcq: McqQuestion = {
  ...base,
  id: "test-mcq",
  type: "mcq",
  options: [
    { id: "a", text: "Option A" },
    { id: "b", text: "Option B" },
  ],
  correctOptionIds: ["a"],
};

const msq: MsqQuestion = {
  ...base,
  id: "test-msq",
  type: "msq",
  marks: 2,
  options: [
    { id: "a", text: "Alpha" },
    { id: "b", text: "Beta" },
    { id: "c", text: "Gamma" },
  ],
  correctOptionIds: ["a", "c"],
  optionExplanations: { a: "Alpha is right.", b: "Beta is wrong.", c: "Gamma is right." },
};

const essay: EssayQuestion = {
  ...base,
  id: "test-essay",
  type: "essay",
  marks: 10,
  questionText: "Explain the pipeline hazard.",
  modelAnswer: "A hazard arises when the next instruction cannot execute.",
  markingScheme: [
    { criterion: "Defines the hazard", marks: 4 },
    { criterion: "Gives an example", marks: 6 },
  ],
  commonMistakes: ["Confusing data and control hazards."],
};

const blank: SessionAnswer = { selectedOptionIds: [], timeSpentMs: 0 };

describe("QuestionCard — objective questions", () => {
  it("lets the student pick, check and read feedback in practice mode", async () => {
    const user = userEvent.setup();
    const onSelectOption = vi.fn();
    const onCheck = vi.fn();
    const { rerender } = render(
      <QuestionCard
        question={mcq}
        answer={blank}
        mode="practice"
        flagged={false}
        onSelectOption={onSelectOption}
        onCheck={onCheck}
      />
    );

    const optionA = screen.getByRole("radio", { name: /Option A/ });
    expect(optionA).toHaveAttribute("aria-checked", "false");
    expect(screen.getByRole("button", { name: "Check answer" })).toBeDisabled();
    await user.click(optionA);
    expect(onSelectOption).toHaveBeenCalledWith("a");

    rerender(
      <QuestionCard
        question={mcq}
        answer={{ selectedOptionIds: ["a"], timeSpentMs: 3000 }}
        mode="practice"
        flagged={false}
        onSelectOption={onSelectOption}
        onCheck={onCheck}
      />
    );
    expect(screen.getByRole("radio", { name: /Option A/ })).toHaveAttribute("aria-checked", "true");
    await user.click(screen.getByRole("button", { name: "Check answer" }));
    expect(onCheck).toHaveBeenCalledTimes(1);

    rerender(
      <QuestionCard
        question={mcq}
        answer={{ selectedOptionIds: ["a"], checked: true, timeSpentMs: 3000 }}
        mode="practice"
        flagged={false}
        onSelectOption={onSelectOption}
        onCheck={onCheck}
      />
    );
    expect(screen.getByText(/Correct — 1 mark awarded/)).toBeInTheDocument();
    expect(screen.getByText(/Because option A is the documented answer/)).toBeInTheDocument();
    expect(screen.getByRole("radio", { name: /Option B/ })).toBeDisabled();
    expect(screen.queryByRole("button", { name: "Check answer" })).not.toBeInTheDocument();
  });

  it("handles multi-select in simulation mode and toggles flags", async () => {
    const user = userEvent.setup();
    const onSelectOption = vi.fn();
    const onToggleFlag = vi.fn();
    const { rerender } = render(
      <QuestionCard
        question={msq}
        answer={blank}
        mode="simulation"
        flagged={false}
        onSelectOption={onSelectOption}
        onToggleFlag={onToggleFlag}
      />
    );

    const alpha = screen.getByRole("checkbox", { name: /Alpha/ });
    expect(alpha).toHaveAttribute("aria-checked", "false");
    await user.click(alpha);
    expect(onSelectOption).toHaveBeenCalledWith("a");
    expect(screen.queryByRole("button", { name: "Check answer" })).not.toBeInTheDocument();

    const flag = screen.getByRole("button", { name: "Flag this question for review" });
    expect(flag).toHaveAttribute("aria-pressed", "false");
    await user.click(flag);
    expect(onToggleFlag).toHaveBeenCalledTimes(1);

    rerender(
      <QuestionCard
        question={msq}
        answer={{ selectedOptionIds: ["a", "c"], timeSpentMs: 0 }}
        mode="simulation"
        flagged
        onSelectOption={onSelectOption}
        onToggleFlag={onToggleFlag}
      />
    );
    expect(screen.getByRole("checkbox", { name: /Alpha/ })).toHaveAttribute("aria-checked", "true");
    expect(screen.getByRole("button", { name: "Remove flag from this question" })).toHaveAttribute(
      "aria-pressed",
      "true"
    );
  });
});

describe("QuestionCard — written questions", () => {
  it("supports typing, revealing the model answer and self-assessment", async () => {
    const user = userEvent.setup();
    const onEssayChange = vi.fn();
    const onReveal = vi.fn();
    const onSelfAssess = vi.fn();

    // The card is controlled: keep the answer in local state while typing.
    function TypingHarness() {
      const [answer, setAnswer] = useState<SessionAnswer>(blank);
      return (
        <QuestionCard
          question={essay}
          answer={answer}
          mode="practice"
          flagged={false}
          onEssayChange={(text) => setAnswer((a) => ({ ...a, essayText: text }))}
          onReveal={onReveal}
          onSelfAssess={onSelfAssess}
        />
      );
    }
    const typed = render(<TypingHarness />);
    const textarea = screen.getByLabelText("Your written answer");
    expect(screen.getByRole("button", { name: "Reveal model answer" })).toBeDisabled();
    await user.type(textarea, "hazards");
    expect(textarea).toHaveValue("hazards");
    expect(screen.getByRole("button", { name: "Reveal model answer" })).toBeEnabled();
    await user.clear(textarea);
    expect(screen.getByRole("button", { name: "Reveal model answer" })).toBeDisabled();
    typed.unmount();

    const { rerender } = render(
      <QuestionCard
        question={essay}
        answer={{ selectedOptionIds: [], essayText: "My attempt", timeSpentMs: 0 }}
        mode="practice"
        flagged={false}
        onEssayChange={onEssayChange}
        onReveal={onReveal}
        onSelfAssess={onSelfAssess}
      />
    );

    const reveal = screen.getByRole("button", { name: "Reveal model answer" });
    expect(reveal).toBeEnabled();
    await user.click(reveal);
    expect(onReveal).toHaveBeenCalledTimes(1);

    rerender(
      <QuestionCard
        question={essay}
        answer={{ selectedOptionIds: [], essayText: "My attempt", revealed: true, timeSpentMs: 0 }}
        mode="practice"
        flagged={false}
        onEssayChange={onEssayChange}
        onReveal={onReveal}
        onSelfAssess={onSelfAssess}
      />
    );
    expect(screen.getByLabelText("Your written answer")).toHaveAttribute("readonly");
    expect(screen.getByText(/A hazard arises when the next instruction cannot execute/)).toBeInTheDocument();
    expect(screen.getByText("Defines the hazard")).toBeInTheDocument();
    expect(screen.getByText("Confusing data and control hazards.")).toBeInTheDocument();

    await user.click(screen.getByRole("radio", { name: /Full marks/ }));
    expect(onSelfAssess).toHaveBeenCalledWith("correct");

    rerender(
      <QuestionCard
        question={essay}
        answer={{
          selectedOptionIds: [],
          essayText: "My attempt",
          revealed: true,
          selfAssessment: "partial",
          timeSpentMs: 0,
        }}
        mode="practice"
        flagged={false}
        onEssayChange={onEssayChange}
        onReveal={onReveal}
        onSelfAssess={onSelfAssess}
      />
    );
    const status = screen.getByRole("status");
    expect(status).toHaveTextContent("Recorded:");
    expect(status).toHaveTextContent("5 / 10 (half credit)");
    expect(status).toHaveTextContent("This attempt is now scored.");
  });

  it("hides model answers in simulation mode", () => {
    render(
      <QuestionCard
        question={essay}
        answer={blank}
        mode="simulation"
        flagged={false}
        onEssayChange={vi.fn()}
      />
    );
    expect(screen.getByLabelText("Your written answer")).not.toHaveAttribute("readonly");
    expect(screen.queryByRole("button", { name: "Reveal model answer" })).not.toBeInTheDocument();
    expect(screen.queryByText(/A hazard arises/)).not.toBeInTheDocument();
  });
});
