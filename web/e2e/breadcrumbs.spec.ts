import { test, expect } from "@playwright/test";

test("guide page breadcrumb walks back to the guides index", async ({ page }) => {
  await page.goto("/subjects/coa/guides/");
  await page.getByRole("link", { name: /Open|Read|View/ }).first().click();
  await expect(page).toHaveURL(/\/subjects\/coa\/guides\/[^/]+\/$/);

  const nav = page.getByRole("navigation", { name: "Breadcrumb" });
  await expect(nav.getByRole("link", { name: /FCAI Study/ })).toBeVisible();
  await expect(nav.getByRole("link", { name: "CAO" })).toBeVisible();
  await expect(nav.getByRole("link", { name: "Visual Study Guides" })).toBeVisible();
  // Current guide is the switcher button (aria-current).
  await expect(nav.locator("[aria-current='page']")).toBeVisible();

  // Section segment returns to the guides index (the "last page" up the trail).
  await nav.getByRole("link", { name: "Visual Study Guides" }).click();
  await expect(page).toHaveURL(/\/subjects\/coa\/guides\/$/);
});

test("materials current-page switcher jumps between sibling PDFs", async ({ page }) => {
  await page.goto("/subjects/coa/materials/lec-01/");
  const nav = page.getByRole("navigation", { name: "Breadcrumb" });
  const switcher = nav.locator("[aria-haspopup='menu']");
  await expect(switcher).toBeVisible();
  await switcher.click();
  const menu = page.getByRole("menu");
  await expect(menu).toBeVisible();
  await menu.getByRole("menuitem", { name: /Lecture 02/ }).click();
  await expect(page).toHaveURL(/\/subjects\/coa\/materials\/lec-02\/$/);
});

test("breadcrumb fits a phone viewport without horizontal overflow", async ({ page }) => {
  await page.setViewportSize({ width: 390, height: 844 });
  await page.goto("/subjects/coa/materials/textbook/");
  const nav = page.getByRole("navigation", { name: "Breadcrumb" });
  await expect(nav).toBeVisible();
  const overflow = await page.evaluate(() => document.documentElement.scrollWidth - window.innerWidth);
  expect(overflow).toBeLessThanOrEqual(1);
  // Middle section segment yields on phones; home icon + subject + current remain.
  await expect(nav.getByRole("link", { name: "Original Materials" })).toBeHidden();
  await expect(nav.getByRole("link", { name: "CAO" })).toBeVisible();
});
