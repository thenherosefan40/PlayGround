#!/usr/bin/env bash
set -euo pipefail
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PROJECT_DIR"
run() { /usr/bin/time -p "$@"; }
: "${CAPTURE_URL:?Set CAPTURE_URL to the exact public preview URL.}"
: "${CAPTURE_DIR:?Set CAPTURE_DIR to the evidence output directory.}"
run mkdir -p "$CAPTURE_DIR"
run node <<'NODE'
const fs = require('node:fs');
const path = require('node:path');
const { createRequire } = require('node:module');
(async () => {
  const runtime = path.join(process.env.HOME, '.local/share/omgithub-playwright');
  const require = createRequire(path.join(runtime, 'package.json'));
  let chromium, config;
  try {
    ({ chromium } = require('playwright'));
    const configFile = path.join(runtime, process.platform === 'darwin' ? 'metal.json' : 'linux.json');
    config = JSON.parse(fs.readFileSync(configFile, 'utf8'));
  } catch (error) {
    console.error(`Browser setup unavailable: ${error.message}`);
    process.exitCode = 75;
    return;
  }
  if (process.platform === 'linux') {
    try { process.env.DISPLAY ||= ':' + fs.readFileSync(path.join(runtime, 'display'), 'utf8').trim(); }
    catch (error) { console.error(`Browser display unavailable: ${error.message}`); process.exitCode = 75; return; }
  }
  let requested;
  try { requested = new URL(process.env.CAPTURE_URL); }
  catch { console.error('CAPTURE_URL must be an absolute URL.'); process.exitCode = 1; return; }
  if (!['http:', 'https:'].includes(requested.protocol)) { console.error('CAPTURE_URL must use HTTP or HTTPS.'); process.exitCode = 1; return; }
  let browser;
  try {
    browser = await chromium.launch({ ...config.browser.launchOptions, timeout: 30000 });
    for (const [name, width, height, mobile] of [
      ['desktop', 1280, 800, false],
      ['mobile', 390, 844, true],
    ]) {
      const page = await browser.newPage({ viewport: { width, height }, isMobile: mobile, hasTouch: mobile });
      const pageErrors = [];
      page.on('pageerror', error => pageErrors.push(error.message));
      let response;
      try {
        response = await page.goto(process.env.CAPTURE_URL, { waitUntil: 'load', timeout: 45000 });
      } catch (error) {
        console.error(`Navigation failed (${name}): ${error.message}`);
        process.exitCode = 75;
        await page.close().catch(() => {});
        break;
      }
      if (!response || !response.ok()) {
        const status = response?.status();
        console.error(`Preview returned HTTP ${status ?? 'no response'} (${name}).`);
        process.exitCode = status && status < 500 && status !== 408 && status !== 429 ? 1 : 75;
        await page.close().catch(() => {});
        break;
      }
      try {
        await page.locator('body').waitFor({ state: 'visible', timeout: 15000 });
        await page.waitForFunction(() => document.documentElement.dataset.appReady === 'true' || document.body.dataset.appReady === 'true' || (() => { const c = document.querySelector('canvas'); return !!c && c.width > 0 && c.height > 0; })(), null, { timeout: 15000 });
        await page.evaluate(() => document.fonts.ready);
        await page.waitForTimeout(700);
        const rendered = await page.evaluate(() => {
          const c = document.querySelector('canvas');
          if (!c) return document.body.innerText.trim().length > 0;
          const cx = c.getContext('2d');
          if (!cx || !c.width || !c.height) return false;
          const pixels = cx.getImageData(Math.floor(c.width / 2), Math.floor(c.height / 2), 1, 1).data;
          return pixels[3] > 0 && document.body.innerText.trim().length > 0;
        });
        if (!rendered) throw new Error('Page loaded but its visible app did not render.');
        if (pageErrors.length) throw new Error(`Page runtime error: ${pageErrors.join('; ')}`);
        await page.screenshot({ path: path.join(process.env.CAPTURE_DIR, `final-${name}.png`), fullPage: false, timeout: 30000 });
        console.log(`Captured ${name} (${width}x${height}) at ${process.env.CAPTURE_URL}`);
      } catch (error) {
        console.error(`Capture/render defect (${name}): ${error.message}`);
        process.exitCode = 1;
        await page.close().catch(() => {});
        break;
      }
      await page.close();
    }
  } catch (error) {
    console.error(`Browser infrastructure failure: ${error.message}`);
    process.exitCode = 75;
  } finally {
    if (browser) await browser.close().catch(error => { console.error(`Browser close failed: ${error.message}`); process.exitCode ||= 75; });
  }
})().catch(error => { console.error(error); process.exitCode = 1; });
NODE
