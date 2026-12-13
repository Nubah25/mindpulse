import { expect, test, type Page } from '@playwright/test';
import { freshPatient, readingPause } from './helpers';

/** Weekly Progress on the web: the page, the reminder, the 5 questions, the safety follow-up and the result. */

async function login(page: Page, email: string) {
  await page.goto('/login');
  await page.getByLabel('Email').fill(email);
  await page.getByLabel('Password').fill('MindPulse!2026');
  await page.getByRole('button', { name: 'Sign in' }).click();
  await page.waitForURL(/\/app/);
}

/** Pretend this week is due, so a brand-new account can answer (a new person is first due a week after sign-up). */
async function forceDue(page: Page) {
  await page.route('**/api/v1/weekly-progress/status', async (route) => {
    const res = await route.fetch();
    const body = await res.json();
    await route.fulfill({ response: res, json: { ...body, due: true, dueSince: new Date().toISOString() } });
  });
}

/** One tap per question; waits for the next question (or the follow-up) before tapping again, like a person. */
async function answer(page: Page, labels: string[]) {
  for (const l of labels) {
    const before = await page.getByRole('heading', { level: 1 }).textContent();
    await readingPause(page);
    await page.getByRole('radio', { name: l, exact: true }).click();
    if (labels.length > 1) await expect(page.getByRole('heading', { level: 1 })).not.toHaveText(before ?? '');
  }
}

