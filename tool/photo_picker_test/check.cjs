const { chromium } = require('playwright-core');
const assert = require('node:assert/strict');

(async () => {
  const browser = await chromium.launch({ channel: 'chrome', headless: true });
  try {
    for (const mobile of [false, true]) {
      const page = await browser.newPage({
        viewport: mobile ? { width: 390, height: 844 } : { width: 1280, height: 800 },
        hasTouch: mobile,
        isMobile: mobile,
      });
      await page.goto('http://localhost:8087');
      const input = page.locator('input[type=file][aria-label="Choose product photo"]');
      await input.waitFor({ state: 'visible' });
      const [chooser] = await Promise.all([
        page.waitForEvent('filechooser', { timeout: 10000 }),
        mobile ? input.tap() : input.click(),
      ]);
      assert.equal(chooser.isMultiple(), false);
      await chooser.setFiles('assets/demo/daypack.webp');
      await page.getByRole('button', { name: 'Remove photo' }).waitFor();
      await page.close();
    }
  } finally {
    await browser.close();
  }
})().catch(error => { console.error(error); process.exitCode = 1; });
