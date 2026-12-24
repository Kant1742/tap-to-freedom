// Turns the game's screens into the Google Play images in docs/store_listing.
//   flutter test tool/screenshots_test.dart
//   node tool/store_listing/compose.js      (needs Playwright)
const { chromium } = require('playwright');
const { mkdirSync } = require('fs');
const { join } = require('path');

(async () => {
  const out = join(__dirname, '../../docs/store_listing');
  mkdirSync(out, { recursive: true });
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1080, height: 1920 } });
  await page.goto(`file://${join(__dirname, 'compose.html')}`);
  await page.evaluate(() => document.fonts.ready);
  for (const section of await page.$$('section')) {
    const id = await section.getAttribute('id');
    await section.screenshot({ path: join(out, `${id}.png`) });
  }
  await browser.close();
})();
