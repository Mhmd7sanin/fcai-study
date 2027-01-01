import { test, expect } from "@playwright/test";

test("OS gallery lists only the CPU scheduling visualizer", async ({ page }) => {
  await page.goto("/subjects/os/visualizers/");
  await expect(page.getByRole("heading", { name: "Visualizers" })).toBeVisible();
  await expect(page.getByRole("link", { name: /CPU Scheduling Player/ })).toBeVisible();
  // Process-states and paging players were removed (their static fence
  // diagrams in question explanations remain, but no /visualizers routes).
  await expect(page.getByRole("link", { name: /Process State Machine/ })).toHaveCount(0);
  await expect(page.getByRole("link", { name: /Paging & TLB/ })).toHaveCount(0);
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

test("scheduling chart distinguishes six processes and context-switch overhead", async ({ page }) => {
  await page.goto("/subjects/os/visualizers/os-cpu-scheduling/");
  await page.getByLabel("Playback speed").selectOption("3");
  await page.getByRole("button", { name: /Lab 4 example/ }).click();
  await page.getByRole("button", { name: "Add process" }).click();
  await page.getByRole("button", { name: "Run FCFS", exact: true }).click();

  await expect(page.getByTestId("sched-cs")).toContainText("Context switches 5", { timeout: 20_000 });
  const legend = page.getByRole("list", { name: "Gantt chart legend" });
  await expect(legend.getByRole("listitem")).toHaveCount(7);
  await expect(legend).toContainText("CS · context-switch overhead");
  await expect(legend.getByRole("listitem").nth(5).locator("span")).toHaveCSS(
    "background-color",
    "rgb(112, 66, 160)",
  );

  const switchBlock = page.locator('[data-segment-variant="context-switch"]').first();
  await expect(switchBlock).toHaveClass(/bg-zinc-900/);
  await expect(switchBlock).toHaveText("CS");
  await expect(switchBlock).toHaveAttribute("style", /repeating-linear-gradient/);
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

test("coa cache: access misses then hits inside the same block", async ({ page }) => {
  await page.goto("/subjects/coa/visualizers/coa-cache/");
  await page.getByRole("button", { name: "Access" }).click();
  await expect(page.getByTestId("viz-narration")).toContainText(/Miss|loaded into way/);
  await page.getByLabel(/Byte address/).fill("71");
  await page.getByRole("button", { name: "Access" }).click();
  await expect(page.getByTestId("viz-narration")).toContainText(/Hit in set/, { timeout: 15_000 });
});
