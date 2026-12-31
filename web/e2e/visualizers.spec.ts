import { test, expect } from "@playwright/test";

test("OS gallery lists visualizers and opens the scheduling player", async ({ page }) => {
  await page.goto("/subjects/os/visualizers/");
  await expect(page.getByRole("heading", { name: "Visualizers" })).toBeVisible();
  await expect(page.getByRole("link", { name: /CPU Scheduling Player/ })).toBeVisible();
  await page.getByRole("link", { name: /CPU Scheduling Player/ }).click();
  await expect(page).toHaveURL(/\/subjects\/os\/visualizers\/os-cpu-scheduling\/$/);
  await expect(page.getByTestId("viz-stage")).toBeVisible();
  await expect(page.getByTestId("viz-narration")).toContainText("Set arrival and burst times");
});

test("scheduling player runs FCFS to completion with metrics", async ({ page }) => {
  await page.goto("/subjects/os/visualizers/os-cpu-scheduling/");
  await page.getByLabel("Playback speed").selectOption("3");
  await page.getByRole("button", { name: "Run FCFS", exact: true }).click();
  await expect(page.getByTestId("sched-metrics")).toBeVisible({ timeout: 20_000 });
  await expect(page.getByTestId("sched-metrics")).toContainText("8.75");
  await expect(page.getByTestId("viz-narration")).toContainText("Schedule complete");

  // Lab 4 context-switch example: CS=1, J1..J5 -> 4 switches, avg waiting 6.8.
  await page.getByRole("button", { name: /Lab 4 example/ }).click();
  await page.getByRole("button", { name: "Run FCFS", exact: true }).click();
  await expect(page.getByTestId("sched-cs")).toContainText("Context switches 4", { timeout: 20_000 });
  await expect(page.getByTestId("sched-metrics")).toContainText("6.80");
});

test("visualizer report dialog attaches the current step context", async ({ page }) => {
  await page.goto("/subjects/os/visualizers/os-cpu-scheduling/");
  await page.getByLabel("Playback speed").selectOption("3");
  await page.getByRole("button", { name: "Run FCFS", exact: true }).click();
  await page.getByTestId("sched-metrics").waitFor({ timeout: 20_000 });
  await page.getByRole("button", { name: /Report an issue with visualizer os-cpu-scheduling/ }).click();
  await expect(page.getByText("os-cpu-scheduling")).toBeVisible();
  await expect(page.getByText(/step \d+\/\d+ · sched\./)).toBeVisible();
  await page.getByLabel("Issue type").selectOption("Visualizer Bug (Playback/Controls/Input)");
  await expect(page.getByLabel("Steps to reproduce")).toBeVisible();
  await page.getByRole("button", { name: "Cancel" }).click();
});

test("paging translator walks the table and forms physical address 102", async ({ page }) => {
  await page.goto("/subjects/os/visualizers/os-paging/");
  await page.getByRole("button", { name: "Translate" }).click();
  await expect(page.getByText("physical 102")).toBeVisible({ timeout: 15_000 });
  await expect(page.getByTestId("viz-narration")).toContainText("Physical address 102");
});

test("process states: admit then dispatch moves P1 New → Ready → Running", async ({ page }) => {
  await page.goto("/subjects/os/visualizers/os-process-states/");
  await page.getByRole("button", { name: "Admitted", exact: true }).click();
  await expect(page.getByTestId("viz-narration")).toContainText("P1: New → Ready");
  await page.getByRole("button", { name: "Scheduler dispatch", exact: true }).click();
  await expect(page.getByTestId("viz-narration")).toContainText("P1: Ready → Running");
});

test("coa cache: access misses then hits inside the same block", async ({ page }) => {
  await page.goto("/subjects/coa/visualizers/coa-cache/");
  await page.getByRole("button", { name: "Access" }).click();
  await expect(page.getByTestId("viz-narration")).toContainText(/Miss|loaded into way/);
  await page.getByLabel(/Byte address/).fill("71");
  await page.getByRole("button", { name: "Access" }).click();
  await expect(page.getByTestId("viz-narration")).toContainText(/Hit in set/, { timeout: 15_000 });
});
