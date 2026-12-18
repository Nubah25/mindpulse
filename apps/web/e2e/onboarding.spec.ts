import { expect, test, type Page } from '@playwright/test';
import { screening, signUp } from './helpers';

const shots = process.env.E2E_SHOTS; // set to a folder to save screenshots of each step
// Staff passwords differ once rotated (e.g. after making the app public); the seed default otherwise.
const ADMIN_PASSWORD = process.env.E2E_ADMIN_PASSWORD ?? 'MindPulse!2026';

async function snap(page: Page, name: string) {
  if (shots) await page.screenshot({ path: `${shots}/${name}.png`, fullPage: true });
}

test('the sign-up form has exactly the agreed fields and one Create Account button', async ({ page }) => {
  await page.goto('/register');
  // The Weekly Progress reminder (day + time) replaced bedtime / wake-up time.
  for (const label of ['Full name', 'Age', 'Email', 'Password', 'Name', 'Relationship', 'Phone', 'Day', 'Time']) {
    await expect(page.getByLabel(label, { exact: true })).toBeVisible();
  }
  await expect(page.getByRole('radio', { name: 'Student' })).toBeVisible(); // profession
  await expect(page.getByRole('button', { name: '+ Add medication' })).toBeVisible();
  await expect(page.getByRole('button', { name: /Add prescription/ })).toBeVisible();
  // Removed questions are gone.
  // The one reminder question asked now is about Weekly Progress (bedtime / wake-up time are gone).
  await expect(page.getByText('When should we remind you about Weekly Progress?')).toBeVisible();
  await expect(page.getByText(/bedtime|wake-up/i)).toHaveCount(0);
  for (const gone of [/allerg/i, /who can you talk to/i, /diagnosed/i, /what would you like help with/i, /keep the audio/i, /counselor/i, /anonymous/i]) {
    await expect(page.getByText(gone)).toHaveCount(0);
  }
  await expect(page.getByRole('button', { name: 'Create Account' })).toHaveCount(1);
  await snap(page, '01-signup');
});

test('required fields, email format and a positive age are checked before anything is sent', async ({ page }) => {
  await page.goto('/register');
  await page.getByRole('button', { name: 'Create Account' }).click();
  await expect(page.getByText('Add your full name')).toBeVisible();
  await expect(page.getByText('Enter your age as a number')).toBeVisible();
  await expect(page.getByText('Enter a valid email address')).toBeVisible();
  await expect(page.getByText('Add a name')).toBeVisible();
  await expect(page.getByText('Add the relationship')).toBeVisible();
  await expect(page.getByText('Enter a valid phone number')).toBeVisible();
  await expect(page.getByText('Please read and accept this to continue')).toBeVisible();

  await page.getByLabel('Age').fill('-4');
  await page.getByLabel('Email').fill('not-an-email');
  await page.getByRole('button', { name: 'Create Account' }).click();
  await expect(page.getByText('Age must be a positive number')).toBeVisible();
  await expect(page.getByText('Enter a valid email address')).toBeVisible();
  await expect(page).toHaveURL(/\/register$/);
});

test('several emergency contacts and medications are saved; the screening then lands on Today', async ({ page }) => {
  await page.goto('/register');
  await page.getByLabel('Full name').fill('Mitu Rahman');
  await page.getByLabel('Age').fill('21');
  await page.getByLabel('Email').fill(`e2e${Date.now()}@test.dev`);
  await page.getByLabel('Password', { exact: true }).fill('Passw0rd!x');
  await page.getByLabel('Name', { exact: true }).fill('Apu');
  await page.getByLabel('Relationship').fill('Sister');
  await page.getByLabel('Phone').fill('+8801712345678');
  await page.getByRole('button', { name: '+ Add another contact' }).click();
  await page.getByLabel('Name', { exact: true }).nth(1).fill('Rahim');
  await page.getByLabel('Relationship').nth(1).fill('Friend');
  await page.getByLabel('Phone').nth(1).fill('+8801798765432');
  await page.getByRole('radio', { name: 'Student' }).click();
  // When to be reminded about Weekly Progress: Friday at 21:00.
  await page.getByLabel('Day').selectOption({ label: 'Friday' });
  await page.getByLabel('Time').fill('21:00');
  await page.getByRole('button', { name: '+ Add medication' }).click();
  await page.getByLabel('Medication 1', { exact: true }).fill('Sertraline 50mg');
  await page.getByRole('button', { name: '+ Add medication' }).click();
  await page.getByLabel('Medication 2', { exact: true }).fill('Vitamin D3');
  await page.locator('input[type=file]').setInputFiles([
    { name: 'rx-1.jpg', mimeType: 'image/jpeg', buffer: Buffer.from([0xff, 0xd8, 0xff, 0xd9]) },
    { name: 'rx-2.pdf', mimeType: 'application/pdf', buffer: Buffer.from('%PDF-1.4\n%%EOF') },
  ]);
  await expect(page.getByText('rx-2.pdf')).toBeVisible();
  await page.getByLabel('I understand that MindPulse does not diagnose').check();
  await snap(page, '02-signup-filled');
  await page.getByRole('button', { name: 'Create Account' }).click();

  await expect(page).toHaveURL(/\/onboarding$/);
  await snap(page, '03-screening');
  await screening(page);
  await expect(page).toHaveURL(/\/app$/);
  await expect(page.getByRole('heading', { name: 'Mitu Rahman' })).toBeVisible();

  await page.goto('/app/medicine');
  await expect(page.getByText('Sertraline 50mg')).toBeVisible();
  await expect(page.getByText('Vitamin D3')).toBeVisible();
  await expect(page.getByText('rx-1.jpg')).toBeVisible();
  await expect(page.getByText('rx-2.pdf')).toBeVisible();

  // The Weekly Progress reminder chosen at sign-up was saved.
  await page.goto('/app/settings');
  await expect(page.getByLabel('Day').first()).toHaveValue('5');
  await expect(page.getByLabel('Time').first()).toHaveValue('21:00');
});

