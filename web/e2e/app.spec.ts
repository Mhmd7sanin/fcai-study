import { test, expect, type Page } from "@playwright/test";

/** Attempt answers are persisted on a 300ms debounce inside the attempt screen. */
async function waitForAutosave(page: Page) {
  await page.waitForTimeout(700);
}

test("home lists CAO and OS as available, and opens the CAO workspace", async ({
  page,
}) => {
  await page.goto("/");
  await expect(page.getByRole("heading", { level: 1, name: "FCAI Study" })).toBeVisible();
  await expect(page.getByRole("heading", { level: 3, name: "Operating Systems" })).toBeVisible();
  await expect(page.getByText("Coming soon")).toHaveCount(0);
  await expect(
    page.getByRole("link", { name: /Enter Operating Systems \(CS341\)/ })
  ).toBeVisible();
  await expect(
    page.getByRole("heading", { level: 3, name: "Computer Architecture and Organization" })
  ).toBeVisible();

  // Footer credit: made-by links to the author's GitHub; backup lives in
  // the subject sidebar now (no backup button in the home footer).
  await expect(page.getByRole("link", { name: /@Mhmd7sanin/ }).first()).toBeVisible();
  await expect(page.getByRole("button", { name: "Backup & restore progress" })).toHaveCount(0);

  await page
    .getByRole("link", { name: /Computer Architecture and Organization/ })
    .first()
    .click();
  await expect(page).toHaveURL(/\/subjects\/coa\/$/);
  await expect(
    page.getByRole("heading", { level: 1, name: "Computer Architecture and Organization" })
  ).toBeVisible();
  await expect(page.getByRole("navigation", { name: "Subject sections" }).first()).toBeVisible();

  // Backup dialog opens from the subject sidebar.
  await page.getByRole("button", { name: "Backup & restore" }).click();
  const backup = page.getByRole("dialog", { name: "Backup & restore" });
  await expect(backup).toBeVisible();
  await expect(backup.getByRole("button", { name: "Download backup" })).toBeVisible();
  await backup.getByRole("button", { name: "Close dialog" }).click();
  await expect(backup).toBeHidden();
});

test("historical midterm simulation: answer, reload, submit, self-assess and save", async ({
  page,
}) => {
  await page.goto("/subjects/coa/exams/midterm-2026-p1/");
  await expect(page.getByRole("heading", { level: 1, name: /Midterm 2026/ })).toBeVisible();
  await page.getByRole("button", { name: "Start simulation" }).click();
  await expect(page).toHaveURL(/\/take\/\?session=/);

  const answer =
    "A pipeline hazard occurs when the next instruction cannot start in its scheduled clock cycle.";
  const textarea = page.getByLabel("Your written answer");
  await expect(textarea).toBeVisible();
  await textarea.fill(answer);
  await waitForAutosave(page);

  // Reload: the attempt is restored from IndexedDB with the answer intact.
  await page.reload();
  await expect(page.getByLabel("Your written answer")).toHaveValue(answer);
  await expect(page.getByText(/Question 1 of 4/)).toBeVisible();

  await page.locator("header").getByRole("button", { name: /Submit/ }).click();
  const submitDialog = page.getByRole("dialog", { name: "Submit this attempt?" });
  await expect(submitDialog).toBeVisible();
  await expect(submitDialog.getByText("1 of 4 questions answered")).toBeVisible();
  await submitDialog.getByRole("button", { name: "Submit & see results" }).click();
  await expect(page).toHaveURL(/\/results\/\?resultId=/);

  // Results summary: one written answer pending, nothing scored yet.
  await expect(page.getByRole("heading", { level: 1, name: /Midterm 2026/ })).toBeVisible();
  await expect(page.getByText("0 of 22 marks")).toBeVisible();
  await expect(page.getByText(/1 written answer is waiting/)).toBeVisible();

  // Self-assess Q1 as partially correct: 6 marks -> 3.
  const first = page.locator("#q-coa-m26a-q1");
  await first.getByRole("radio", { name: "Partially correct" }).click();
  await expect(page.getByText("3 of 22 marks")).toBeVisible();
  await expect(page.getByText(/written answer is waiting/)).toHaveCount(0);

  // Bookmark the question for later.
  await first.getByRole("button", { name: "Save question 1" }).click();
  await expect(
    first.getByRole("button", { name: "Remove question 1 from saved questions" })
  ).toHaveAttribute("aria-pressed", "true");

  // The paper's attempt history lists the finished run and reopens its review.
  await page.goto("/subjects/coa/exams/midterm-2026-p1/");
  await expect(page.getByRole("heading", { name: "Your attempts on this paper" })).toBeVisible();
  await expect(page.getByText("3/22 · 14%")).toBeVisible();
  await page.getByRole("link", { name: "Open review →" }).first().click();
  await expect(page).toHaveURL(/\/results\/\?resultId=/);
  await expect(page.getByText("3 of 22 marks")).toBeVisible();

  // Saved questions page lists the bookmark and can start a one-question practice.
  await page.getByRole("link", { name: "Saved questions" }).click();
  await expect(page).toHaveURL(/\/subjects\/coa\/saved\/$/);
  await expect(page.getByRole("heading", { level: 1, name: "Saved Questions" })).toBeVisible();
  await page.getByRole("button", { name: "Practice this question" }).click();
  await expect(page).toHaveURL(/\/take\/\?session=/);
  await expect(page.getByText(/Saved · /).first()).toBeVisible();
  await page.getByRole("link", { name: "Leave this attempt" }).click();
  await page
    .getByRole("dialog", { name: "Leave this attempt?" })
    .getByRole("button", { name: "Save & exit" })
    .click();
  await expect(page).toHaveURL(/\/subjects\/coa\/$/);
});

