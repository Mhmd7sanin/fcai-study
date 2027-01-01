import { test, expect, type Page } from "@playwright/test";

const TEXTBOOK = "/subjects/coa/materials/textbook/";
const STORAGE_KEY = "fcai-study:study-time:v1:coa:material:textbook";

function parseClock(text: string): number {
  const m = text.match(/(\d+):(\d{2})(?::(\d{2}))?/);
  if (!m) return -1;
  if (m[3] !== undefined) return Number(m[1]) * 3600 + Number(m[2]) * 60 + Number(m[3]);
  return Number(m[1]) * 60 + Number(m[2]);
}

async function barSeconds(page: Page): Promise<number> {
  const text = await page.getByTestId("study-timer-bar").innerText();
  return parseClock(text);
}

async function waitForSeconds(page: Page, atLeast: number, timeoutMs = 15_000) {
  await expect
    .poll(async () => barSeconds(page), { timeout: timeoutMs })
    .toBeGreaterThanOrEqual(atLeast);
}

test("study timer counts on the PDF page, pauses when hidden, and aggregates across reloads", async ({ page }) => {
  await page.goto(TEXTBOOK);
  const bar = page.getByTestId("study-timer-bar");
  await expect(bar).toBeVisible();
  await expect(bar).toContainText("Study time on this PDF");

  // The bar sits ABOVE the viewer region, never overlaid on the document.
  const barBox = await bar.boundingBox();
  const viewerBox = await page.getByRole("region", { name: /PDF viewer/ }).boundingBox();
  expect(barBox).not.toBeNull();
  expect(viewerBox).not.toBeNull();
  expect(barBox!.y + barBox!.height).toBeLessThanOrEqual(viewerBox!.y + 2);

  // EmbedPDF's floating page-controls chip must never appear over the document
  // (disabled at the schema level + CSS fallback). Navigation lives in our
  // header strip above the viewer instead.
  const pageNav = page.getByTestId("pdf-page-nav");
  await expect(pageNav).toBeVisible();
  const navBox = await pageNav.boundingBox();
  expect(navBox!.y + navBox!.height).toBeLessThanOrEqual(viewerBox!.y + 2);
  await page.mouse.move(viewerBox!.x + viewerBox!.width / 2, viewerBox!.y + viewerBox!.height / 2);
  await page.mouse.wheel(0, 1500);
  await page.waitForTimeout(700);
  await expect(page.locator('[data-overlay-id="page-controls"]')).toBeHidden();

  // The header control actually navigates: Next advances the page input.
  const pageInput = page.getByLabel("Page number");
  await expect.poll(async () => pageInput.inputValue(), { timeout: 20_000 }).toMatch(/^\d+$/);
  const before = Number(await pageInput.inputValue());
  await page.getByRole("button", { name: "Next page" }).click();
  await expect
    .poll(async () => Number(await pageInput.inputValue()), { timeout: 10_000 })
    .toBeGreaterThan(before);

  await waitForSeconds(page, 2);
  const beforeHide = await barSeconds(page);

  // Simulate switching away: document becomes hidden.
  await page.evaluate(() => {
    Object.defineProperty(document, "visibilityState", { value: "hidden", configurable: true });
    document.dispatchEvent(new Event("visibilitychange"));
  });
  await page.waitForTimeout(2600);
  const whileHidden = await barSeconds(page);
  expect(whileHidden).toBeLessThanOrEqual(beforeHide + 1); // paused (<=1s boundary tick)
  await expect(bar).toContainText("Paused");

  // Return: visible again + window focus resumes counting.
  await page.evaluate(() => {
    Object.defineProperty(document, "visibilityState", { value: "visible", configurable: true });
    document.dispatchEvent(new Event("visibilitychange"));
    window.dispatchEvent(new Event("focus"));
  });
  await waitForSeconds(page, whileHidden + 2);
  await expect(bar).toContainText("Counting");

  // Hide once more to force a flush, then verify persistence across reload.
  await page.evaluate(() => {
    Object.defineProperty(document, "visibilityState", { value: "hidden", configurable: true });
    document.dispatchEvent(new Event("visibilitychange"));
  });
  await page.waitForTimeout(300);
  const stored = await page.evaluate((key) => {
    const raw = window.localStorage.getItem(key);
    return raw ? (JSON.parse(raw) as { seconds: number }).seconds : -1;
  }, STORAGE_KEY);
  expect(stored).toBeGreaterThanOrEqual(whileHidden);

  await page.reload();
  await expect(bar).toBeVisible();
  await waitForSeconds(page, Math.max(stored - 1, 0));

  // Back on the materials index, the textbook card carries the aggregated
  // total; unopened PDFs show no badge.
  await page.goto("/subjects/coa/materials/");
  const badges = page.getByTestId("study-time-badge");
  await expect(badges).toHaveCount(1);
  const badgeSeconds = parseClock(await badges.first().innerText());
  expect(badgeSeconds).toBeGreaterThanOrEqual(stored - 1);
});

test("each PDF keeps its own independent study-time total", async ({ page }) => {
  await page.goto("/subjects/coa/materials/lec-01/");
  await expect(page.getByTestId("study-timer-bar")).toBeVisible();
  const fresh = await barSeconds(page);
  expect(fresh).toBeLessThanOrEqual(1); // a different document starts from zero

  await page.goto(TEXTBOOK);
  await expect(page.getByTestId("study-timer-bar")).toBeVisible();
  // The textbook total from the previous test's browser profile is separate;
  // in THIS fresh context it must also start near zero (no cross-talk).
  const textbook = await barSeconds(page);
  expect(textbook).toBeLessThanOrEqual(2);
});