test('a self-harm answer in the screening opens Emergency Support with every contact, and it stays on Today until acknowledged', async ({ page }) => {
  await signUp(page, { contact: { name: 'Apu', relation: 'Sister', phone: '+8801712345678' } });
  await screening(page, { item9: 1 });

  const dialog = page.getByRole('dialog', { name: "You're not alone right now" });
  await expect(dialog).toBeVisible();
  await expect(dialog.getByRole('link', { name: /Call your emergency contact — Apu/ })).toHaveAttribute('href', 'tel:+8801712345678');
  await expect(dialog.getByRole('link', { name: /Call emergency services \(999\)/ })).toHaveAttribute('href', 'tel:999');
  await expect(dialog.getByText('does not diagnose')).toBeVisible();
  await snap(page, '07-emergency');

  // Leaving without saying "I'm safe" keeps support on Today until it is acknowledged.
  await page.goto('/app');
  await expect(page.getByText('Support is here whenever you need it.')).toBeVisible();
  await page.getByRole('link', { name: 'Open support' }).click();
  await page.getByRole('button', { name: "I'm safe for now, close this" }).click();
  await expect(page).toHaveURL(/\/app$/);
  await expect(page.getByText('Support is here whenever you need it.')).toHaveCount(0);
});

test('an account that stopped before the screening is sent back to it after signing in', async ({ page }) => {
  const email = await signUp(page);
  // Sign out by dropping the stored session (the screening screen has no navigation).
  await page.evaluate(() => localStorage.clear());
  await page.goto('/login');
  await page.getByLabel('Email').fill(email);
  await page.getByLabel('Password', { exact: true }).fill('Passw0rd!x');
  await page.getByRole('button', { name: 'Sign in' }).click();
  await expect(page).toHaveURL(/\/onboarding$/);
});

test('an onboarded patient keeps their session across a reload, and Bangla works', async ({ page }) => {
  await signUp(page, { name: 'Mitu Rahman' });
  await screening(page);
  await page.reload();
  await expect(page.getByRole('heading', { name: 'Mitu Rahman' })).toBeVisible();
  await page.getByRole('navigation', { name: 'Main' }).getByRole('link', { name: 'Settings' }).click();
  await page.getByRole('radio', { name: 'বাংলা' }).click();
  await expect(page.getByRole('heading', { name: 'সেটিংস' })).toBeVisible();
  await snap(page, '09-settings-bn');
});

test('admin signs in to the admin console; a patient cannot open it', async ({ page }) => {
  await page.goto('/login');
  await page.getByLabel('Email').fill('admin@mindpulse.dev');
  await page.getByLabel('Password', { exact: true }).fill(ADMIN_PASSWORD);
  await page.getByRole('button', { name: 'Sign in' }).click();
  await expect(page).toHaveURL(/\/admin$/);
  await expect(page.getByRole('heading', { name: 'Admin console' })).toBeVisible();
  await page.getByRole('button', { name: 'Sign out' }).click();
  await expect(page).toHaveURL(/\/login$/);

  await page.getByLabel('Email').fill('ayesha@demo.mindpulse.dev');
  await page.getByLabel('Password', { exact: true }).fill('MindPulse!2026');
  await page.getByRole('button', { name: 'Sign in' }).click();
  await expect(page).toHaveURL(/\/app$/);
  await page.goto('/admin');
  await expect(page).toHaveURL(/\/app$/);
});
