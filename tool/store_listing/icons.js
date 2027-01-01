// Draws the app icon for Google Play, Android, iOS and the web.
//   flutter test tool/screenshots_test.dart
//   node tool/store_listing/icons.js      (needs Playwright)
const { chromium } = require('playwright');
const { readFileSync, readdirSync, mkdirSync, writeFileSync } = require('fs');
const { join } = require('path');

const root = join(__dirname, '../..');
const data = (path, type) =>
  `data:${type};base64,${readFileSync(join(root, path)).toString('base64')}`;
const boy = data('build/store_listing/raw/large character 0.png', 'image/png');
const font = data('assets/fonts/Nunito.ttf', 'font/ttf');

// All positions are in a 512 wide icon.
const figure = (width, top) =>
  `<img src="${boy}" style="position:absolute;width:${width}px;left:${256 - width / 2}px;top:${top}px">`;
const coin = (size, left, top) =>
  `<div style="position:absolute;box-sizing:border-box;left:${left}px;top:${top}px;width:${size}px;height:${size}px;
    border-radius:50%;background:#ffc62e;border:${size * 0.056}px solid #2b1b2c;color:#fff;text-align:center;
    font:1000 ${size * 0.72}px/${size * 0.873}px Nunito">$</div>`;

const square = {
  view: 512,
  art: `<div style="position:absolute;inset:0;background:radial-gradient(circle at 50% 40%,#35d48d,#0b9a5c)"></div>
    ${figure(1000, -25)}${coin(126, 360, 352)}`,
};
// Android cuts the picture to a circle or another shape and may move it, so
// it is half as large again as what is seen, and the coin sits further in.
const foreground = {
  view: 768,
  art: `<div style="position:absolute;left:128px;top:128px">${figure(880, 2)}${coin(112, 332, 334)}</div>`,
};

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage();
  const draw = async ({ view, art }, size, path) => {
    await page.setViewportSize({ width: size, height: size });
    await page.setContent(`<style>@font-face{font-family:Nunito;src:url(${font});font-weight:200 1000}
      body{margin:0;overflow:hidden}</style>
      <div style="position:absolute;width:${view}px;height:${view}px;overflow:hidden;
        transform-origin:0 0;transform:scale(${size / view})">${art}</div>`);
    await page.evaluate(() => document.fonts.ready);
    const file = join(root, path);
    mkdirSync(join(file, '..'), { recursive: true });
    writeFileSync(file, await page.screenshot({ omitBackground: true }));
  };

  await draw(square, 512, 'docs/store_listing/icon-512.png');
  await draw(square, 64, 'web/favicon.png');
  for (const size of [192, 512]) await draw(square, size, `web/icons/Icon-${size}.png`);

  const res = 'android/app/src/main/res';
  for (const [density, scale] of [['m', 1], ['h', 1.5], ['xh', 2], ['xxh', 3], ['xxxh', 4]]) {
    await draw(square, 48 * scale, `${res}/mipmap-${density}dpi/ic_launcher.png`);
    await draw(foreground, 108 * scale, `${res}/mipmap-${density}dpi/ic_launcher_foreground.png`);
  }

  const ios = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
  for (const name of readdirSync(join(root, ios))) {
    const found = name.match(/^Icon-App-([\d.]+)x[\d.]+@(\d)x\.png$/);
    if (found) await draw(square, Math.round(found[1] * found[2]), `${ios}/${name}`);
  }
  await browser.close();
})();
