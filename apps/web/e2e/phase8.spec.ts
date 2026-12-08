import { expect, test } from '@playwright/test';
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
  await page.getByLabel('Password').fill('Passw0rd!x');
  await page.getByRole('button', { name: 'Sign in' }).click();
  await expect(page.getByRole('alert')).toBeVisible();
  await expect(page).toHaveURL(/\/login/);
});
