import { describe, expect, it } from "vitest";
import type { Question } from "@/lib/types";
import {
  DEFAULT_REPORT_FORM,
  ISSUE_TYPES,
  REPORT_FORMS,
  VISUALIZER_ISSUE_TYPES,
  WRONG_ANSWER_TYPE,
  buildPrefillUrl,
  buildReport,
  deriveReportContext,
  formatVisualizerDetails,
  getReportForm,
  type ReportTarget,
} from "@/lib/report-issue";

const q = {
  id: "os-ch8-001",
  subjectId: "os",
  chapterId: "ch8",
  sectionId: "8.1",
  type: "mcq",
  marks: 1,
  questionText: "Base register question with **bold** and `code`.",
  source: {
    type: "historical_exam",
    examRef: "final-2024",
    filename: "10- Final 2024 (1).pdf",
    page: 2,
  },
} as unknown as Question;

const target: ReportTarget = {
  subjectId: "os",
  subjectName: "Operating Systems",
  question: q,
  pageUrl: "https://study.local/subjects/os/practice/chapter/ch8/?x=1",
};

describe("report form mapping", () => {
  it("exposes the ten issue types matching the live Google Form", () => {
    expect(ISSUE_TYPES).toHaveLength(10);
    expect(WRONG_ANSWER_TYPE).toBe("Wrong Answer Key/Incorrect Data");
    expect(DEFAULT_REPORT_FORM.entries.questionKey).toMatch(/^\d+$/);
    expect(DEFAULT_REPORT_FORM.entries.description).toMatch(/^\d+$/);
  });

  it("maps a question report onto the form entries with auto context", () => {
    const built = buildReport(target, {
      issueType: WRONG_ANSWER_TYPE,
      description: "The marked answer contradicts the explanation in step 3.",
      expectedAnswer: "Option b",
      contactEmail: "stu@example.com",
    });
    const e = DEFAULT_REPORT_FORM.entries;

    expect(built.fields[e.questionKey]).toBe("os-ch8-001");
    expect(built.fields[e.issueScope]).toBe("specific");
    expect(built.fields[e.examYear]).toBe("final-2024");
    expect(built.fields[e.lectureSlug]).toBe("os/ch8#8.1");
    expect(built.fields[e.reportContext]).toBe("practice:os:chapter:ch8");
    expect(built.fields[e.expectedAnswer]).toBe("Option b");
    expect(built.fields[e.contactEmail]).toBe("stu@example.com");
    expect(built.fields[e.pageUrl]).toContain("/subjects/os/practice/chapter/ch8/");
    expect(built.fields[e.timestamp]).toMatch(/^\d{4}-\d{2}-\d{2}T/);
    expect(built.fields[e.deviceInfo].length).toBeGreaterThan(0);

    const desc = built.fields[e.description];
    expect(desc).toContain("The marked answer contradicts");
    expect(desc).toContain("os-ch8-001");
    expect(desc).toContain("Operating Systems (os)");
    expect(desc).toContain("final-2024");
    expect(desc).toContain("Final 2024");
    // Markdown noise is stripped from the attached question excerpt.
    expect(desc).toContain("Base register question with bold and code.");
  });

  it("builds a prefill URL with usp=pp_url and encoded entries", () => {
    const built = buildReport(target, { issueType: ISSUE_TYPES[2], description: "Typo on page 2." });
    const url = buildPrefillUrl(built.form, built.fields);
    expect(url).toContain("usp=pp_url");
    expect(url).toContain("docs.google.com/forms/d/e/");
    expect(url).toContain(`entry.${DEFAULT_REPORT_FORM.entries.questionKey}=os-ch8-001`);
    expect(url).toContain(`entry.${DEFAULT_REPORT_FORM.entries.issueType}=`);
  });

  it("builds a general (non-question) report", () => {
    const general: ReportTarget = {
      subjectId: "coa",
      pageUrl: "https://study.local/",
    };
    const built = buildReport(general, { issueType: ISSUE_TYPES[5], description: "Layout issue on home." });
    expect(built.fields[DEFAULT_REPORT_FORM.entries.issueScope]).toBe("general");
    expect(built.fields[DEFAULT_REPORT_FORM.entries.reportContext]).toBe("home");
    expect(built.fields[DEFAULT_REPORT_FORM.entries.questionKey]).toBe("");
    expect(built.fields[DEFAULT_REPORT_FORM.entries.lectureSlug]).toBe("coa");
  });

  it("maps a visualizer report with step snapshot onto the same form", () => {
    const vizTarget: ReportTarget = {
      subjectId: "os",
      subjectName: "Operating Systems",
      pageUrl: "https://study.local/subjects/os/visualizers/os-cpu-scheduling/",
      visualizer: {
        id: "os-cpu-scheduling",
        title: "CPU Scheduling Player",
        chapterId: "ch6",
        stepIndex: 7,
        stepCount: 31,
        stepKind: "sched.context-switch",
        stepTitle: "Context switch t=4 → 5",
        speed: 3,
        status: "playing",
      },
    };
    const built = buildReport(vizTarget, {
      issueType: VISUALIZER_ISSUE_TYPES[0],
      description: "The CS segment overlaps the next dispatch narration.",
      steps: "Open CPU Scheduling → Lab 4 preset → step to the first context switch.",
    });
    const e = DEFAULT_REPORT_FORM.entries;
    expect(built.fields[e.issueScope]).toBe("specific");
    expect(built.fields[e.reportContext]).toBe("visualizer:os:os-cpu-scheduling");
    expect(built.fields[e.questionKey]).toBe("os-cpu-scheduling");
    expect(built.fields[e.lectureSlug]).toBe("os/ch6#os-cpu-scheduling");
    const desc = built.fields[e.description];
    expect(desc).toContain("Visualizer: CPU Scheduling Player (os-cpu-scheduling)");
    expect(desc).toContain("Current step: step 8/31 (sched.context-switch — Context switch t=4 → 5)");
    expect(desc).toContain("speed=3x, status=playing");
    expect(formatVisualizerDetails(vizTarget)).toBe(
      "os-cpu-scheduling | ch6 | step 8/31 (sched.context-switch — Context switch t=4 → 5) | speed 3x | playing",
    );
    // Dedicated field is only emitted once its entry id is wired from the live form.
    if (e.visualizerDetails) {
      expect(built.fields[e.visualizerDetails]).toContain("os-cpu-scheduling");
    } else {
      expect(Object.keys(built.fields)).not.toContain("");
    }
  });

  it("derives visualizer gallery/detail route contexts", () => {
    expect(deriveReportContext("/subjects/os/visualizers/", "os")).toBe("visualizers:os");
    expect(deriveReportContext("/subjects/coa/visualizers/coa-cache/", "coa")).toBe("visualizer:coa:coa-cache");
  });

  it("derives route context for take, results, exams and materials", () => {
    expect(deriveReportContext("/take/?session=abc", "os")).toBe("take:os");
    expect(deriveReportContext("/results/?resultId=r1", "os")).toBe("results:os");
    expect(deriveReportContext("/subjects/coa/exams/midterm-2026/", "coa")).toBe("exam:coa:midterm-2026");
    expect(deriveReportContext("/subjects/os/materials/final-2024/", "os")).toBe("material:os:final-2024");
    expect(deriveReportContext("/subjects/os/", "os")).toBe("workspace:os");
  });

  it("supports per-subject form overrides with the default fallback", () => {
    expect(getReportForm("os").formId).toBe(DEFAULT_REPORT_FORM.formId);
    REPORT_FORMS.os = {
      formId: "OS_FORM_ID",
      entries: { ...DEFAULT_REPORT_FORM.entries },
      issueTypes: [...ISSUE_TYPES],
    };
    expect(getReportForm("os").formId).toBe("OS_FORM_ID");
    expect(getReportForm("coa").formId).toBe(DEFAULT_REPORT_FORM.formId);
    delete REPORT_FORMS.os;
  });
});
