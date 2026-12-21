import { expect, test } from "@playwright/test";

test("all six models load with four wheel nodes", async ({ page }) => {
  await page.goto("/");

  for (let index = 0; index < 6; index += 1) {
    await page.locator(`.candidate-card[data-index="${index}"]`).click();
    await expect(page.locator("#viewer-status")).toHaveClass(/hidden/);
    await expect(page.locator("#metric-wheels")).toHaveText("4");
  }
});

test("the latest rapid selection wins when an earlier model loads slowly", async ({ page }) => {
  await page.route("**/models/zuujis-quickstep.glb", async (route) => {
    await new Promise((resolve) => setTimeout(resolve, 700));
    await route.continue();
  });
  await page.goto("/");
  await expect(page.locator("#viewer-status")).toHaveClass(/hidden/);

  await page.locator('.candidate-card[data-index="3"]').click();
  await page.locator('.candidate-card[data-index="5"]').click();

  await expect(page.locator("#model-name")).toHaveText("Broadside");
  await expect(page.locator('.candidate-card[data-index="5"]')).toHaveClass(/active/);
  await page.waitForTimeout(900);
  await expect(page.locator("#model-name")).toHaveText("Broadside");
});

test("decision state persists and is exposed accessibly", async ({ page }) => {
  await page.goto("/");
  await expect(page.locator("#viewer-status")).toHaveClass(/hidden/);
  await page.locator("#shortlist-model").click();
  await expect(page.locator("#shortlist-model")).toHaveAttribute("aria-pressed", "true");
  await page.reload();
  await expect(page.locator("#viewer-status")).toHaveClass(/hidden/);
  await expect(page.locator("#shortlist-model")).toHaveAttribute("aria-pressed", "true");
  await expect(page.locator('.candidate-card[data-index="0"]')).toHaveAttribute("aria-label", /Review status: shortlist/);
});

test("failed loads cannot change the decision target", async ({ page }) => {
  await page.route("**/models/zuujis-quickstep.glb", (route) => route.abort());
  await page.goto("/");
  await expect(page.locator("#viewer-status")).toHaveClass(/hidden/);
  await page.locator('.candidate-card[data-index="3"]').click();
  await expect(page.locator("#viewer-status")).toHaveText("Could not load Quickstep");
  await expect(page.locator("#approve-model")).toBeDisabled();
});

test("choosing the same car twice clears the choice", async ({ page }) => {
  await page.goto("/");
  await expect(page.locator("#viewer-status")).toHaveClass(/hidden/);
  const choose = page.locator("#approve-model");
  await choose.click();
  await expect(choose).toHaveAttribute("aria-pressed", "true");
  await choose.click();
  await expect(choose).toHaveAttribute("aria-pressed", "false");
});

test("reduced motion and keyboard controls report their real state", async ({ browser }) => {
  const context = await browser.newContext({ reducedMotion: "reduce" });
  const page = await context.newPage();
  await page.goto("/");
  await expect(page.locator("#toggle-rotate")).toHaveAttribute("aria-pressed", "false");
  await expect(page.locator("#viewer-status")).toHaveClass(/hidden/);
  const viewer = page.locator("#viewer");
  await viewer.focus();
  await expect(viewer).toBeFocused();
  const canvas = viewer.locator("canvas");
  const before = await canvas.screenshot();
  await page.keyboard.press("d");
  expect((await canvas.screenshot()).equals(before)).toBe(false);
  await expect(page.locator("#toggle-rotate")).toHaveAttribute("aria-pressed", "false");
  await context.close();
});
