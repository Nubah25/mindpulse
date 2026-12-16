import { expect, test, type Page } from '@playwright/test';
import { freshPatient } from './helpers';

// Chromium's fake microphone plays a steady tone, so real audio is recorded and uploaded.
test.use({
  launchOptions: { args: ['--use-fake-device-for-media-stream', '--use-fake-ui-for-media-stream'] },
  permissions: ['microphone'],
});
test.describe.configure({ timeout: 120_000 });

async function record(page: Page, ms = 2500) {
  await page.getByRole('tablist', { name: 'New entry' }).getByRole('tab', { name: 'Voice' }).click();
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
  await page.getByRole('tablist', { name: 'New entry' }).getByRole('tab', { name: 'Voice' }).click();
  await page.getByRole('button', { name: 'Start recording' }).click();
  await expect(page.getByRole('alert')).toContainText('The microphone is blocked.');
  await page.getByRole('button', { name: 'Write instead' }).click();
  await expect(page.getByRole('tab', { name: 'Write' })).toHaveAttribute('aria-selected', 'true');
});

async function saveNote(page: Page, title: string) {
  await record(page, 3000);
  await page.getByLabel('Title (optional)').fill(title);
  await page.getByRole('button', { name: 'Save', exact: true }).click();
  await expect(page.getByRole('status').filter({ hasText: 'Your voice note is saved.' })).toBeVisible();
}

test('playback: plays in the list, one at a time, streams with Range; the full player seeks, skips and changes speed', async ({ page }) => {
  await freshPatient(page, 'vjplay');
  await page.goto('/app/journal');
  await saveNote(page, 'First note');
  await saveNote(page, 'Second note');
  await page.getByRole('tablist', { name: 'Show' }).getByRole('tab', { name: 'Voice' }).click(); // the filter: voice notes only
  await expect(page.getByRole('button', { name: 'Play First note' })).toBeVisible();

  const ranges: number[] = [];
  page.on('response', (r) => r.url().includes('/journal-audio/') && ranges.push(r.status()));
  await page.getByRole('button', { name: 'Play First note' }).click();
  await expect(page.getByRole('button', { name: 'Pause First note' })).toBeVisible();
  await page.getByRole('button', { name: 'Play Second note' }).click();
  await expect(page.getByRole('button', { name: 'Pause Second note' })).toBeVisible();
  await expect(page.getByRole('button', { name: 'Play First note' })).toBeVisible(); // only one plays
  expect(ranges.some((s) => s === 206 || s === 200)).toBe(true);
  await page.getByRole('button', { name: 'Pause Second note' }).click();

  await page.getByRole('button', { name: 'First note', exact: true }).click();
  await expect(page.getByRole('heading', { name: 'First note' })).toBeVisible();
  const slider = page.getByRole('slider', { name: 'Position in the recording' });
  await expect(slider).toHaveAttribute('aria-valuetext', /0:00 of 0:0[23]/);
  await page.getByRole('button', { name: 'Play First note' }).click();
  await expect(page.getByRole('button', { name: 'Pause First note' })).toBeVisible();
  await page.getByRole('radio', { name: '1.5×' }).click();
  await expect(page.getByRole('radio', { name: '1.5×' })).toHaveAttribute('aria-checked', 'true');
  await page.getByRole('button', { name: 'Pause First note' }).click();
  await slider.focus();
  await page.keyboard.press('Home');
  await expect(slider).toHaveAttribute('aria-valuenow', '0');
  await page.keyboard.press('ArrowRight');
  await expect(slider).toHaveAttribute('aria-valuenow', /[23]/); // 5 s capped at the note's end
  await page.getByRole('button', { name: 'Back 10 seconds' }).click();
  await expect(slider).toHaveAttribute('aria-valuenow', '0');
});

