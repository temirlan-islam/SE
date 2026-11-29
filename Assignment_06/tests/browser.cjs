"use strict";
const fs = require("node:fs");
const path = require("node:path");
const { pathToFileURL } = require("node:url");
const { chromium } = require("playwright");
const root = path.resolve(__dirname, "..");
const mode = process.argv[2] || "common";
const location = process.argv[3] || "code";
const outputDir = process.argv[4] || path.join(root, "evidence");
const target = pathToFileURL(path.join(root, location, "index.html")).href;

async function main() {
  const installed = process.env.CHROME_PATH ||
    (process.env.LOCALAPPDATA && path.join(process.env.LOCALAPPDATA, "Google", "Chrome", "Application", "chrome.exe"));
  const options = installed && fs.existsSync(installed) ? { executablePath: installed } : {};
  const browser = await chromium.launch({ ...options, headless: true, args: ["--disable-crashpad", "--disable-gpu"] });
  try {
    fs.mkdirSync(outputDir, { recursive: true });
    const context = await browser.newContext({ viewport: { width: 1060, height: 674 }, deviceScaleFactor: 1.25 });
    const page = await context.newPage();
    const pageErrors = [], remoteRequests = [];
    page.on("pageerror", error => pageErrors.push(error.message));
    page.on("request", request => {
      if (/^https?:/.test(request.url())) remoteRequests.push(request.url());
    });
    await page.goto(target);
    const item = page.locator("#item"), quantity = page.locator("#quantity");
    const message = page.locator("#message");
    const submit = page.getByRole("button", { name: "Check stock" });
    async function check(code, units) {
      await item.fill(code);
      await quantity.fill(units);
      await submit.click();
      return message.innerText();
    }
    const rows = [];
    const inventoryBefore = await page.locator("#catalog").innerText();
    const start = performance.now();
    if (mode === "common") {
      const cases = JSON.parse(fs.readFileSync(path.join(__dirname, "cases.json"), "utf8"));
      for (const test of cases) {
        const observed = await check(test.item, test.quantity);
        rows.push({ id: test.id, observed, pass: observed === test.expected });
        if (test.id === "T01" || test.id === "T11") {
          const filename = test.id === "T01" ? "web-available.png" : "web-pending.png";
          await page.screenshot({ path: path.join(outputDir, filename) });
        }
      }
    } else if (mode === "review") {
      async function record(id, observed, expected) {
        rows.push({ id, observed, expected, pass: observed === expected });
      }
      await check("CAM", "4");
      await quantity.fill("9");
      await record("R1 edit quantity", await message.innerText(), "Request changed. Check stock again.");
      await check("CAM", "4");
      await item.fill("MIC");
      await record("R1 edit item", await message.innerText(), "Request changed. Check stock again.");
      await record("R2 nonbreaking spaces", await check("CAM", "\u00a04\u00a0"), "Enter a whole number from 1 to 99.");
      await record("R2 tabs", await check("CAM", "\t4\t"), "Enter a whole number from 1 to 99.");
      await record("R2 non-ASCII letter", await check("M\u0131C", "1"), "Enter a listed item code.");
      const fallback = await browser.newContext({ javaScriptEnabled: false });
      try {
        const off = await fallback.newPage();
        await off.goto(target);
        await record("R3 scripts disabled", await off.getByRole("button").isDisabled() &&
          (await off.locator("#message").innerText()).includes("JavaScript"), true);
      } finally { await fallback.close(); }
      await record("R6 plain angle-bracket label", await check("<camera>", "4"), "Enter a listed item code.");
      await record("R7 first request", await check("CAM", "4"), "Available. 4 left.");
      await record("R7 repeated request", await check("CAM", "4"), "Available. 4 left.");
    } else { throw Error("Use common or review."); }
    const elapsedSeconds = (performance.now() - start) / 1000;
    const inventoryUnchanged = inventoryBefore === await page.locator("#catalog").innerText();
    const result = { engine: "Google Chrome / Playwright", version: browser.version(),
      playwright: require("playwright/package.json").version, mode, location,
      elapsedSeconds, inventoryUnchanged, pageErrors, remoteRequests, rows };
    const label = location === "code" ? "final" : "before";
    fs.writeFileSync(path.join(outputDir, "browser-" + mode + "-" + label + ".json"), JSON.stringify(result, null, 2));
    console.log(result.engine, result.version, mode, label, rows.filter(row => row.pass).length + "/" + rows.length,
      elapsedSeconds.toFixed(2) + " s", "unchanged=" + inventoryUnchanged);
    if (label === "final" && (!inventoryUnchanged || pageErrors.length || remoteRequests.length || rows.some(row => !row.pass))) process.exitCode = 1;
  } finally { await browser.close(); }
}
main().catch(error => { console.error(error.message); process.exitCode = 1; });
