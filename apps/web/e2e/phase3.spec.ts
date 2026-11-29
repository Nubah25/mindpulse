import { expect, test, type Page } from '@playwright/test';

// Runs against the dev API with GEMINI_API_KEY unset, so ordinary chat replies use the
// fallback path; crisis handling never calls the LLM anyway.
const shots = process.env.E2E_SHOTS;
const snap = async (page: Page, name: string) => { if (shots) await page.screenshot({ path: `${shots}/${name}.png`, fullPage: true }); };

async function login(page: Page, email: string) {
  await page.goto('/login');
  await page.getByLabel('Email').fill(email);
  await page.getByLabel('Password').fill('MindPulse!2026');
  await page.getByRole('button', { name: 'Sign in' }).click();
  await page.waitForURL(/\/(app|admin)$/);
}

async function freshPatient(page: Page) {
  const email = `p3-${Date.now()}${Math.floor(Math.random() * 1e4)}@test.dev`;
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

async function say(page: Page, text: string) {
  await page.getByLabel('Type how you’re feeling…').fill(text);
  await page.getByRole('button', { name: 'Send message' }).click();
}

test('chat: crisis words get the safety message and support options inline; Today then opens support', async ({ page }) => {
  await freshPatient(page);
  await page.getByRole('navigation', { name: 'Main' }).getByRole('link', { name: 'Companion' }).click();
  await say(page, 'I want to kill myself');
  const log = page.getByRole('log');
  await expect(log).toContainText('I’m really glad you told me'.replace('’', "'"));
  const alert = page.getByRole('alert').filter({ hasText: 'You don’t have to handle this alone' });
  await expect(alert.getByRole('link', { name: /Call your emergency contact — Sister/ })).toHaveAttribute('href', 'tel:+8801700000001');
  await expect(alert.getByRole('link', { name: /Call emergency services \(999\)/ })).toBeVisible();
  await snap(page, 'p3-01-chat-crisis');

  // The emergency event was never opened → Today opens Emergency Support straight away.
  await page.getByRole('navigation', { name: 'Main' }).getByRole('link', { name: 'Today' }).click();
  await expect(page.getByRole('dialog', { name: "You're not alone right now" })).toBeVisible();
});

test('chat: without Gemini the companion falls back kindly, and history survives a reload', async ({ page }) => {
  await freshPatient(page);
  await page.getByRole('navigation', { name: 'Main' }).getByRole('link', { name: 'Companion' }).click();
  await say(page, 'Today was long but okay');
  const log = page.getByRole('log');
  await expect(log).toContainText('Today was long but okay');
  await expect(log).toContainText(/having trouble finding my words|I hear you/);
  await snap(page, 'p3-02-chat-reply');
  await page.reload();
  await expect(page.getByRole('log')).toContainText('Today was long but okay');
});

test('Today shows a soft label and the 30-day trend for a seeded patient — never a number', async ({ page }) => {
  await login(page, 'ayesha@demo.mindpulse.dev');
  await expect(page.getByText('Today looks like')).toBeVisible();
  const trend = page.locator('figure').filter({ hasText: 'Your last 30 days' });
  await expect(trend.locator('svg.recharts-surface')).toBeVisible();
  await expect(trend.locator('.recharts-yAxis')).not.toContainText(/\d/);
  await snap(page, 'p3-03-today-trend');
});

test('admin: add a crisis keyword in the console and it is caught in chat', async ({ page, browser, request }) => {
  const phrase = `fade away ${Date.now() % 100000}`;
  try {
    await login(page, 'admin@mindpulse.dev');
    await page.getByRole('link', { name: 'Crisis keywords & helplines' }).first().click();
    await page.getByLabel('Phrase').fill(phrase);
    await page.getByRole('button', { name: 'Add' }).first().click();
    await expect(page.getByText(phrase)).toBeVisible();
    await snap(page, 'p3-04-admin-crisis');

    const ctx = await browser.newContext();
    const patient = await ctx.newPage();
    await freshPatient(patient);
    await patient.getByRole('link', { name: 'Companion' }).click();
    await say(patient, `sometimes I just want to ${phrase}`);
    await expect(patient.getByRole('alert').filter({ hasText: 'You don’t have to handle this alone' })).toBeVisible();
    await ctx.close();
  } finally {
    // Always remove the test keyword (even if a step above failed) so it can't cause false alerts later.
    const auth = await request.post('/api/v1/auth/login', { data: { email: 'admin@mindpulse.dev', password: 'MindPulse!2026' } });
    const headers = { Authorization: `Bearer ${(await auth.json()).accessToken}` };
    const rows = (await (await request.get('/api/v1/admin/crisis-keywords', { headers })).json()) as { id: string; phrase: string }[];
    for (const r of rows.filter((k) => k.phrase === phrase)) await request.delete(`/api/v1/admin/crisis-keywords/${r.id}`, { headers });
  }
});

test('admin: game content editor rejects edits that would break a game', async ({ page }) => {
  await login(page, 'admin@mindpulse.dev');
  await page.goto('/admin/games');
  await page.getByRole('button', { name: 'Thought Cloud Sorter' }).click();
  await page.getByLabel('Thought Cloud Sorter config').fill('{ "negative": ["only this"] }');
  await page.getByRole('button', { name: 'Save content' }).click();
  await expect(page.getByRole('alert')).toContainText('balanced');
  await page.getByLabel('Thought Cloud Sorter config').fill('not json');
  await page.getByRole('button', { name: 'Save content' }).click();
  await expect(page.getByRole('alert')).toContainText('not valid JSON');
  await snap(page, 'p3-05-admin-games');
});

test('onboarding: rapid repeated taps on an answer never skip a question or blank the screen', async ({ page }) => {
  await page.goto('/register');
  await page.getByLabel('Email').fill(`tap-${Date.now()}@test.dev`);
  await page.getByLabel('Password').fill('Passw0rd!x');
  await page.getByRole('button', { name: 'Create account' }).click();
  await page.getByLabel('Age', { exact: true }).fill('22');
  await page.getByRole('button', { name: 'Continue' }).click();
  await page.getByRole('button', { name: 'Continue' }).click(); // medicines are optional
  for (let i = 1; i <= 16; i++) {
    await expect(page.getByText(`Question ${i} of 16`)).toBeAttached();
    await page.getByRole('radio', { name: 'Several days', exact: true }).click({ clickCount: 3, delay: 20 });
  }
  await expect(page.getByText('Question 16 of 16')).toBeVisible();
  await expect(page.getByRole('button', { name: 'Next' })).toBeEnabled();
});
