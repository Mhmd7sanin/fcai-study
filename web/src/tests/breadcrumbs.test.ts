import { describe, expect, it } from "vitest";
import { buildBreadcrumbs } from "@/features/shell/breadcrumbs";
import type { ExamDef, Material, StudyGuide, Subject } from "@/lib/types";

const subject = {
  id: "coa",
  shortName: "CAO",
  organizationType: "chapter",
  chapters: [
    { id: "ch1", number: 1, title: "Computer Abstractions and Technology" },
    { id: "ch2", number: 2, title: "Instructions: Language of the Computer" },
  ],
  lectures: [{ id: "lec-01", title: "Lecture 01 — Introduction" }],
} as unknown as Subject;

const materials = [
  { id: "textbook", title: "Computer Organization and Design", category: "book" },
  { id: "lec-01", title: "Lecture 01 slides", category: "lectures" },
  { id: "lec-02", title: "Lecture 02 slides", category: "lectures" },
] as unknown as Material[];
const guides = [
  { id: "g1", title: "Ch1 guide", chapterId: "ch1" },
  { id: "g2", title: "Ch2 guide", chapterId: "ch2" },
] as unknown as StudyGuide[];
const exams = [
  { id: "midterm-2026", title: "Midterm 2026", group: "midterm" },
  { id: "final-2026", title: "Final 2026", group: "final" },
  { id: "mock-001", title: "Mock 1", group: "mock" },
] as unknown as ExamDef[];

const data = { materials, guides, exams };
const labels = (path: string) => buildBreadcrumbs(subject, path, data).map((c) => c.label);

describe("buildBreadcrumbs", () => {
  it("subject home: FCAI Study > CAO (current)", () => {
    const crumbs = buildBreadcrumbs(subject, "/subjects/coa", data);
    expect(crumbs.map((c) => c.label)).toEqual(["FCAI Study", "CAO"]);
    expect(crumbs[1].current).toBe(true);
    expect(crumbs[0].href).toBe("/");
  });

  it("guides index ends at the section; detail adds a switcher over all guides", () => {
    expect(labels("/subjects/coa/guides")).toEqual(["FCAI Study", "CAO", "Visual Study Guides"]);
    const crumbs = buildBreadcrumbs(subject, "/subjects/coa/guides/g2", data);
    expect(crumbs.map((c) => c.label)).toEqual(["FCAI Study", "CAO", "Visual Study Guides", "Ch2 guide"]);
    expect(crumbs[2].href).toBe("/subjects/coa/guides/");
    expect(crumbs[3].switcher?.map((o) => o.href)).toEqual([
      "/subjects/coa/guides/g1/",
      "/subjects/coa/guides/g2/",
    ]);
    expect(crumbs[3].switcher?.find((o) => o.current)?.label).toBe("Ch2 guide");
  });

  it("materials detail switches only within the same category", () => {
    const crumbs = buildBreadcrumbs(subject, "/subjects/coa/materials/lec-02", data);
    expect(crumbs[3].label).toBe("Lecture 02 slides");
    expect(crumbs[3].switcher?.map((o) => o.label)).toEqual(["Lecture 01 slides", "Lecture 02 slides"]);
  });

  it("exams detail switches within the same group; mocks within mocks", () => {
    const exam = buildBreadcrumbs(subject, "/subjects/coa/exams/final-2026", data);
    expect(exam[3].switcher).toBeUndefined(); // sole final -> no switcher
    const mock = buildBreadcrumbs(subject, "/subjects/coa/mocks/mock-001", data);
    expect(mock[2].label).toBe("Mocks");
    expect(mock[3].label).toBe("Mock 1");
  });

  it("practice chapter detail resolves the chapter title with chapter siblings", () => {
    const crumbs = buildBreadcrumbs(subject, "/subjects/coa/practice/chapter/ch2", data);
    expect(crumbs.map((c) => c.label)).toEqual([
      "FCAI Study",
      "CAO",
      "By Chapter",
      "Instructions: Language of the Computer",
    ]);
    expect(crumbs[3].switcher).toHaveLength(2);
  });

  it("visualizers detail resolves the registry title; saved is terminal", () => {
    const viz = buildBreadcrumbs(subject, "/subjects/coa/visualizers/coa-cache", data);
    expect(viz[3].label).toBe("Cache Mapping Player");
    expect(labels("/subjects/coa/saved")).toEqual(["FCAI Study", "CAO", "Saved Questions"]);
  });
});
