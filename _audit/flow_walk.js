// Exploratory Flutter-web flow walker (playwright-skill). Enables Flutter semantics so the canvas exposes ARIA nodes.
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');

const OUT = path.join(__dirname, 'flow');
fs.mkdirSync(OUT, { recursive: true });
const stepsArg = process.argv[2] || '[]';
const steps = stepsArg.endsWith('.json') ? JSON.parse(fs.readFileSync(path.join(__dirname, stepsArg), 'utf8')) : JSON.parse(stepsArg);
const tag = process.argv[3] || 'run';

(async () => {
  const browser = await chromium.launch({ executablePath: process.env.LOCALAPPDATA + '\\ms-playwright\\chromium-1228\\chrome-win64\\chrome.exe' });
  const ctx = await browser.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 1, isMobile: true, hasTouch: true, storageState: fs.existsSync(path.join(__dirname, 'app_state.json')) ? path.join(__dirname, 'app_state.json') : undefined });
  const page = await ctx.newPage();
  await page.goto('http://localhost:5174/', { waitUntil: 'networkidle', timeout: 60000 });
  await page.waitForTimeout(3500);
  // enable semantics
  await page.evaluate(() => {
    const ph = document.querySelector('flt-semantics-placeholder');
    if (ph) ph.click();
  });
  await page.waitForTimeout(1200);

  const dump = async (name) => {
    await page.screenshot({ path: path.join(OUT, `${tag}_${name}.png`) });
    const nodes = await page.evaluate(() =>
      Array.from(document.querySelectorAll('flt-semantics [role], flt-semantics[role], flt-semantics input, flt-semantics textarea, flt-semantics span'))
        .map((n) => ({ role: n.getAttribute('role') || n.tagName.toLowerCase(), label: (n.getAttribute('aria-label') || n.textContent || '').replace(/\s+/g, ' ').trim().slice(0, 70) }))
        .filter((n) => n.label)
    );
    const uniq = [];
    const seen = new Set();
    for (const n of nodes) { const k = n.role + '|' + n.label; if (!seen.has(k)) { seen.add(k); uniq.push(n); } }
    fs.writeFileSync(path.join(OUT, `${tag}_${name}.json`), JSON.stringify(uniq, null, 1));
    return uniq;
  };

  let i = 0;
  const log = [];
  log.push({ step: 'start', nodes: (await dump(`${String(i).padStart(2, '0')}_start`)).length });
  for (const s of steps) {
    i++;
    try {
      if (s.action === 'click') {
        const loc = page.locator(`flt-semantics[role="button"], flt-semantics [role="button"], flt-semantics[role="link"], flt-semantics[role="tab"], flt-semantics[role="checkbox"], flt-semantics[role="radio"], flt-semantics[role="switch"], flt-semantics, flt-semantics span`).filter({ hasText: s.label }).last();
        let target = loc;
        if ((await loc.count()) === 0) target = page.locator(`[aria-label*="${s.label}"]`).first();
        await target.click({ timeout: 5000, force: true });
      } else if (s.action === 'type_at') {
        const target = page.locator(`flt-semantics, input, textarea`).filter({ hasText: s.label }).last();
        await target.click({ timeout: 5000, force: true });
        await page.waitForTimeout(300);
        await page.keyboard.type(s.value, { delay: 20 });
      } else if (s.action === 'fill') {
        const inputs = page.locator('flt-semantics input, flt-semantics textarea, input, textarea');
        await inputs.nth(s.index || 0).fill(s.value, { timeout: 5000 });
      } else if (s.action === 'scroll') {
        await page.mouse.wheel(0, s.value || 600);
      } else if (s.action === 'wait') {
        await page.waitForTimeout(s.value || 1500);
      }
      await page.waitForTimeout(s.after || 1600);
      const nodes = await dump(`${String(i).padStart(2, '0')}_${(s.name || s.label || s.action).replace(/[^a-z0-9]+/gi, '_').slice(0, 30)}`);
      log.push({ step: s.name || s.label || s.action, ok: true, nodes: nodes.length });
    } catch (e) {
      log.push({ step: s.name || s.label || s.action, ok: false, err: e.message.split('\n')[0].slice(0, 140) });
      await dump(`${String(i).padStart(2, '0')}_FAIL_${(s.name || s.label || s.action).replace(/[^a-z0-9]+/gi, '_').slice(0, 30)}`);
    }
  }
  if (process.argv[4] === 'save') await ctx.storageState({ path: path.join(__dirname, 'app_state.json') });
  console.log(JSON.stringify(log, null, 1));
  await browser.close();
})();
