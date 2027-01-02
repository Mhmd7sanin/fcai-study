import { expect, test, type Locator, type Page } from "@playwright/test";

const SUBJECT_ID = "coa";
const SUBJECT_NAME = "Computer Architecture and Organization";
const SUBJECT_TIME_PREFIX = "fcai-study:study-time:v1:subject:";

function parseClock(text: string): number {
  const match = text.match(/(\d+):(\d{2})(?::(\d{2}))?/);
  if (!match) return -1;
  if (match[3] !== undefined) {
    return Number(match[1]) * 3600 + Number(match[2]) * 60 + Number(match[3]);
  }
  return Number(match[1]) * 60 + Number(match[2]);
}

function subjectTimeDisplay(scope: Locator | Page): Locator {
  return scope.getByTestId("subject-study-time");
}

async function displayedSeconds(display: Locator): Promise<number> {
  return parseClock(await display.innerText());
}

async function waitForDisplayedSeconds(display: Locator, minimum: number) {
  await expect.poll(() => displayedSeconds(display)).toBeGreaterThanOrEqual(minimum);
}

async function storedSubjectSeconds(page: Page, subjectId: string): Promise<number> {
  return page.evaluate((key) => {
    const raw = window.localStorage.getItem(key);
    if (!raw) return 0;
    try {
      const value: unknown = JSON.parse(raw);
      if (typeof value === "number") return Math.floor(value);
      if (value && typeof value === "object" && "seconds" in value) {
        const seconds = (value as { seconds?: unknown }).seconds;
        return typeof seconds === "number" ? Math.floor(seconds) : 0;
      }
    } catch {
      return 0;
    }
    return 0;
  }, `${SUBJECT_TIME_PREFIX}${subjectId}`);
}

test("subject time appears on the home card and landing page and survives subject navigation", async ({
  page,
}) => {
  await page.goto("/");
  const homeCard = page.getByRole("link", {
    name: new RegExp(`Enter ${SUBJECT_NAME}`),
  });
  const homeDisplay = subjectTimeDisplay(homeCard);
  await expect(homeDisplay).toBeVisible();
  await expect.poll(() => displayedSeconds(homeDisplay)).toBeGreaterThanOrEqual(0);

  await homeCard.click();
  await expect(page).toHaveURL(/\/subjects\/coa\/$/);
  const landingDisplay = subjectTimeDisplay(page);
  await expect(landingDisplay).toBeVisible();
  await waitForDisplayedSeconds(landingDisplay, 2);
  const landingSeconds = await displayedSeconds(landingDisplay);

  // Time continues on a nested subject route and is still present on return.
  await page
    .getByRole("region", { name: "Start here" })
    .getByRole("link", { name: "Original Materials" })
    .click();
  await expect(page).toHaveURL(/\/subjects\/coa\/materials\/$/);
  await page.waitForTimeout(1_200);
  await page
    .getByRole("navigation", { name: "Breadcrumb" })
    .getByRole("link", { name: "CAO" })
    .click();
  await expect(page).toHaveURL(/\/subjects\/coa\/$/);
  const returnedLandingDisplay = subjectTimeDisplay(page);
  await waitForDisplayedSeconds(returnedLandingDisplay, landingSeconds + 1);
  const beforeHome = await displayedSeconds(returnedLandingDisplay);

  // Home can show the saved value, but it is not attributed to a subject.
  await page.getByRole("link", { name: "All subjects" }).click();
  await expect(page).toHaveURL("/");
  const returnedHomeDisplay = subjectTimeDisplay(
    page.getByRole("link", { name: new RegExp(`Enter ${SUBJECT_NAME}`) }),
  );
  await waitForDisplayedSeconds(returnedHomeDisplay, beforeHome);
  const homeSeconds = await displayedSeconds(returnedHomeDisplay);
  await page.waitForTimeout(2_200);
  expect(await displayedSeconds(returnedHomeDisplay)).toBeLessThanOrEqual(homeSeconds + 1);

  await page
    .getByRole("link", { name: new RegExp(`Enter ${SUBJECT_NAME}`) })
    .click();
  await expect(page).toHaveURL(/\/subjects\/coa\/$/);
  await waitForDisplayedSeconds(subjectTimeDisplay(page), homeSeconds);
});

