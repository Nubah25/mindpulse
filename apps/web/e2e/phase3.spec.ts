import { expect, test, type Page } from '@playwright/test';
import { freshPatient, signUp, readingPause } from './helpers';

// Runs against the dev API with GEMINI_API_KEY unset, so ordinary chat replies use the
// fallback path; crisis handling never calls the LLM anyway.
const shots = process.env.E2E_SHOTS;
const snap = async (page: Page, name: string) => { if (shots) await page.screenshot({ path: `${shots}/${name}.png`, fullPage: true }); };

// Staff passwords differ once rotated (e.g. after making the app public); the seed default otherwise.
const ADMIN_PASSWORD = process.env.E2E_ADMIN_PASSWORD ?? 'MindPulse!2026';
const passwordFor = (email: string) => (email === 'admin@mindpulse.dev' ? ADMIN_PASSWORD : 'MindPulse!2026');

async function login(page: Page, email: string) {
  await page.goto('/login');
  await page.getByLabel('Email').fill(email);
  await page.getByLabel('Password', { exact: true }).fill(passwordFor(email));
  await page.getByRole('button', { name: 'Sign in' }).click();
  await page.waitForURL(/\/(app|admin)$/);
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
  // Without a model key the kind fallback appears; with one, a real reply. Either way the companion answers.
  await expect(log).toContainText(/couldn't find my words|Companion: (?!Listening)\S.{8,}/);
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
    const auth = await request.post('/api/v1/auth/login', { data: { email: 'admin@mindpulse.dev', password: ADMIN_PASSWORD } });
    const headers = { Authorization: `Bearer ${(await auth.json()).accessToken}` };
    const rows = (await (await request.get('/api/v1/admin/crisis-keywords', { headers })).json()) as { id: string; phrase: string }[];
    for (const r of rows.filter((k) => k.phrase === phrase)) await request.delete(`/api/v1/admin/crisis-keywords/${r.id}`, { headers });
  }
});

test('admin: game content editor rejects edits that would break a game', async ({ page }) => {
  await login(page, 'admin@mindpulse.dev');
  await page.goto('/admin/games');
  await expect(page.getByRole('navigation', { name: 'Games' }).getByRole('button')).toHaveText(['Echoes of Joy', 'MindWord', 'Candy Bloom', 'Fresh Slash', 'MoodCanvas']);
  await page.getByRole('button', { name: 'Echoes of Joy' }).click();
  await page.getByLabel('Echoes of Joy config').fill('{ "reflectionPrompt": "only this" }');
  await page.getByRole('button', { name: 'Save content' }).click();
  await expect(page.getByRole('alert')).toContainText('cards');
  await page.getByLabel('Echoes of Joy config').fill('not json');
  await page.getByRole('button', { name: 'Save content' }).click();
  await expect(page.getByRole('alert')).toContainText('not valid JSON');
  await snap(page, 'p3-05-admin-games');
});

test('onboarding: rapid repeated taps on an answer never skip a question or blank the screen', async ({ page }) => {
  await signUp(page, { prefix: 'tap' });
  for (let i = 1; i <= 5; i++) {
    await expect(page.getByText(`Question ${i} of 5`)).toBeVisible();
    await readingPause(page);
    await page.getByRole('radio', { name: 'Not at all', exact: true }).click({ clickCount: 3, delay: 20 });
  }
  await expect(page.getByText('Question 5 of 5')).toBeVisible();
  await expect(page.getByRole('button', { name: 'Finish' })).toBeEnabled();
});

test('onboarding: a slow double tap that lands after the next question appears does not answer it', async ({ page }) => {
  await signUp(page, { prefix: 'tap2' });
  await expect(page.getByText('Question 1 of 5')).toBeVisible();
  const box = (await page.getByRole('radio', { name: 'Not at all', exact: true }).boundingBox())!;
  // Three taps on one spot, 120 ms apart: the next question appears (after 180 ms) under the finger.
  for (let k = 0; k < 3; k++) {
    await page.mouse.click(box.x + box.width / 2, box.y + box.height / 2);
    await page.waitForTimeout(120);
  }
  await page.waitForTimeout(500);
  await expect(page.getByText('Question 2 of 5')).toBeVisible(); // not skipped to 3
  await expect(page.locator('[role="radio"][aria-checked="true"]')).toHaveCount(0); // question 2 unanswered
});
