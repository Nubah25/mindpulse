import { expect, type Page } from '@playwright/test';

/** Fills the sign-up form (required fields + one emergency contact) and presses Create Account. */
export async function signUp(page: Page, opts: { prefix?: string; name?: string; contact?: { name: string; relation: string; phone: string } } = {}) {
  const email = `${opts.prefix ?? 'p3'}-${Date.now()}${Math.floor(Math.random() * 1e4)}@test.dev`;
  const c = opts.contact ?? { name: 'Sister', relation: 'Sister', phone: '+8801700000001' };
  await page.goto('/register');
  await page.getByLabel('Full name').fill(opts.name ?? 'Tania Akter');
  await page.getByLabel('Age').fill('22');
  await page.getByLabel('Email').fill(email);
  await page.getByLabel('Password', { exact: true }).fill('Passw0rd!x');
  await page.getByLabel('Name', { exact: true }).fill(c.name);
  await page.getByLabel('Relationship').fill(c.relation);
  await page.getByLabel('Phone').fill(c.phone);
  await page.getByLabel('I understand that MindPulse does not diagnose').check();
  await page.getByRole('button', { name: 'Create Account' }).click();
  await expect(page).toHaveURL(/\/onboarding$/);
  return email;
}

/** Answers the 5-question screening; `item9` is the self-harm question (asked last). */
export async function screening(page: Page, { item9 = 0 }: { item9?: 0 | 1 } = {}) {
  for (let i = 1; i <= 5; i++) {
    await expect(page.getByText(`Question ${i} of 5`)).toBeVisible();
    await readingPause(page);
    await page.getByRole('radio', { name: i === 5 && item9 ? 'Several days' : 'Not at all', exact: true }).click();
  }
  await page.getByRole('button', { name: 'Finish' }).click();
}

/** Registers a new patient and completes the screening with safe answers. */
export async function freshPatient(page: Page, prefix = 'p3') {
  const email = await signUp(page, { prefix });
  await screening(page);
  // Saving the screening can take a few seconds when several browsers run at once.
  await expect(page).toHaveURL(/\/app$/, { timeout: 15_000 });
  return email;
}

/**
 * A person reads a question before answering it. The question flows ignore a tap that comes within a
 * fraction of a second of the previous tap on another question (the tail of a double tap), so tests
 * that answer one question after another pause like a reader would.
 */
export const readingPause = (page: import('@playwright/test').Page) => page.waitForTimeout(400);