test("practice mode: instant MCQ check, then written reveal and self-assessment", async ({
  page,
}) => {
  await page.goto("/subjects/coa/practice/chapter/ch1/");
  await expect(
    page.getByRole("heading", { level: 1, name: "Computer Abstractions and Technology" })
  ).toBeVisible();
  await page.getByRole("button", { name: "Start practice" }).click();
  await expect(page).toHaveURL(/\/take\/\?session=/);
  await expect(page.getByText(/Question 1 of 27/)).toBeVisible();

  // First bank question is an MCQ about embedded computers (answer: c).
  await page.getByRole("radio", { name: /Embedded computers/ }).click();
  await page.getByRole("button", { name: "Check answer" }).click();
  await expect(page.getByText("Correct — 1 mark awarded")).toBeVisible();
  await expect(page.getByRole("radio", { name: /Embedded computers/ })).toBeDisabled();
  await expect(page.getByText(/embedded computers are the largest class/i)).toBeVisible();

  await page.getByRole("link", { name: "Leave this attempt" }).click();
  await page
    .getByRole("dialog", { name: "Leave this attempt?" })
    .getByRole("button", { name: "Save & exit" })
    .click();
  await expect(page).toHaveURL(/\/subjects\/coa\/$/);

  // Single written question practice: type, reveal the model answer, self-assess.
  await page.goto("/subjects/coa/practice/chapter/ch1/");
  const essayRow = page
    .locator("li")
    .filter({ hasText: "A compiler team is comparing two code sequences" });
  await essayRow.getByRole("button", { name: "Practice" }).click();
  await expect(page).toHaveURL(/\/take\/\?session=/);
  await page.getByLabel("Your written answer").fill("Amdahl's law bounds the speedup.");
  await page.getByRole("button", { name: "Reveal model answer" }).click();
  await expect(page.getByRole("region", { name: "Model answer" })).toBeVisible();
  await expect(page.getByRole("heading", { name: "How did you do?" })).toBeVisible();
  await page.getByRole("radio", { name: /Full marks/ }).click();
  await expect(page.getByRole("status").filter({ hasText: "Recorded:" })).toContainText("8 / 8");
});