test("subject time stays associated through a real /take and /results exam flow", async ({
  page,
}) => {
  test.setTimeout(90_000);

  await page.goto("/subjects/coa/exams/midterm-2026-p1/");
  await expect(page.getByRole("heading", { level: 1, name: /Midterm 2026/ })).toBeVisible();
  await page.getByRole("button", { name: "Start simulation" }).click();
  await expect(page).toHaveURL(/\/take\/\?session=/);
  await expect(page.getByText(/Question 1 of 4/)).toBeVisible();
  await page.getByLabel("Your written answer").fill("A pipeline hazard delays an instruction.");
  // Match the attempt screen's autosave debounce before submitting the real run.
  await page.waitForTimeout(700);

  const beforeTake = await storedSubjectSeconds(page, SUBJECT_ID);
  const beforeOtherSubject = await storedSubjectSeconds(page, "os");
  // Subject totals are throttled in storage; wait for a lower bound rather
  // than asserting an exact number of seconds.
  await expect
    .poll(() => storedSubjectSeconds(page, SUBJECT_ID), { timeout: 25_000 })
    .toBeGreaterThanOrEqual(beforeTake + 12);

  await page.locator("header").getByRole("button", { name: /Submit/ }).click();
  const submitDialog = page.getByRole("dialog", { name: "Submit this attempt?" });
  await expect(submitDialog).toBeVisible();
  await submitDialog.getByRole("button", { name: "Submit & see results" }).click();
  await expect(page).toHaveURL(/\/results\/\?resultId=/);
  await expect(page.getByRole("heading", { level: 1, name: /Midterm 2026/ })).toBeVisible();

  const afterTake = await storedSubjectSeconds(page, SUBJECT_ID);
  await expect
    .poll(() => storedSubjectSeconds(page, SUBJECT_ID), { timeout: 25_000 })
    .toBeGreaterThanOrEqual(afterTake + 12);
  expect(await storedSubjectSeconds(page, "os")).toBeLessThanOrEqual(beforeOtherSubject + 1);
});

test("subject time pauses on blur and hidden visibility, then resumes on focus and return", async ({
  page,
}) => {
  await page.goto("/subjects/coa/");
  const display = subjectTimeDisplay(page);
  await expect(display).toBeVisible();
  await waitForDisplayedSeconds(display, 2);

  const beforeBlur = await displayedSeconds(display);
  await page.evaluate(() => window.dispatchEvent(new Event("blur")));
  await page.waitForTimeout(2_200);
  const afterBlur = await displayedSeconds(display);
  expect(afterBlur).toBeLessThanOrEqual(beforeBlur + 1);

  await page.evaluate(() => window.dispatchEvent(new Event("focus")));
  await waitForDisplayedSeconds(display, afterBlur + 2);

  const beforeHidden = await displayedSeconds(display);
  try {
    await page.evaluate(() => {
      type TestWindow = Window & {
        __subjectStudyVisibilityDescriptor?: PropertyDescriptor | null;
      };
      const testWindow = window as TestWindow;
      testWindow.__subjectStudyVisibilityDescriptor =
        Object.getOwnPropertyDescriptor(document, "visibilityState") ?? null;
      Object.defineProperty(document, "visibilityState", {
        configurable: true,
        value: "hidden",
      });
      document.dispatchEvent(new Event("visibilitychange"));
    });
    await page.waitForTimeout(2_200);
    const afterHidden = await displayedSeconds(display);
    expect(afterHidden).toBeLessThanOrEqual(beforeHidden + 1);
  } finally {
    // Restore the original own descriptor (or native prototype getter) even
    // when an assertion fails, then deliver the same return events as the PDF
    // timer uses.
    await page.evaluate(() => {
      type TestWindow = Window & {
        __subjectStudyVisibilityDescriptor?: PropertyDescriptor | null;
      };
      const testWindow = window as TestWindow;
      const original = testWindow.__subjectStudyVisibilityDescriptor;
      if (original) {
        Object.defineProperty(document, "visibilityState", original);
      } else {
        Reflect.deleteProperty(document, "visibilityState");
      }
      delete testWindow.__subjectStudyVisibilityDescriptor;
      document.dispatchEvent(new Event("visibilitychange"));
      window.dispatchEvent(new Event("focus"));
    });
  }

  const afterReturn = await displayedSeconds(display);
  await waitForDisplayedSeconds(display, afterReturn + 2);
});