test('the page, the old link, the menu and the reminder (a new account)', async ({ page }) => {
  await freshPatient(page, 'wp');
  const nav = page.getByRole('navigation', { name: 'Main' });
  await expect(nav.getByRole('link', { name: 'Weekly Progress' })).toBeVisible();
  await expect(nav.getByRole('link', { name: /check-?in/i })).toHaveCount(0);

  // Old links land on the new page.
  await page.goto('/app/checkin');
  await expect(page).toHaveURL(/\/app\/weekly-progress$/);
  await expect(page.getByRole('heading', { name: 'Weekly Progress', level: 1 })).toBeVisible();
  await expect(page.getByText('Your Weekly Progress will appear here after your first week.')).toBeVisible();
  await expect(page.getByText(/isn't a diagnosis/)).toBeVisible();
  // Not due yet for a new person → no card, no nagging.
  await expect(page.getByText('Your week in 5 questions')).toHaveCount(0);

  // Settings → reminder day and time, saved on the server.
  await page.goto('/app/settings');
  await page.getByLabel('Day').first().selectOption({ label: 'Wednesday' });
  await expect(page.getByText('Reminder saved.')).toBeVisible();
  await page.reload();
  await expect(page.getByLabel('Day').first()).toHaveValue('3');
});

test('a full Weekly Progress, end to end, in under a minute (demo patient, when due)', async ({ page }) => {
  await login(page, 'rafi@demo.mindpulse.dev');
  const status = await page.evaluate(async () => {
    const rt = localStorage.getItem('mp.refreshToken');
    const r = await fetch('/api/v1/auth/refresh', { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ refreshToken: rt }) });
    const t = await r.json();
    localStorage.setItem('mp.refreshToken', t.refreshToken);
    return (await fetch('/api/v1/weekly-progress/status', { headers: { authorization: `Bearer ${t.accessToken}` } })).json();
  });
  test.skip(!status.due, 'Rafi already answered this week on this database (it is due on a freshly seeded one)');
  await page.goto('/app');

  // Existing users see the one-time intro once.
  const dialog = page.getByRole('dialog', { name: 'Check-ins are now Weekly Progress' });
  if (status.showIntro) {
    await expect(dialog).toBeVisible();
    await dialog.getByRole('button', { name: 'Not now' }).click();
  }
  await expect(page.getByText('Your week in 5 questions')).toBeVisible();

  const started = Date.now();
  await page.getByRole('link', { name: 'Start' }).click();
  await expect(page.getByText('Take a minute to look back on the past 7 days. There are no right or wrong answers.')).toBeVisible();
  await page.getByRole('button', { name: 'Start' }).click();
  await expect(page.getByRole('img', { name: 'Question 1 of 5' })).toBeVisible();
  await answer(page, ['Okay', 'Not at all', 'Several days', 'Several days', 'More than half the days']);
  // Mood ≥ 2 → the safety follow-up, calm and non-judgmental.
  await expect(page.getByText(/support is here if you need it/)).toBeVisible();
  await answer(page, ['No']);
  await expect(page.getByText('This week', { exact: true })).toBeVisible();
  await expect(page.getByText(/^(Doing okay|Some signs to watch|Having a hard time)$/).first()).toBeVisible();
  await expect(page.getByText(/isn't a diagnosis/)).toBeVisible();
  await expect(page.getByText(/depress/i)).toHaveCount(0);
  expect(Date.now() - started).toBeLessThan(60_000);

  // The week is now in the 12-week chart, and the card is gone.
  await page.goto('/app/weekly-progress');
  await expect(page.getByRole('img', { name: 'Your last 12 weeks' })).toBeVisible();
  await expect(page.getByText('Your week in 5 questions')).toHaveCount(0);
});

test('"Yes" to the safety question opens Emergency Support at once', async ({ page }) => {
  await freshPatient(page, 'wp-yes');
  await forceDue(page);
  let sent: Record<string, unknown> | null = null;
  await page.route('**/api/v1/weekly-progress', async (route) => {
    sent = route.request().postDataJSON();
    await route.fulfill({
      status: 201,
      json: {
        record: { id: 'r1', submittedAt: new Date().toISOString(), total: 9, band: 'moderate', scores: { wp_overall: 2, wp_sleep: 1, wp_interest: 2, wp_energy: 2, wp_mood: 2 }, trend: 'first_week', flags: ['core_mood_signs'] },
        previous: null, areas: {}, nextStep: 'extra_support', phq9Early: false, disclaimer: {},
        supportEvent: { id: '00000000-0000-4000-8000-000000000001', trigger: 'weekly_progress_safety', level: 'emergency', createdAt: new Date().toISOString() },
      },
    });
  });
  await page.goto('/app/weekly-progress/start');
  await page.getByRole('button', { name: 'Start' }).click();
  await answer(page, ['Not so good', 'Not at all', 'More than half the days', 'More than half the days', 'More than half the days']);
  await answer(page, ['Yes']);
  await expect(page).toHaveURL(/\/app\/support\?event=00000000-0000-4000-8000-000000000001/);
  expect(sent).toMatchObject({ safety: 'yes', source: 'web', answers: { wp_overall: 2, wp_sleep: 0, wp_interest: 2, wp_energy: 2, wp_mood: 2 } });
  expect(sent).not.toHaveProperty('total'); // the server scores; the client never does
});

test(`"I'd rather not say" offers gentle support that can be closed`, async ({ page }) => {
  await freshPatient(page, 'wp-decline');
  await forceDue(page);
  await page.route('**/api/v1/weekly-progress', (route) => route.fulfill({
    status: 201,
    json: {
      record: { id: 'r2', submittedAt: new Date().toISOString(), total: 3, band: 'low', scores: { wp_overall: 3, wp_sleep: 0, wp_interest: 0, wp_energy: 0, wp_mood: 0 }, trend: 'first_week', flags: [] },
      previous: null, areas: {}, nextStep: 'encourage', phq9Early: false, disclaimer: {},
      supportEvent: { id: '00000000-0000-4000-8000-000000000002', trigger: 'weekly_progress_safety', level: 'extra_support', createdAt: new Date().toISOString() },
    },
  }));
  await page.goto('/app/weekly-progress/start');
  await page.getByRole('button', { name: 'Start' }).click();
  await answer(page, ['Poor', 'Not at all', 'Not at all', 'Not at all', 'Not at all']); // overall Poor → follow-up
  await answer(page, ["I'd rather not say"]);
  const gentle = page.getByRole('dialog', { name: "We're here for you" });
  await expect(gentle).toBeVisible();
  await expect(gentle.getByRole('link', { name: 'See helplines' })).toBeVisible();
  await gentle.getByRole('button', { name: 'Close' }).click();
  await expect(gentle).toHaveCount(0);
  await expect(page.getByText(/isn't a diagnosis/)).toBeVisible();
});

test('a slow double tap on the last question never answers the safety question by accident', async ({ page }) => {
  await freshPatient(page, 'wp-burst');
  await forceDue(page);
  let posted = 0;
  await page.route('**/api/v1/weekly-progress', async (route) => {
    posted++;
    await route.fulfill({
      status: 201,
      json: {
        record: { id: 'r3', submittedAt: new Date().toISOString(), total: 7, band: 'moderate', scores: { wp_overall: 1, wp_sleep: 0, wp_interest: 1, wp_energy: 1, wp_mood: 2 }, trend: 'first_week', flags: [] },
        previous: null, areas: {}, nextStep: 'extra_support', phq9Early: false, disclaimer: {}, supportEvent: null,
      },
    });
  });
  await page.goto('/app/weekly-progress/start');
  await page.getByRole('button', { name: 'Start' }).click();
  await answer(page, ['Okay', 'Not at all', 'Several days', 'Several days']);
  await expect(page.getByRole('img', { name: 'Question 5 of 5' })).toBeVisible();
  await readingPause(page);
  // Mood "More than half the days" → the safety question follows, its options where the finger is.
  const box = (await page.getByRole('radio', { name: 'More than half the days', exact: true }).boundingBox())!;
  for (let k = 0; k < 3; k++) {
    await page.mouse.click(box.x + box.width / 2, box.y + box.height / 2);
    await page.waitForTimeout(120);
  }
  await page.waitForTimeout(500);
  await expect(page.getByText(/support is here if you need it/)).toBeVisible(); // still asking
  expect(posted).toBe(0); // nothing sent, nothing chosen for them
  await expect(page).toHaveURL(/\/app\/weekly-progress\/start$/);
  // A deliberate answer then works.
  await readingPause(page);
  await page.getByRole('radio', { name: 'No', exact: true }).click();
  await expect(page.getByText(/isn't a diagnosis/)).toBeVisible();
  expect(posted).toBe(1);
});
