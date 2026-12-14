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

test('closing a game early still logs an unfinished session and returns to the hub', async ({ page }) => {
  await freshPatient(page, 'games');
  const f = await openGame(page, 'echoes_of_joy');
  const saved = page.waitForResponse((r) => /\/games\/(echoes_of_joy\/)?sessions/.test(r.url()) && r.request().method() === 'POST');
  await f.getByRole('button', { name: 'Close' }).click();
  const res = await saved;
  expect(res.status()).toBe(201);
  await expect(page).toHaveURL(/\/app\/games$/);
});
