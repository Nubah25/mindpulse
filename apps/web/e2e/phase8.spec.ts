import { expect, test } from '@playwright/test';
import { readFile } from 'node:fs/promises';
import { freshPatient } from './helpers';

test('delete my data: password + DELETE, then the account is gone', async ({ page }) => {
  const email = await freshPatient(page, 'p8del');
  await page.goto('/app/settings');
  await page.getByRole('button', { name: 'Delete my data…' }).click();
  const go = page.getByRole('button', { name: 'Delete my data permanently' });
  await page.getByLabel('Your password').fill('Passw0rd!x');
  await page.getByLabel('Type DELETE to confirm').fill('delete');
  await expect(go).toBeDisabled();
  await page.getByLabel('Type DELETE to confirm').fill('DELETE');
  await go.click();

  await expect(page).toHaveURL(/\/login$/);
  await expect(page.getByRole('status')).toHaveText('Your account and data have been deleted.');
  await page.getByLabel('Email').fill(email);
  await page.getByLabel('Password', { exact: true }).fill('Passw0rd!x');
  await page.getByRole('button', { name: 'Sign in' }).click();
  await expect(page.getByRole('alert')).toBeVisible();
  await expect(page).toHaveURL(/\/login/);
});

test('download my data: one JSON file with the account and the games, readable', async ({ page }) => {
  const email = await freshPatient(page, 'p8exp');
  await page.goto('/app/settings');
  const download = page.waitForEvent('download');
  await page.getByRole('button', { name: 'Download my data', exact: true }).click();
  const file = await download;
  expect(file.suggestedFilename()).toMatch(/^mindpulse-my-data-\d{4}-\d{2}-\d{2}\.json$/);
  const data = JSON.parse(await readFile(await file.path(), 'utf8'));
  expect(data.account.email).toBe(email);
  expect(data.games).toMatchObject({ sessions: [], progress: [] });
  expect(data.about.notIncluded.length).toBeGreaterThan(0);
  await expect(page.getByRole('status').filter({ hasText: 'Your file has been downloaded.' })).toBeVisible();
});
