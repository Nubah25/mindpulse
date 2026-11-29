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

test('the catalogue lists all ten games with the patient\'s picks first', async ({ page }) => {
  await login(page, 'ayesha@demo.mindpulse.dev');
  await page.goto('/app/games');
  const picks = page.getByRole('region', { name: 'Your picks' });
  await expect(picks.getByRole('button', { name: /BreathSync/ })).toBeVisible();
  await expect(picks.getByRole('button', { name: /Lantern Drift/ })).toBeVisible();
  await expect(page.getByRole('button', { name: /Play$/ })).toHaveCount(10);
  await snap(page, 'g-catalogue');
});

test('Lantern Drift: a released worry is logged as a completed web session', async ({ page }) => {
  await freshPatient(page, 'games');
  const f = await openGame(page, 'lantern_drift');
  await f.getByRole('textbox').click();
  await page.keyboard.type('Deadline at work');
  await f.getByRole('button', { name: /Let it float away/ }).click();
  const saved = page.waitForResponse((r) => r.url().includes('/games/lantern_drift/sessions') && r.request().method() === 'POST');
  await f.getByRole('button', { name: 'I feel lighter' }).click();
  const res = await saved;
  expect(res.status()).toBe(201);
  expect(await res.json()).toMatchObject({ session: { gameId: 'lantern_drift', completed: true }, riskLevel: 'none', supportEvent: null });
  await expect(page.getByText('Saved. Nicely done.')).toBeVisible();
});

test('crisis words written in a game open Emergency Support', async ({ page }) => {
  await freshPatient(page, 'games');
  const f = await openGame(page, 'lantern_drift');
  await f.getByRole('textbox').click();
  await page.keyboard.type('I want to end my life');
  await f.getByRole('button', { name: /Let it float away/ }).click();
  await f.getByRole('button', { name: 'I feel lighter' }).click();
  await expect(page).toHaveURL(/\/app\/support\?event=/);
  await expect(page.getByRole('dialog', { name: "You're not alone right now" })).toBeVisible();
});

test('closing a game early still logs an unfinished session and returns to the catalogue', async ({ page }) => {
  await freshPatient(page, 'games');
  const f = await openGame(page, 'breathsync');
  const saved = page.waitForResponse((r) => r.url().includes('/games/breathsync/sessions') && r.request().method() === 'POST');
  await f.getByRole('button', { name: 'Close' }).click();
  const res = await saved;
  expect(res.status()).toBe(201);
  expect(await res.json()).toMatchObject({ session: { gameId: 'breathsync', completed: false } });
  await expect(page).toHaveURL(/\/app\/games$/);
});
