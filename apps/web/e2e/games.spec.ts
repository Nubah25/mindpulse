import { expect, test, type Page } from '@playwright/test';
import { freshPatient } from './helpers';

// Needs the Flutter embed built into public/games (`npm run build:games`).
const shots = process.env.E2E_SHOTS;
const snap = async (page: Page, name: string) => { if (shots) await page.screenshot({ path: `${shots}/${name}.png` }); };

async function login(page: Page, email: string) {
  await page.goto('/login');
  await page.getByLabel('Email').fill(email);
  await page.getByLabel('Password').fill('MindPulse!2026');
  await page.getByRole('button', { name: 'Sign in' }).click();
  await page.waitForURL(/\/app$/);
}

async function openGame(page: Page, id: string) {
  await page.goto(`/app/games?play=${id}`);
  await expect(page.getByText('Opening the game…')).toHaveCount(0, { timeout: 60_000 });
  const f = page.frameLocator('iframe');
  // Flutter web keeps its accessibility tree off until asked; turn it on so we can use roles.
  await f.locator('flt-semantics-placeholder').evaluate((el: HTMLElement) => el.click());
  return f;
}

test.describe.configure({ timeout: 120_000 });

test('the hub lists the current games (Echoes of Joy)', async ({ page }) => {
  await login(page, 'ayesha@demo.mindpulse.dev');
  await page.goto('/app/games');
  await expect(page.getByRole('button', { name: /Echoes of Joy/ })).toBeVisible();
  await snap(page, 'g-catalogue');
});

test('an old link to a retired game lands on the hub with a gentle note, never an error', async ({ page }) => {
  await freshPatient(page, 'games');
  await page.goto('/app/games?play=a_retired_game');
  await expect(page.getByText('This game has been retired. Try one of our new ones!')).toBeVisible();
  await expect(page).toHaveURL(/\/app\/games$/);
  await expect(page.locator('iframe')).toHaveCount(0);
});

/**
 * Activates a button in the Flutter game the way assistive technology does (a click on its accessibility node).
 * Playwright's simulated mouse can land on a layer of Flutter's web accessibility overlay instead, while real
 * mouse clicks go to the game itself.
 */
const press = (f: ReturnType<Page['frameLocator']>, name: string) => f.getByRole('button', { name, exact: true }).dispatchEvent('click');

/** Leave a game through its shell: Pause → Exit (a short visit closes straight away). */
async function leave(f: ReturnType<Page['frameLocator']>) {
  await press(f, 'Pause');
  await expect(f.getByRole('button', { name: 'Exit', exact: true })).toBeVisible();
  await press(f, 'Exit');
}

test('the game runs in its shell; leaving early logs an unfinished session (batched, with a client id) and returns to the hub', async ({ page }) => {
  await freshPatient(page, 'games');
  const f = await openGame(page, 'echoes_of_joy');
  await expect(f.getByRole('button', { name: 'Sound on — turn off' })).toBeVisible();
  let body = '';
  await page.route('**/api/v1/games/sessions', async (route) => {
    body = route.request().postData() ?? '';
    await route.continue();
  });
  const saved = page.waitForResponse((r) => r.url().endsWith('/api/v1/games/sessions') && r.request().method() === 'POST');
  await leave(f);
  const res = await saved;
  expect(res.status()).toBe(201);
  const sent = JSON.parse(body) as { sessions: { gameId: string; completed: boolean; clientId: string; source: string; metrics: Record<string, unknown> }[] };
  expect(sent.sessions).toHaveLength(1);
  expect(sent.sessions[0]).toMatchObject({ gameId: 'echoes_of_joy', completed: false, source: 'web' });
  expect(sent.sessions[0].clientId).toMatch(/^[0-9a-f-]{36}$/);
  expect(sent.sessions[0].metrics).toHaveProperty('sessionLengthS');
  expect((await res.json()).results[0].status).toBe('created');
  await expect(page).toHaveURL(/\/app\/games$/);
});

test('offline: a session waits in the browser and goes up when Games opens again, once', async ({ page }) => {
  await freshPatient(page, 'games');
  const f = await openGame(page, 'echoes_of_joy');
  await page.route('**/api/v1/games/sessions', (r) => r.abort('internetdisconnected'));
  await leave(f);
  await expect(page).toHaveURL(/\/app\/games$/);
  expect(await page.evaluate(() => JSON.parse(localStorage.getItem('mp.games.pending') ?? '[]').length)).toBe(1);

  await page.unroute('**/api/v1/games/sessions');
  const saved = page.waitForResponse((r) => r.url().endsWith('/api/v1/games/sessions') && r.request().method() === 'POST');
  await page.goto('/app/games');
  expect((await saved).status()).toBe(201);
  await expect.poll(() => page.evaluate(() => JSON.parse(localStorage.getItem('mp.games.pending') ?? '[]').length)).toBe(0);
});
