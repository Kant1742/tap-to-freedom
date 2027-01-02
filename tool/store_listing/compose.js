// Turns the game's screens into the Google Play images in docs/store_listing.
//   flutter test tool/screenshots_test.dart
//   node tool/store_listing/compose.js      (needs Playwright)
// In Russian, into docs/store_listing/ru:
//   flutter test --dart-define=LANGUAGE=ru tool/screenshots_test.dart
//   node tool/store_listing/compose.js ru
const { chromium } = require('playwright');
const { mkdirSync } = require('fs');
const { join } = require('path');

(async () => {
  const ru = process.argv[2] === 'ru';
  const out = join(__dirname, '../../docs/store_listing', ru ? 'ru' : '');
  mkdirSync(out, { recursive: true });
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1080, height: 1920 } });
  await page.goto(`file://${join(__dirname, 'compose.html')}${ru ? '?ru' : ''}`);
  await page.evaluate(() => document.fonts.ready);
  for (const section of await page.$$('section')) {
    const id = await section.getAttribute('id');
    await section.screenshot({ path: join(out, `${id}.png`) });
  }
  await browser.close();
})();
