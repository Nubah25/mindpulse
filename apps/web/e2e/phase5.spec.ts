import { expect, test, type Browser, type Page } from '@playwright/test';
import { freshPatient } from './helpers';

// Staff passwords differ once rotated (e.g. after making the app public); the seed default otherwise.
const ADMIN = { email: 'admin@mindpulse.dev', password: process.env.E2E_ADMIN_PASSWORD ?? 'MindPulse!2026' };
const REVIEWER = { email: 'reviewer@mindpulse.dev', password: process.env.E2E_REVIEWER_PASSWORD ?? 'MindPulse!2026' };

async function staffPage(browser: Browser, who: { email: string; password: string }) {
  const page = await (await browser.newContext()).newPage();
  await page.goto('/login');
  await page.getByLabel('Email').fill(who.email);
  await page.getByLabel('Password').fill(who.password);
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
  await page.goto('/app/checkin');
  await page.getByRole('radio', { name: 'Good', exact: true }).click();
  for (const [i, v] of [[1, 'Yes'], [2, 'Some'], [3, 'Yes']] as const) await page.getByRole('radiogroup').nth(i).getByRole('radio', { name: v }).click();
  await page.getByRole('button', { name: 'Submit check-in' }).click();
  await expect(page.getByText("Thanks — today's check-in is saved.")).toBeVisible();

  await page.getByRole('navigation', { name: 'Main' }).getByRole('link', { name: 'Progress' }).click();
  await expect(page.getByText(/1 check-ins in 7 days/)).toBeVisible();
  await expect(page.getByText('Usual mood: good')).toBeVisible();
  await expect(page.getByText(/PHQ|GAD/)).toHaveCount(0); // no questionnaire results — the subtitle itself says "never clinical scores"
  await page.getByRole('tab', { name: 'Last 30 days' }).click();
  await expect(page.getByText(/1 check-ins in 30 days/)).toBeVisible();
  const download = page.waitForEvent('download');
  await page.getByRole('button', { name: /Download PDF/ }).click();
  expect((await download).suggestedFilename()).toMatch(/^mindpulse-report-.*\.pdf$/);

  await page.goto('/app/monthly');
  await expect(page.getByText(/Your next monthly check is on/)).toBeVisible();
});
