"use client";

/**
 * Header breadcrumb trail: FCAI Study › {subject} › {section} › {current page}.
 * Every segment is a link back up the hierarchy; the current segment is a
 * switcher dropdown over sibling pages (other guides, materials, exams…)
 * when siblings exist. On phones the middle section segment hides and
 * labels truncate so the trail never overflows the header.
 */
import { Fragment } from "react";
import Link from "next/link";
import { ChevronRight, Home } from "lucide-react";
import type { ExamDef, Material, StudyGuide, Subject } from "@/lib/types";
import { getExamsIndex, getGuidesIndex, getMaterialsIndex } from "@/lib/content";
import { visualizersForSubject } from "@/features/visualizers/registry";
import { BreadcrumbSwitcher, type SwitchOption } from "./breadcrumb-switcher";
import { cn } from "@/lib/utils";

export interface Crumb {
  label: string;
  href?: string;
  current?: boolean;
  switcher?: SwitchOption[];
}

interface CrumbData {
  materials: Material[];
  guides: StudyGuide[];
  exams: ExamDef[];
}

const prettify = (slug: string) =>
  slug.replace(/-/g, " ").replace(/\b\w/g, (c) => c.toUpperCase());

export function buildBreadcrumbs(subject: Subject, path: string, data: CrumbData): Crumb[] {
  const base = `/subjects/${subject.id}`;
  const home: Crumb = { label: "FCAI Study", href: "/" };
  const subjectCrumb: Crumb = { label: subject.shortName, href: `${base}/` };
  const seg = path.split("/").filter(Boolean);
  // seg: ["subjects", id, section?, detail?, subdetail?]
  if (seg.length < 3) {
    return [home, { label: subject.shortName, current: true }];
  }
  const section = seg[2];
  const detail = seg[3];
  const sub = seg[4];

  const detailCrumb = (label: string, options?: SwitchOption[]): Crumb => ({
    label,
    current: true,
    switcher: options && options.length > 1 ? options : undefined,
  });

  switch (section) {
    case "materials": {
      const sectionCrumb: Crumb = { label: "Original Materials", href: `${base}/materials/` };
      if (!detail) return [home, subjectCrumb, { label: "Original Materials", current: true }];
      const mat = data.materials.find((m) => m.id === detail);
      const siblings = mat ? data.materials.filter((m) => m.category === mat.category) : data.materials;
      return [
        home,
        subjectCrumb,
        sectionCrumb,
        detailCrumb(mat?.title ?? prettify(detail), siblings.map((m) => ({
          label: m.title,
          href: `${base}/materials/${m.id}/`,
          current: m.id === detail,
        }))),
      ];
    }
    case "guides": {
      const sectionCrumb: Crumb = { label: "Visual Study Guides", href: `${base}/guides/` };
      if (!detail) return [home, subjectCrumb, { label: "Visual Study Guides", current: true }];
      const guide = data.guides.find((g) => g.id === detail);
      return [
        home,
        subjectCrumb,
        sectionCrumb,
        detailCrumb(guide?.title ?? prettify(detail), data.guides.map((g) => ({
          label: g.title,
          href: `${base}/guides/${g.id}/`,
          current: g.id === detail,
        }))),
      ];
    }
    case "visualizers": {
      const sectionCrumb: Crumb = { label: "Visualizers", href: `${base}/visualizers/` };
      if (!detail) return [home, subjectCrumb, { label: "Visualizers", current: true }];
      const vizs = visualizersForSubject(subject.id);
      const viz = vizs.find((v) => v.id === detail);
      return [
        home,
        subjectCrumb,
        sectionCrumb,
        detailCrumb(viz?.title ?? prettify(detail), vizs.map((v) => ({
          label: v.title,
          href: `${base}/visualizers/${v.id}/`,
          current: v.id === detail,
        }))),
      ];
    }
    case "exams": {
      const sectionCrumb: Crumb = { label: "Exams", href: `${base}/exams/` };
      if (!detail) return [home, subjectCrumb, { label: "Exams", current: true }];
      const exam = data.exams.find((e) => e.id === detail);
      const siblings = exam ? data.exams.filter((e) => e.group === exam.group) : data.exams;
      return [
        home,
        subjectCrumb,
        sectionCrumb,
        detailCrumb(exam?.title ?? prettify(detail), siblings.map((e) => ({
          label: e.title,
          href: `${base}/exams/${e.id}/`,
          current: e.id === detail,
        }))),
      ];
    }
    case "mocks": {
      const sectionCrumb: Crumb = { label: "Mocks", href: `${base}/mocks/` };
      if (!detail) return [home, subjectCrumb, { label: "Mocks", current: true }];
      const mocks = data.exams.filter((e) => e.group === "mock");
      const mock = mocks.find((e) => e.id === detail);
      return [
        home,
        subjectCrumb,
        sectionCrumb,
        detailCrumb(mock?.title ?? prettify(detail), mocks.map((e) => ({
          label: e.title,
          href: `${base}/mocks/${e.id}/`,
          current: e.id === detail,
        }))),
      ];
    }
    case "practice": {
      const sectionLabel =
        subject.organizationType === "lecture"
          ? "By Lecture"
          : subject.organizationType === "chapter"
            ? "By Chapter"
            : "Practice";
      const sectionCrumb: Crumb = { label: sectionLabel, href: `${base}/practice/` };
      if (!detail) return [home, subjectCrumb, { label: sectionLabel, current: true }];
      const isChapter = detail === "chapter" && sub;
      const targetId = sub ?? detail;
      const pool = isChapter ? subject.chapters : subject.lectures;
      const found = pool.find((c) => c.id === targetId);
      return [
        home,
        subjectCrumb,
        sectionCrumb,
        detailCrumb(found?.title ?? prettify(targetId), pool.map((c) => ({
          label: c.title,
          href: `${base}/practice/${isChapter ? "chapter" : "lecture"}/${c.id}/`,
          current: c.id === targetId,
        }))),
      ];
    }
    case "saved":
      return [home, subjectCrumb, { label: "Saved Questions", current: true }];
    default: {
      const sectionCrumb: Crumb = { label: prettify(section), href: `${base}/${section}/` };
      if (!detail) return [home, subjectCrumb, { label: prettify(section), current: true }];
      return [home, subjectCrumb, sectionCrumb, detailCrumb(prettify(detail))];
    }
  }
}

