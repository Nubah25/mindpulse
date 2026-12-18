import { expect, test, type Page } from '@playwright/test';
import AxeBuilder from '@axe-core/playwright';
import { freshPatient } from './helpers';

/**
 * Accessibility (spec §11: large touch targets, calm colours, dark mode, screen-reader labels).
 * Every page is scanned with axe against WCAG 2.2 A + AA (incl. 24×24 px touch targets), in light and dark mode.
 */
const ADMIN = { email: 'admin@mindpulse.dev', password: process.env.E2E_ADMIN_PASSWORD ?? 'MindPulse!2026' };
const REVIEWER = { email: 'reviewer@mindpulse.dev', password: process.env.E2E_REVIEWER_PASSWORD ?? 'MindPulse!2026' };
const PATIENT = { email: 'ayesha@demo.mindpulse.dev', password: 'MindPulse!2026' };

const PATIENT_PAGES = ['/app', '/app/weekly-progress', '/app/weekly-progress/start', '/app/journal', '/app/chat', '/app/safebox', '/app/games', '/app/music', '/app/music?tab=library&lib=songs', '/app/music?tab=library&lib=playlists', '/app/music?tab=library&lib=recent', '/app/medicine', '/app/reports', '/app/monthly', '/app/settings', '/app/support'];
const ADMIN_PAGES = ['/admin', '/admin/questions', '/admin/games', '/admin/music', '/admin/medicine', '/admin/crisis', '/admin/analytics', '/admin/moderation', '/admin/models', '/admin/audit'];
const REVIEWER_PAGES = ['/admin/medicine', '/admin/prescriptions'];

type Finding = { page: string; theme: string; id: string; impact: string | null | undefined; help: string; nodes: number; targets: string[] };

async function scan(page: Page, path: string, theme: 'light' | 'dark'): Promise<Finding[]> {
  await page.evaluate((t) => localStorage.setItem('mp.theme', t), theme);
  await page.goto(path);
  await page.waitForLoadState('networkidle');
  await expect(page.locator('main, [role="main"], body').first()).toBeVisible();
  await page.waitForTimeout(300); // let transitions settle so contrast is measured on final colours
  const r = await new AxeBuilder({ page }).withTags(['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa', 'wcag22aa']).analyze();
  return r.violations.map((v) => ({ page: path, theme, id: v.id, impact: v.impact, help: v.help, nodes: v.nodes.length, targets: v.nodes.slice(0, 3).map((n) => n.target.join(' ')) }));
}

async function login(page: Page, who: { email: string; password: string }) {
  await page.goto('/login');
  await page.getByLabel('Email').fill(who.email);
  await page.getByLabel('Password', { exact: true }).fill(who.password);
  await page.getByRole('button', { name: 'Sign in' }).click();
  await page.waitForURL(/\/(app|admin)/);
}

function report(findings: Finding[]) {
  for (const f of findings) console.log(`[a11y] ${f.theme.padEnd(5)} ${f.page.padEnd(20)} ${f.impact?.padEnd(8)} ${f.id} ×${f.nodes} — ${f.help} | ${f.targets.join(' ; ')}`);
}

test.describe.configure({ timeout: 300_000 });

for (const theme of ['light', 'dark'] as const) {
  test(`public pages have no WCAG 2.2 AA violations (${theme})`, async ({ page }) => {
    await page.goto('/login');
    const all = [...(await scan(page, '/login', theme)), ...(await scan(page, '/register', theme)), ...(await scan(page, '/download', theme))];
    report(all);
    expect(all).toEqual([]);
  });

  test(`patient pages have no WCAG 2.2 AA violations (${theme})`, async ({ page }) => {
    await login(page, PATIENT);
    const all: Finding[] = [];
    for (const p of PATIENT_PAGES) all.push(...(await scan(page, p, theme)));
    report(all);
    expect(all).toEqual([]);
  });

  test(`music in Bangla has no WCAG 2.2 AA violations (${theme})`, async ({ page }) => {
    await freshPatient(page, 'a11y-bn');
    await page.evaluate(() => localStorage.setItem('mp.lang', 'bn'));
    const all: Finding[] = [];
    for (const p of ['/app/music', '/app/music?tab=library&lib=songs', '/app/music?tab=library&lib=playlists', '/app/music?tab=library&lib=recent']) {
      all.push(...(await scan(page, p, theme)));
      await expect(page.locator('html')).toHaveAttribute('lang', 'bn');
      // Nothing untranslated: no raw keys or unfilled placeholders on the page.
      expect(await page.locator('main').innerText()).not.toMatch(/music\.[a-z]|\{\{/);
    }
    report(all);
    expect(all).toEqual([]);
  });

  // A brand-new patient always gets songs (the demo patient may have support showing instead), and the
  // mini-player and full player are scanned while music plays.
  test(`music with songs and the player has no WCAG 2.2 AA violations (${theme})`, async ({ page }) => {
    await freshPatient(page, 'a11y-music');
    const all = [...(await scan(page, '/app/music', theme)), ...(await scan(page, '/app/music?tab=playlists', theme))];
    await page.goto('/app/music');
    await page.getByRole('button', { name: /Play all/ }).click();
    await page.getByRole('button', { name: /^Open the player/ }).waitFor();
    const mini = await new AxeBuilder({ page }).withTags(['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa', 'wcag22aa']).analyze();
    await page.getByRole('button', { name: /^Open the player/ }).click();
    await page.getByRole('dialog', { name: 'Now playing' }).waitFor();
    await page.waitForTimeout(300);
    const full = await new AxeBuilder({ page }).withTags(['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa', 'wcag22aa']).analyze();
    for (const [where, r] of [['/app/music (playing)', mini], ['/app/music (full player)', full]] as const) {
      all.push(...r.violations.map((v) => ({ page: where, theme, id: v.id, impact: v.impact, help: v.help, nodes: v.nodes.length, targets: v.nodes.slice(0, 3).map((n) => n.target.join(' ')) })));
    }
    report(all);
    expect(all).toEqual([]);
  });

  test(`staff pages have no WCAG 2.2 AA violations (${theme})`, async ({ page, browser }) => {
    await login(page, ADMIN);
    const all: Finding[] = [];
    for (const p of ADMIN_PAGES) all.push(...(await scan(page, p, theme)));
    const reviewer = await (await browser.newContext()).newPage();
    await login(reviewer, REVIEWER);
    for (const p of REVIEWER_PAGES) all.push(...(await scan(reviewer, p, theme)));
    report(all);
    expect(all).toEqual([]);
  });
}
