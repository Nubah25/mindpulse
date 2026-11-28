import { expect, test, type Page } from '@playwright/test';

const shots = process.env.E2E_SHOTS; // set to a folder to save screenshots of each step

async function snap(page: Page, name: string) {
  if (shots) await page.screenshot({ path: `${shots}/${name}.png`, fullPage: true });
}

async function signUp(page: Page) {
  const email = `e2e${Date.now()}${Math.floor(Math.random() * 1e4)}@test.dev`;
  await page.goto('/register');
  await page.getByLabel('What should we call you?').fill('Mitu');
  await page.getByLabel('Email').fill(email);
  await page.getByLabel('Password').fill('Passw0rd!x');
  await snap(page, '01-register');
  await page.getByRole('button', { name: 'Create account' }).click();
  await expect(page).toHaveURL(/\/onboarding$/);
  return email;
}

async function completeOnboarding(page: Page, phq9Item9: 0 | 1) {
  // Step 1 — About you
  await page.getByLabel('Age').fill('21');
  await page.getByRole('radio', { name: 'Student' }).click();
  await page.getByRole('button', { name: '+ Add' }).first().click();
  await page.getByLabel('Any allergies? 1').fill('fish');
  await snap(page, '02-about');
  await page.getByRole('button', { name: 'Next' }).click();

  // Step 2 — PHQ-9 + GAD-7, one question at a time (16 total)
  for (let i = 1; i <= 16; i++) {
    await expect(page.getByText(`Question ${i} of 16`)).toBeVisible();
    const choice = i === 9 && phq9Item9 ? 'Several days' : i <= 3 ? 'Several days' : 'Not at all';
    if (i === 9) await snap(page, '03-baseline-item9');
    await page.getByRole('radio', { name: choice, exact: true }).click();
  }
  await page.getByRole('button', { name: 'Next', exact: true }).last().click();

  // Step 3 — Make it yours
  await page.getByRole('checkbox', { name: 'Stress' }).click();
  await page.getByRole('checkbox', { name: 'BreathSync' }).click();
  await page.getByLabel('Name').fill('Apu');
  await page.getByLabel('Phone').fill('+8801712345678');
  await snap(page, '04-personal');
  await page.getByRole('button', { name: 'Next' }).click();

  // Step 4 — Consent + disclaimer (required)
  await page.getByRole('button', { name: 'Finish' }).click();
  await expect(page.getByRole('alert')).toContainText('accept');
  await page.getByLabel('I understand that MindPulse does not diagnose').check();
  await snap(page, '05-consent');
  await page.getByRole('button', { name: 'Finish' }).click();
}

test('onboarding with a safe baseline lands on Today', async ({ page }) => {
  await signUp(page);
  await completeOnboarding(page, 0);
  await expect(page).toHaveURL(/\/app$/);
  await expect(page.getByRole('heading', { name: 'Hello, Mitu' })).toBeVisible();
  await expect(page.getByText('Stress')).toBeVisible();
  await snap(page, '06-today');
});

test('PHQ-9 item 9 > 0 opens Emergency Support before home, and it stays on Today until acknowledged', async ({ page }) => {
  await signUp(page);
  await completeOnboarding(page, 1);

  const dialog = page.getByRole('dialog', { name: "You don't have to go through this alone" });
  await expect(dialog).toBeVisible();
  await expect(dialog.getByRole('link', { name: /Call Apu/ })).toHaveAttribute('href', 'tel:+8801712345678');
  await expect(dialog.getByRole('link', { name: /Call emergency services \(999\)/ })).toBeVisible();
  await expect(dialog.getByText('does not diagnose')).toBeVisible();
  await snap(page, '07-emergency');

  // Closing is allowed, but Today keeps offering support until acknowledged.
  await dialog.getByRole('button', { name: 'Close for now' }).click();
  await expect(page.getByText('Support is here whenever you need it.')).toBeVisible();
  await snap(page, '08-today-banner');
  await page.getByRole('link', { name: 'Open support' }).click();
  await page.getByRole('button', { name: "I've seen this" }).click();
  await expect(page).toHaveURL(/\/app$/);
  await expect(page.getByText('Support is here whenever you need it.')).toHaveCount(0);
});

test('an onboarded patient keeps their session across a reload, and Bangla works', async ({ page }) => {
  await signUp(page);
  await completeOnboarding(page, 0);
  await page.reload();
  await expect(page.getByRole('heading', { name: 'Hello, Mitu' })).toBeVisible();
  await page.getByRole('link', { name: 'Settings' }).click();
  await page.getByRole('radio', { name: 'বাংলা' }).click();
  await expect(page.getByRole('heading', { name: 'সেটিংস' })).toBeVisible();
  await snap(page, '09-settings-bn');
});

test('admin signs in to the admin console; a patient cannot open it', async ({ page }) => {
  await page.goto('/login');
  await page.getByLabel('Email').fill('admin@mindpulse.dev');
  await page.getByLabel('Password').fill('MindPulse!2026');
  await page.getByRole('button', { name: 'Sign in' }).click();
  await expect(page).toHaveURL(/\/admin$/);
  await expect(page.getByRole('heading', { name: 'Admin console' })).toBeVisible();
  await snap(page, '10-admin');
  await page.getByRole('button', { name: 'Sign out' }).click();
  await expect(page).toHaveURL(/\/login$/);

  await page.getByLabel('Email').fill('ayesha@demo.mindpulse.dev');
  await page.getByLabel('Password').fill('MindPulse!2026');
  await page.getByRole('button', { name: 'Sign in' }).click();
  await expect(page).toHaveURL(/\/app$/);
  await page.goto('/admin');
  await expect(page).toHaveURL(/\/app$/);
});
