import { expect, test, type Browser, type Page } from '@playwright/test';
import { freshPatient } from './helpers';

// Staff passwords differ once rotated (e.g. after making the app public); the seed default otherwise.
const ADMIN = { email: 'admin@mindpulse.dev', password: process.env.E2E_ADMIN_PASSWORD ?? 'MindPulse!2026' };
const REVIEWER = { email: 'reviewer@mindpulse.dev', password: process.env.E2E_REVIEWER_PASSWORD ?? 'MindPulse!2026' };

async function staffPage(browser: Browser, who: { email: string; password: string }) {
  const page = await (await browser.newContext()).newPage();
  await page.goto('/login');
  await page.getByLabel('Email').fill(who.email);
  await page.getByLabel('Password', { exact: true }).fill(who.password);
  await page.getByRole('button', { name: 'Sign in' }).click();
  await expect(page).toHaveURL(/\/admin$/);
  return page;
}

const card = (page: Page, name: string) => page.locator('section').filter({ has: page.getByRole('heading', { name, exact: true }) });

test.describe.configure({ timeout: 120_000 });

test('medicine: admin drafts and submits, only the pharmacist approves, then a patient sees it', async ({ browser, page }) => {
  const name = `Test lavender spray ${Date.now()}`;
  const admin = await staffPage(browser, ADMIN);
  await admin.getByRole('navigation', { name: 'Admin' }).getByRole('link', { name: 'Medicine library' }).click();
  await admin.getByRole('button', { name: '+ New medicine' }).click();
  await admin.getByLabel('Name').fill(name);
  await admin.getByLabel('Category').fill('aromatherapy');
  await admin.getByLabel('Description patients will read').fill('Lavender scent used to support relaxation before sleep.');
  await admin.getByLabel('Minimum age').fill('12');
  await admin.getByRole('button', { name: 'Save draft' }).click();
  await card(admin, name).getByRole('button', { name: 'Submit for review' }).click();
  await admin.getByRole('tab', { name: 'In review' }).click();
  await expect(card(admin, name)).toBeVisible();
  await expect(card(admin, name).getByRole('button', { name: 'Approve' })).toHaveCount(0); // admins can't approve

  // The reviewer only sees their two areas.
  const reviewer = await staffPage(browser, REVIEWER);
  const nav = reviewer.getByRole('navigation', { name: 'Admin' });
  await expect(nav.getByRole('link', { name: 'Crisis keywords & helplines' })).toHaveCount(0);
  await nav.getByRole('link', { name: 'Medicine library' }).click();
  await card(reviewer, name).getByRole('button', { name: 'Approve' }).click();
  await reviewer.getByRole('tab', { name: 'Approved' }).click();
  await expect(card(reviewer, name).getByText(/Approved by reviewer@mindpulse.dev/)).toBeVisible();

  // A patient now sees it among the reviewed suggestions.
  await freshPatient(page, 'p5');
  await page.goto('/app/medicine');
  await expect(page.getByText(name)).toBeVisible();

  // Leave the shared database as it was: retire the test item.
  reviewer.once('dialog', (d) => d.accept());
  await card(reviewer, name).getByRole('button', { name: 'Retire' }).click();
  await reviewer.getByRole('tab', { name: 'Retired' }).click();
  await expect(card(reviewer, name)).toBeVisible();
});

test('prescription: a patient uploads, the pharmacist reviews with a note, the patient sees it', async ({ browser, page }) => {
  await freshPatient(page, 'p5');
  await page.goto('/app/medicine');
  const file = `rx-${Date.now()}.jpg`;
  await page.locator('input[type=file]').setInputFiles({ name: file, mimeType: 'image/jpeg', buffer: Buffer.from([0xff, 0xd8, 0xff, 0xd9]) });
  await expect(page.getByText(file)).toBeVisible();
  await expect(page.getByText('Waiting for a pharmacist')).toBeVisible();

  const reviewer = await staffPage(browser, REVIEWER);
  await reviewer.getByRole('navigation', { name: 'Admin' }).getByRole('link', { name: 'Prescriptions' }).click();
  const item = reviewer.locator('section').filter({ hasText: file });
  await expect(item.getByRole('heading', { name: 'Tania, 22' })).toBeVisible(); // first name and age only
  await item.getByLabel('Note for the patient (optional)').fill('Dose matches. Take after breakfast.');
  await item.getByRole('button', { name: 'Mark reviewed' }).click();
  await expect(reviewer.locator('section').filter({ hasText: file })).toHaveCount(0);

  await page.reload();
  await expect(page.getByText('Pharmacist: “Dose matches. Take after breakfast.”')).toBeVisible();
});

test('progress: soft labels only, with a PDF to download; the monthly check says when it is due', async ({ page }) => {
  await freshPatient(page, 'p5');
  await page.getByRole('navigation', { name: 'Main' }).getByRole('link', { name: 'Progress', exact: true }).click();
  await expect(page.getByText(/PHQ|GAD/)).toHaveCount(0); // no questionnaire results — the subtitle itself says "never clinical scores"
  // Weekly Progress, not the old daily routine; a new person sees the friendly empty state and the disclaimer.
  await expect(page.getByRole('heading', { name: 'Weekly Progress' })).toBeVisible();
  await expect(page.getByText('Your Weekly Progress will appear here after your first week.')).toBeVisible();
  await expect(page.getByText(/isn't a diagnosis/)).toBeVisible();
  await expect(page.getByText(/check-?in|daily routine/i)).toHaveCount(0);
  await page.getByRole('tab', { name: 'Last 30 days' }).click();
  const download = page.waitForEvent('download');
  await page.getByRole('button', { name: /Download PDF/ }).click();
  expect((await download).suggestedFilename()).toMatch(/^mindpulse-report-.*\.pdf$/);

  await page.goto('/app/monthly');
  await expect(page.getByText(/Your next monthly check is on/)).toBeVisible();
});

test('progress for a demo patient: latest week, trend and the earlier answers kept as history', async ({ page }) => {
  await page.goto('/login');
  await page.getByLabel('Email').fill('ayesha@demo.mindpulse.dev');
  await page.getByLabel('Password', { exact: true }).fill('MindPulse!2026');
  await page.getByRole('button', { name: 'Sign in' }).click();
  await page.waitForURL(/\/app/);
  await page.goto('/app/reports');
  await expect(page.getByText(/^Latest week: (Doing okay|Some signs to watch|Having a hard time)$/)).toBeVisible();
  await expect(page.getByText(/of the last 12 weeks answered/)).toBeVisible();
  await expect(page.getByRole('heading', { name: 'Earlier answers (before Weekly Progress)' })).toBeVisible();
  await page.getByRole('link', { name: /See your 12-week chart/ }).click();
  await expect(page.getByRole('img', { name: 'Your last 12 weeks' })).toBeVisible();
});
