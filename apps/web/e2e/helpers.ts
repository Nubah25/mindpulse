import { expect, type Page } from '@playwright/test';

/** Registers a new patient and completes onboarding with a safe baseline. */
export async function freshPatient(page: Page, prefix = 'p3') {
  const email = `${prefix}-${Date.now()}${Math.floor(Math.random() * 1e4)}@test.dev`;
  await page.goto('/register');
  await page.getByLabel('What should we call you?').fill('Tania');
  await page.getByLabel('Email').fill(email);
  await page.getByLabel('Password').fill('Passw0rd!x');
  await page.getByRole('button', { name: 'Create account' }).click();
  await expect(page).toHaveURL(/\/onboarding$/);
  await page.getByLabel('Age', { exact: true }).fill('22');
  await page.getByRole('button', { name: 'Continue' }).click();
  await page.getByRole('button', { name: 'Continue' }).click(); // medicines are optional
  for (let i = 1; i <= 16; i++) {
    await expect(page.getByText(`Question ${i} of 16`)).toBeAttached();
    await page.getByRole('radio', { name: 'Not at all', exact: true }).click();
  }
  await page.getByRole('button', { name: 'Next' }).click();
  await page.getByLabel('Name', { exact: true }).fill('Sister');
  await page.getByLabel('Phone').fill('+8801700000001');
  await page.getByRole('button', { name: 'Continue' }).click();
  await page.getByLabel('I understand that MindPulse does not diagnose').check();
  await page.getByRole('button', { name: 'Finish' }).click();
  await expect(page).toHaveURL(/\/app$/);
}
