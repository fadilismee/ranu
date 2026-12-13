// Playwright + axe-core audit (playwright-skill + accessibility-skill, run locally instead of LambdaTest cloud)
const { chromium } = require('playwright');
const { AxeBuilder } = require('@axe-core/playwright');
const fs = require('fs');
const path = require('path');

const OUT = path.join(__dirname, 'out');
fs.mkdirSync(OUT, { recursive: true });

const DASH = 'http://localhost:5176';
const pages = [
  '/dashboard/overview',
  '/dashboard/programs',
  '/dashboard/donations',
  '/dashboard/competitions',
  '/dashboard/advocacy',
  '/dashboard/students',
  '/dashboard/system-control',
  // leftover template routes (should not exist in product)
  '/dashboard/billing',
  '/dashboard/kanban',
  '/dashboard/product',
  '/dashboard/users',
  '/dashboard/ai-chat',
  '/dashboard/workspaces'
];

(async () => {
  const browser = await chromium.launch({
    executablePath: process.env.LOCALAPPDATA + '\\ms-playwright\\chromium-1228\\chrome-win64\\chrome.exe'
  });
  const summary = { dashboard: [], roleChecks: {}, app: {} };

  for (const role of ['admin', 'mahasiswa']) {
    const ctx = await browser.newContext({ viewport: { width: 1366, height: 900 } });
    await ctx.addInitScript((r) => {
      localStorage.setItem('ranu_portal_account_id', r === 'admin' ? 'acc-admin-1' : 'acc-mhs-1');
    }, role);
    const page = await ctx.newPage();
    const errors = [];
    page.on('pageerror', (e) => errors.push(`pageerror: ${e.message}`));
    page.on('console', (m) => { if (m.type() === 'error') errors.push(`console: ${m.text().slice(0, 200)}`); });
    page.on('response', (r) => { if (r.status() >= 500 && r.url().includes('5175')) errors.push(`HTTP ${r.status()} ${r.url()}`); });

    const list = role === 'admin' ? pages : ['/dashboard/overview', '/dashboard/programs', '/dashboard/advocacy', '/dashboard/students', '/dashboard/system-control'];
    for (const p of list) {
      errors.length = 0;
      const t0 = Date.now();
      let status = 0;
      try {
        const resp = await page.goto(DASH + p, { waitUntil: 'networkidle', timeout: 45000 });
        status = resp ? resp.status() : 0;
      } catch (e) { errors.push(`goto: ${e.message.slice(0, 120)}`); }
      await page.waitForTimeout(1200);
      const loadMs = Date.now() - t0;
      const bodyText = (await page.locator('body').innerText().catch(() => '')).slice(0, 4000);
      const slug = `${role}_${p.replace(/\//g, '_')}`;
      await page.screenshot({ path: path.join(OUT, `${slug}.png`), fullPage: false });

      if (role === 'admin') {
        let axe = { violations: [] };
        try {
          axe = await new AxeBuilder({ page }).withTags(['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa']).analyze();
        } catch (e) { errors.push(`axe: ${e.message.slice(0, 100)}`); }
        summary.dashboard.push({
          page: p,
          status,
          loadMs,
          errors: [...new Set(errors)].slice(0, 6),
          axe: axe.violations.map((v) => ({ id: v.id, impact: v.impact, nodes: v.nodes.length, help: v.help }))
        });
      } else {
        summary.roleChecks[p] = {
          status,
          showsAdminBlock: /Halaman Khusus Role Admin/.test(bodyText),
          showsDeleteButtons: await page.locator('button:has(svg.tabler-icon-trash)').count(),
          showsChronology: /Kronologi|kronologi/.test(bodyText),
          hasModeAdminToggle: /Mode Admin/.test(bodyText),
          errors: [...new Set(errors)].slice(0, 4)
        };
      }
    }
    await ctx.close();
  }

  // Ranu Flutter web preview: load, console errors, mobile viewport screenshot, semantics availability
  const actx = await browser.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 2, isMobile: true, hasTouch: true });
  const ap = await actx.newPage();
  const appErr = [];
  ap.on('pageerror', (e) => appErr.push(`pageerror: ${e.message.slice(0, 160)}`));
  ap.on('console', (m) => { if (m.type() === 'error') appErr.push(`console: ${m.text().slice(0, 160)}`); });
  const reqFail = [];
  ap.on('response', (r) => { if (r.status() >= 400) reqFail.push(`${r.status()} ${r.url().slice(0, 120)}`); });
  const t0 = Date.now();
  await ap.goto('http://localhost:5174/', { waitUntil: 'networkidle', timeout: 60000 }).catch((e) => appErr.push(e.message));
  await ap.waitForTimeout(4000);
  const appLoadMs = Date.now() - t0;
  await ap.screenshot({ path: path.join(OUT, 'app_mobile_390.png') });
  // count requests during 20s idle to measure polling
  let pollCount = 0;
  ap.on('request', (r) => { if (r.url().includes('public-feed')) pollCount++; });
  await ap.waitForTimeout(20000);
  const transfer = await ap.evaluate(() => performance.getEntriesByType('resource').reduce((a, e) => a + (e.transferSize || 0), 0));
  summary.app = {
    loadMs: appLoadMs,
    totalTransferKB: Math.round(transfer / 1024),
    publicFeedRequestsIn20s: pollCount,
    errors: [...new Set(appErr)].slice(0, 8),
    failedRequests: [...new Set(reqFail)].slice(0, 10)
  };
  await actx.close();
  await browser.close();

  fs.writeFileSync(path.join(OUT, 'summary.json'), JSON.stringify(summary, null, 2));
  console.log(JSON.stringify(summary, null, 2));
})();