test('an expired link during playback is renewed and carries on', async ({ page }) => {
  await freshPatient(page, 'vjexp');
  await page.goto('/app/journal');
  await saveNote(page, 'Expiring note');
  let first = true;
  await page.route('**/api/v1/journal-audio/**', (route) => {
    if (first) {
      first = false;
      return route.fulfill({ status: 410, contentType: 'application/json', body: '{"error":{"code":"link_expired"}}' });
    }
    return route.continue();
  });
  const links: string[] = [];
  page.on('request', (r) => r.url().includes('/audio-url') && links.push(r.url()));
  await page.getByRole('button', { name: 'Play Expiring note' }).click();
  await expect(page.getByRole('button', { name: 'Pause Expiring note' })).toBeVisible();
  expect(links.length).toBe(2); // a fresh link after the expired one
  await expect(page.getByText("This recording couldn't play right now.")).toHaveCount(0);
});

test('the opened note: rename, mood, download the original, delete with one confirmation', async ({ page }) => {
  await freshPatient(page, 'vjedit');
  await page.goto('/app/journal');
  await saveNote(page, 'Edit me');
  await page.getByRole('button', { name: 'Edit me', exact: true }).click();
  await page.getByLabel('Title', { exact: true }).fill('Evening walk');
  await page.getByRole('button', { name: 'Save title' }).click();
  await expect(page.getByRole('heading', { name: 'Evening walk' })).toBeVisible();
  await page.getByRole('radio', { name: 'Great' }).click();
  await expect(page.getByRole('radio', { name: 'Great' })).toHaveAttribute('aria-checked', 'true');

  const download = page.waitForEvent('download');
  await page.getByRole('button', { name: 'Download original' }).click();
  const file = await download;
  expect(file.suggestedFilename()).toMatch(/^voice-note-\d{4}-\d{2}-\d{2}\.(m4a|webm|ogg)$/);

  await page.getByRole('button', { name: 'Delete recording' }).click();
  await expect(page.getByText("Delete this recording? This can't be undone.")).toBeVisible();
  await page.getByRole('button', { name: 'Delete', exact: true }).click();
  await expect(page.getByRole('heading', { name: 'Journal', level: 1 })).toBeVisible();
  await expect(page.getByText('Evening walk')).toHaveCount(0);
});

test('the lowest mood brings a gentle support card (no redirect); Settings explains how voice notes are kept', async ({ page }) => {
  await freshPatient(page, 'vjc');
  await page.goto('/app/journal');
  await record(page, 1500);
  await page.getByRole('radio', { name: 'Very low' }).click();
  const upload = page.waitForResponse((r) => r.url().endsWith('/api/v1/journal/voice') && r.request().method() === 'POST');
  await page.getByRole('button', { name: 'Save', exact: true }).click();
  const body = await (await upload).json();
  expect(body.supportEvent?.level).toBe('comfort');

  const card = page.getByRole('region', { name: 'Thank you for sharing how you feel' });
  await expect(card).toBeVisible();
  await expect(page).toHaveURL(/\/app\/journal$/);
  await expect(card.getByRole('link', { name: 'Open My Safe Box' })).toHaveAttribute('href', '/app/safebox');
  await expect(card.getByRole('link', { name: 'Talk to the Companion' })).toHaveAttribute('href', '/app/chat');
  await expect(card.getByRole('link', { name: 'Get support now' })).toHaveAttribute('href', `/app/support?event=${body.supportEvent.id}`);
  await card.getByRole('button', { name: 'Talk to a Helpline' }).click();
  await expect(page.getByRole('dialog')).toBeVisible();
  await page.keyboard.press('Escape');
  await card.getByRole('button', { name: 'Close' }).click();
  await expect(card).toHaveCount(0);

  await page.goto('/app/settings');
  await expect(page.getByRole('heading', { name: 'Voice notes' })).toBeVisible();
  await expect(page.getByText("We don't turn them into text. You can delete them at any time.")).toBeVisible();
  await expect(page.getByText(/each link works for 24 hours/)).toBeVisible();
});
