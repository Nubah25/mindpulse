import { expect, test, type Browser } from '@playwright/test';
import { freshPatient } from './helpers';

const ADMIN = { email: 'admin@mindpulse.dev', password: process.env.E2E_ADMIN_PASSWORD ?? 'MindPulse!2026' };

async function login(browser: Browser, email: string, password: string, landing: RegExp) {
  const page = await (await browser.newContext()).newPage();
  await page.goto('/login');
  await page.getByLabel('Email').fill(email);
  await page.getByLabel('Password', { exact: true }).fill(password);
  await page.getByRole('button', { name: 'Sign in' }).click();
  await expect(page).toHaveURL(landing);
  return page;
}

test.describe.configure({ timeout: 120_000 });

test('realtime: a journal entry saved in one tab appears in the other without a reload', async ({ browser, page }) => {
  const email = await freshPatient(page, 'p6rt');
  await page.goto('/app/journal');
  await expect(page.getByRole('heading', { name: 'Past entries' })).toBeVisible();

  const other = await login(browser, email, 'Passw0rd!x', /\/app$/);
  await other.goto('/app/journal');
  await other.getByRole('tab', { name: 'Write' }).click();
  const words = `Realtime check ${Date.now()}`;
  await other.getByPlaceholder(/./).fill(words);
  await other.getByRole('button', { name: 'Save entry' }).click();
  await expect(other.getByRole('status')).toHaveText('Saved.');

  // The first tab never reloads; the socket event refreshes its list.
  await expect(page.getByText(words)).toBeVisible({ timeout: 10_000 });
});

test('admin: analytics hide small groups, model reports show v2, audit log and question-set versions', async ({ browser }) => {
  const admin = await login(browser, ADMIN.email, ADMIN.password, /\/admin$/);
  const nav = admin.getByRole('navigation', { name: 'Admin' });

  await nav.getByRole('link', { name: 'Analytics' }).click();
  await expect(admin.getByRole('heading', { name: 'Analytics' })).toBeVisible();
  await expect(admin.getByText('Active patients')).toBeVisible();
  await expect(admin.getByRole('heading', { name: 'Game usage' })).toBeVisible();
  await expect(admin.getByText(/@/)).toHaveCount(0); // no emails anywhere

  await nav.getByRole('link', { name: 'Model reports' }).click();
  await expect(admin.getByText(/^ml-v3/).first()).toBeVisible();
  await expect(admin.getByText(/What changed in ml-v3/)).toBeVisible();
  await expect(admin.getByText('Logistic regression (exported)')).toBeVisible();
  await admin.getByRole('button', { name: 'Re-evaluate on live data' }).click();
  await expect(admin.getByRole('heading', { name: 'Validation against real Weekly Progress answers' })).toBeVisible();

  // Question-set editor: change the wording → a new active version.
  await nav.getByRole('link', { name: 'Question sets' }).click();
  await admin.getByRole('tab', { name: 'Monthly extra' }).click();
  const versionsBefore = await admin.locator('li', { hasText: /^v\d+/ }).count();
  const english = admin.getByLabel('English').first();
  await english.fill(`${(await english.inputValue()).replace(/ \(e2e \d+\)$/, '')} (e2e ${Date.now()})`);
  admin.once('dialog', (d) => void d.accept());
  await admin.getByRole('button', { name: /^Save as v\d+$/ }).click();
  await expect(admin.getByRole('status')).toContainText(/Saved as version \d+ and now live/);
  await expect(admin.locator('li', { hasText: /^v\d+/ })).toHaveCount(versionsBefore + 1);

  await nav.getByRole('link', { name: 'Audit log' }).click();
  await expect(admin.getByRole('cell', { name: 'new version' }).first()).toBeVisible();
  await admin.getByLabel('Action').selectOption('evaluate');
  await expect(admin.getByRole('cell', { name: 'model report' }).first()).toBeVisible();
});

test('admin: moderation keeps text hidden until a reason is given', async ({ browser, page }) => {
  // A patient writes a journal entry the crisis check flags.
  await freshPatient(page, 'p6mod');
  await page.goto('/app/journal');
  await page.getByRole('tab', { name: 'Write' }).click();
  await page.getByPlaceholder(/./).fill('I want to end my life');
  await page.getByRole('button', { name: 'Save entry' }).click();
  await expect(page).toHaveURL(/\/app\/support/);

  const admin = await login(browser, ADMIN.email, ADMIN.password, /\/admin$/);
  await admin.getByRole('navigation', { name: 'Admin' }).getByRole('link', { name: 'Moderation' }).click();
  await expect(admin.getByText('I want to end my life')).toHaveCount(0);
  const card = admin.locator('section').filter({ has: admin.getByRole('heading', { name: 'Journal entry' }) }).last();
  await card.getByRole('button', { name: 'Show…' }).click();
  await expect(card.getByRole('button', { name: 'Show text' })).toBeDisabled();
  await card.getByLabel('Why do you need to see this text?').fill('Confirming the crisis match');
  await card.getByRole('button', { name: 'Show text' }).click();
  await expect(card.getByText('I want to end my life')).toBeVisible();
  await card.getByRole('button', { name: 'Mark reviewed' }).click();
  await expect(card).toHaveCount(0);
});