test("seeded mock builder: start, pause, reload, resume, exit and keep the paper", async ({
  page,
}) => {
  await page.goto("/subjects/coa/mocks/");
  await expect(page.getByRole("heading", { level: 1, name: "Mocks" })).toBeVisible();
  await page.getByRole("spinbutton", { name: "Seed" }).fill("1001");
  await expect(page.getByText(/Full subject · 6 questions ·/)).toBeVisible();
  await page.getByRole("button", { name: /Start simulation \(120 min\)/ }).click();
  await expect(page).toHaveURL(/\/take\/\?session=/);
  await expect(
    page.getByText(/Generated mock · Final-style paper · seed 1001/).first()
  ).toBeVisible();
  await expect(page.getByRole("timer").first()).toBeVisible();

  // Pause freezes the countdown; a reload keeps the paused state.
  await page.getByRole("button", { name: "Pause attempt" }).click();
  await expect(page.getByRole("heading", { level: 1, name: "Attempt paused" })).toBeVisible();
  await page.reload();
  await expect(page.getByRole("heading", { level: 1, name: "Attempt paused" })).toBeVisible();
  await page.getByRole("button", { name: "Resume attempt" }).click();
  await expect(page.getByText(/Question 1 of 6/)).toBeVisible();

  // Leaving pauses the simulation, and the generated paper stays in the list.
  await page.getByRole("link", { name: "Leave this attempt" }).click();
  await page
    .getByRole("dialog", { name: "Leave this attempt?" })
    .getByRole("button", { name: "Save & exit" })
    .click();
  await expect(page).toHaveURL(/\/subjects\/coa\/$/);

  await page.goto("/subjects/coa/mocks/");
  const mine = page.getByRole("region", { name: "Your generated papers" });
  await expect(mine.getByText("seed 1001")).toBeVisible();
  await expect(mine.getByText(/Final-style paper/)).toBeVisible();
  await expect(mine.getByRole("button", { name: "Simulation" })).toBeVisible();
});

test("historical and fixed mock setups link to published companion PDFs", async ({ page }) => {
  const cases = [
    {
      subjectId: "coa",
      examId: "midterm-2026-p1",
      materialId: "midterm-2026-p1",
    },
    { subjectId: "coa", examId: "mock-001" },
    { subjectId: "os", examId: "final-2025", materialId: "final-2025" },
    { subjectId: "os", examId: "mock-001" },
  ];

  for (const exam of cases) {
    await page.goto(
      `/subjects/${exam.subjectId}/${exam.materialId ? "exams" : "mocks"}/${exam.examId}/`
    );

    const companionKind = exam.materialId ? "exams" : "mocks";
    const companion = page.getByRole("link", { name: "View questions & answers" });
    const pdfHref = `/content/${exam.subjectId}/exam-companions/${exam.examId}.pdf`;
    const viewHref = `/subjects/${exam.subjectId}/${companionKind}/${exam.examId}/companion/`;
    await expect(companion).toBeVisible();
    await expect(companion).toHaveAttribute("href", viewHref);
    await expect(page.getByText("Includes model answers and full explanations.")).toBeAttached();

    const response = await page.request.get(new URL(pdfHref, page.url()).toString());
    expect(response.ok()).toBe(true);
    expect(response.headers()["content-type"]).toContain("application/pdf");

    const original = page.getByRole("link", { name: "View original paper" });
    if (exam.materialId) {
      await expect(original).toHaveAttribute(
        "href",
        `/subjects/${exam.subjectId}/materials/${exam.materialId}/`
      );
      await expect(companion.locator("xpath=..").getByRole("link", { name: "View original paper" }))
        .toHaveCount(1);
    } else {
      await expect(original).toHaveCount(0);
    }

    // Opens in the in-site PDF viewer (same tab), not a new browser tab.
    await companion.click();
    await expect(page).toHaveURL(new RegExp(`${viewHref}$`));
    await expect(page.locator(".fcai-pdf-viewer")).toBeVisible();
    await expect(page.getByRole("link", { name: "Back to exam setup" }).first()).toBeVisible();
  }
});