export function Breadcrumbs({ subject, path }: { subject: Subject; path: string }) {
  const data: CrumbData = {
    materials: getMaterialsIndex(subject.id)?.materials ?? [],
    guides: getGuidesIndex(subject.id)?.guides ?? [],
    exams: getExamsIndex(subject.id)?.exams ?? [],
  };
  const crumbs = buildBreadcrumbs(subject, path, data);
  const hasDetail = crumbs.length > 3;

  return (
    <nav aria-label="Breadcrumb" className="flex min-w-0 flex-1 items-center gap-1 text-sm sm:gap-1.5">
      {crumbs.map((crumb, i) => {
        const isHome = i === 0;
        const hideOnMobile = hasDetail && i === 2; // section segment yields on phones
        return (
          <Fragment key={`${crumb.label}-${i}`}>
            {i > 0 ? (
              <ChevronRight
                aria-hidden="true"
                className={cn("size-3.5 shrink-0 text-muted-foreground/50", hideOnMobile && "hidden sm:block")}
              />
            ) : null}
            {crumb.current && crumb.switcher ? (
              <BreadcrumbSwitcher label={crumb.label} options={crumb.switcher} />
            ) : crumb.current ? (
              <span
                aria-current="page"
                className="min-w-0 max-w-[150px] truncate font-medium text-foreground min-[480px]:max-w-[280px]"
              >
                {crumb.label}
              </span>
            ) : (
              <Link
                href={crumb.href ?? "/"}
                aria-label={isHome ? "FCAI Study — home" : undefined}
                className={cn(
                  "shrink-0 items-center gap-1.5 text-muted-foreground transition-colors hover:text-foreground",
                  isHome ? "inline-flex" : "inline-block max-w-[96px] truncate min-[480px]:max-w-[180px]",
                  hideOnMobile && "hidden sm:inline-block",
                )}
              >
                {isHome ? <Home className="size-4" aria-hidden="true" /> : null}
                <span className={cn(isHome && "hidden sm:inline", "truncate")}>{crumb.label}</span>
              </Link>
            )}
          </Fragment>
        );
      })}
    </nav>
  );
}
