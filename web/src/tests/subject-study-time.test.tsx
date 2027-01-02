import { act, render, screen } from "@testing-library/react";
import { renderToString } from "react-dom/server";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { SubjectCard } from "@/features/home/subject-card";
import { SubjectStudyTime } from "@/features/study-time/subject-study-time";
import {
  clearAllStudySeconds,
  publishStudyTimeUpdate,
  saveStudySeconds,
  studyTimeStorageKey,
  subjectStudyTimeKey,
} from "@/lib/study-time";
import type { Subject } from "@/lib/types";

const KEY = subjectStudyTimeKey("coa");
const subject: Subject = {
  id: "coa",
  status: "available",
  order: 1,
  name: "Computer Architecture and Organization",
  shortName: "COA",
  courseCode: "CS 301",
  description: "Architecture and organization.",
  academicYear: "Year 3",
  semester: "Semester 1",
  departmentId: "computer-science",
  organizationType: "course",
  examSchedule: {
    examDate: null,
    timezone: "Africa/Cairo",
    label: "Final exam",
    source: "test",
  },
  chapters: [],
  lectures: [],
  labs: [],
  questionBankVersion: 1,
};

beforeEach(() => {
  clearAllStudySeconds();
  window.localStorage.clear();
});

afterEach(() => {
  vi.restoreAllMocks();
});

describe("SubjectStudyTime", () => {
  it("renders a stable zero value before client storage is read", () => {
    saveStudySeconds(KEY, 3661);
    const html = renderToString(<SubjectStudyTime subjectId="coa" />);
    expect(html.replace(/<!-- -->/g, "")).toContain("Time in subject · 00:00");
  });

  it("shows the saved total after mount", () => {
    saveStudySeconds(KEY, 3661);
    render(<SubjectStudyTime subjectId="coa" />);
    expect(screen.getByTestId("subject-study-time")).toHaveTextContent(
      "Time in subject · 1:01:01",
    );
  });

  it("refreshes from same-tab timer events without polling", () => {
    render(<SubjectStudyTime subjectId="coa" />);
    expect(screen.getByTestId("subject-study-time")).toHaveTextContent("00:00");

    act(() => {
      publishStudyTimeUpdate({ key: KEY, seconds: 27 });
    });
    expect(screen.getByTestId("subject-study-time")).toHaveTextContent("00:27");
  });

  it("refreshes from cross-tab storage and tab-return events", () => {
    render(<SubjectStudyTime subjectId="coa" />);

    act(() => {
      window.localStorage.setItem(
        studyTimeStorageKey(KEY),
        JSON.stringify({ seconds: 72 }),
      );
      window.dispatchEvent(new StorageEvent("storage", {
        key: studyTimeStorageKey(KEY),
        newValue: JSON.stringify({ seconds: 72 }),
      }));
    });
    expect(screen.getByTestId("subject-study-time")).toHaveTextContent("01:12");

    act(() => {
      window.localStorage.setItem(
        studyTimeStorageKey(KEY),
        JSON.stringify({ seconds: 90 }),
      );
      window.dispatchEvent(new Event("focus"));
    });
    expect(screen.getByTestId("subject-study-time")).toHaveTextContent("01:30");
  });

  it("resets when erase-all broadcasts the cleared totals", () => {
    saveStudySeconds(KEY, 120);
    render(<SubjectStudyTime subjectId="coa" />);
    expect(screen.getByTestId("subject-study-time")).toHaveTextContent("02:00");

    act(() => {
      clearAllStudySeconds();
    });
    expect(screen.getByTestId("subject-study-time")).toHaveTextContent("00:00");
  });
});

describe("SubjectCard subject-time placement", () => {
  it("shows subject time on available cards and exposes it as the link description", () => {
    render(<SubjectCard subject={subject} />);

    expect(screen.getByTestId("subject-study-time")).toHaveTextContent("00:00");
    expect(
      screen.getByRole("link", {
        name: "Enter Computer Architecture and Organization (CS 301)",
      }),
    ).toHaveAccessibleDescription(/Time in subject/);
  });

  it("does not show subject time on unavailable cards", () => {
    render(<SubjectCard subject={{ ...subject, status: "coming-soon" }} />);

    expect(screen.queryByTestId("subject-study-time")).not.toBeInTheDocument();
  });
});
