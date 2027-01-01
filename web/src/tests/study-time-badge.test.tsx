import { render, screen } from "@testing-library/react";
import { beforeEach, describe, expect, it } from "vitest";
import { StudyTimeBadge } from "@/features/viewer/study-time-badge";
import { clearAllStudySeconds, saveStudySeconds } from "@/lib/study-time";

beforeEach(() => {
  clearAllStudySeconds();
  window.localStorage.clear();
});

describe("StudyTimeBadge", () => {
  it("renders nothing when no study time exists for the document", () => {
    render(<StudyTimeBadge studyKey="coa:material:textbook" />);
    expect(screen.queryByTestId("study-time-badge")).toBeNull();
  });

  it("shows the aggregated total once recorded", () => {
    saveStudySeconds("coa:material:textbook", 3661);
    render(<StudyTimeBadge studyKey="coa:material:textbook" />);
    expect(screen.getByTestId("study-time-badge")).toHaveTextContent("Studied 1:01:01");
  });

  it("is independent per document key", () => {
    saveStudySeconds("os:material:lec-03", 125);
    render(<StudyTimeBadge studyKey="coa:material:textbook" />);
    expect(screen.queryByTestId("study-time-badge")).toBeNull();
  });
});
