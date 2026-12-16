import { expect, test, type Page } from '@playwright/test';
import { freshPatient } from './helpers';

// Chromium's fake microphone plays a steady tone, so real audio is recorded and uploaded.
test.use({
  launchOptions: { args: ['--use-fake-device-for-media-stream', '--use-fake-ui-for-media-stream'] },
  permissions: ['microphone'],
});
test.describe.configure({ timeout: 120_000 });

async function record(page: Page, ms = 2500) {
  await page.getByRole('tab', { name: 'Voice' }).click();
  await expect(page.getByText("Voice notes are private and aren't checked by anyone.")).toBeVisible();
  await page.getByRole('button', { name: 'Start recording' }).click();
  await expect(page.getByText('Recording', { exact: true })).toBeVisible();
  await page.waitForTimeout(ms);
  await page.getByRole('button', { name: 'Stop' }).click();
  await expect(page.getByRole('heading', { name: 'Listen before you save' })).toBeVisible();
}

test('voice note: record, listen back, save; it shows in the list with no transcript anywhere', async ({ page }) => {
  await freshPatient(page, 'vj');
  await page.goto('/app/journal');
  await record(page);
  await expect(page.getByLabel('Your recording')).toBeVisible();
  await expect(page.getByRole('link', { name: 'Get support now' }).last()).toBeVisible();

  await page.getByLabel('Title (optional)').fill('Walk home');
  await page.getByRole('radio', { name: 'Good' }).click();
  const upload = page.waitForResponse((r) => r.url().endsWith('/api/v1/journal/voice') && r.request().method() === 'POST');
  await page.getByRole('button', { name: 'Save', exact: true }).click();
  const res = await upload;
  expect(res.status()).toBe(201);
  const body = await res.json();
  expect(body.entry).toMatchObject({ type: 'voice', title: 'Walk home', feeling: 4, audioStatus: 'ready', text: '' });
  expect(JSON.stringify(body)).not.toMatch(/transcript|summary/i);

  await expect(page.getByRole('status').filter({ hasText: 'Your voice note is saved.' })).toBeVisible();
  await expect(page.getByText('Walk home')).toBeVisible();
  await expect(page.getByText(/what we heard|transcrib/i)).toHaveCount(0);
});

test('offline: the note is kept on this device, then uploads once, when the connection returns', async ({ page, context }) => {
  await freshPatient(page, 'vjoff');
  await page.goto('/app/journal');
  await record(page);
  await page.getByLabel('Title (optional)').fill('Offline note');

  await context.setOffline(true);
  await page.getByRole('button', { name: 'Save', exact: true }).click();
  await expect(page.getByText("Saved on this device, will upload when you're online.")).toBeVisible();
  await expect(page.getByText('Waiting to upload')).toBeVisible();
  await expect(page.getByLabel('Play Offline note')).toBeVisible(); // playable from the device meanwhile

  const uploads: number[] = [];
  page.on('response', (r) => r.url().endsWith('/api/v1/journal/voice') && uploads.push(r.status()));
  await context.setOffline(false);
  await expect(page.getByText('Waiting to upload')).toHaveCount(0, { timeout: 30_000 });
  await expect(page.getByText('Offline note')).toBeVisible();
  expect(uploads.filter((s) => s === 201)).toHaveLength(1);
});

test('a blocked microphone explains how to allow it and offers Write instead', async ({ page }) => {
  await page.addInitScript(() => {
    navigator.mediaDevices.getUserMedia = () => Promise.reject(new DOMException('blocked', 'NotAllowedError'));
  });
  await freshPatient(page, 'vjdeny');
  await page.goto('/app/journal');
  await page.getByRole('tab', { name: 'Voice' }).click();
  await page.getByRole('button', { name: 'Start recording' }).click();
  await expect(page.getByRole('alert')).toContainText('The microphone is blocked.');
  await page.getByRole('button', { name: 'Write instead' }).click();
  await expect(page.getByRole('tab', { name: 'Write' })).toHaveAttribute('aria-selected', 'true');
});
