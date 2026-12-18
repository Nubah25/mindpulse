import { expect, test, type Page } from '@playwright/test';
import { freshPatient } from './helpers';

const headersFor = async (page: Page, email: string) => {
  const login = await page.request.post('/api/v1/auth/login', { data: { email, password: 'Passw0rd!x' } });
  return { Authorization: `Bearer ${(await login.json()).accessToken}` };
};
const hexId = () => Array.from({ length: 32 }, () => Math.floor(Math.random() * 16).toString(16)).join('');

/**
 * Safe Box on the web: kept with the account, so the phone and the web show the same items. "Save to Safe Box" can
 * always be pressed and says what is missing; a link without https:// is accepted, as on the phone.
 */

const PNG = Buffer.from(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
  'base64',
);

async function openAdd(page: Page) {
  await page.getByRole('button', { name: '+ Add something comforting' }).click();
  const d = page.getByRole('dialog', { name: 'Add something comforting' });
  await expect(d).toBeVisible();
  return d;
}

test('Save says what is missing, then saves a note, a photo and a link typed without https', async ({ page }) => {
  await freshPatient(page, 'sbox');
  await page.goto('/app/safebox');

  // A note with no title: Save works and explains, instead of staying grey.
  let d = await openAdd(page);
  await d.getByRole('button', { name: 'Note', exact: true }).click();
  const save = d.getByRole('button', { name: 'Save to Safe Box' });
  await expect(save).toBeEnabled();
  await save.click();
  await expect(d.getByText('Give it a title first.')).toBeVisible();
  await expect(d.getByText('Write your note first.')).toBeVisible();
  await d.locator('#sb-note').fill('You are doing okay.');
  await expect(d.getByText('Write your note first.')).toBeHidden();
  await d.getByLabel('Title', { exact: true }).fill('Kind words');
  await save.click();
  await expect(d).toBeHidden();
  await page.getByRole('tab', { name: 'Notes', exact: true }).click();
  await expect(page.getByText('Kind words')).toBeVisible();

  // A photo: without a file it asks for one.
  d = await openAdd(page);
  await d.getByRole('button', { name: 'Photo', exact: true }).click();
  await d.getByLabel('Title', { exact: true }).fill('Calm colour');
  await d.getByRole('button', { name: 'Save to Safe Box' }).click();
  await expect(d.getByText('Choose or take a photo first.')).toBeVisible();
  await d.locator('input[type=file]').setInputFiles({ name: 'calm.png', mimeType: 'image/png', buffer: PNG });
  await d.getByRole('button', { name: 'Save to Safe Box' }).click();
  await expect(d).toBeHidden();
  await page.getByRole('tab', { name: 'Photos', exact: true }).click();
  await expect(page.getByRole('img', { name: 'Calm colour' })).toBeVisible();

  // A playlist link typed the way people copy it, without https://.
  d = await openAdd(page);
  await d.getByRole('button', { name: 'Playlist', exact: true }).click();
  await d.getByLabel('Title', { exact: true }).fill('Calm songs');
  await d.getByLabel('Link').fill('not a link');
  await d.getByRole('button', { name: 'Save to Safe Box' }).click();
  await expect(d.getByText(/Add a link, like https:\/\/open\.spotify\.com/)).toBeVisible();
  await d.getByLabel('Link').fill('open.spotify.com/playlist/calm');
  await d.getByRole('button', { name: 'Save to Safe Box' }).click();
  await expect(d).toBeHidden();
  await page.getByRole('tab', { name: 'Playlists', exact: true }).click();
  await expect(page.getByRole('link', { name: /Open/ })).toHaveAttribute('href', 'https://open.spotify.com/playlist/calm');

  // Everything is still there after a reload.
  await page.reload();
  await page.getByRole('tab', { name: 'Notes', exact: true }).click();
  await expect(page.getByText('Kind words')).toBeVisible();
});

test('a voice note uploaded from a file saves; without audio it asks for one', async ({ page }) => {
  await freshPatient(page, 'sbvo');
  await page.goto('/app/safebox');
  const d = await openAdd(page);
  await d.getByRole('button', { name: 'Voice note', exact: true }).click();
  await d.getByLabel('Title', { exact: true }).fill('Mum saying hello');
  await d.getByRole('button', { name: 'Save to Safe Box' }).click();
  await expect(d.getByText('Record something or choose an audio file first.')).toBeVisible();
  // A tiny silent WAV file.
  const wav = Buffer.alloc(44 + 1600);
  wav.write('RIFF', 0); wav.writeUInt32LE(36 + 1600, 4); wav.write('WAVEfmt ', 8); wav.writeUInt32LE(16, 16);
  wav.writeUInt16LE(1, 20); wav.writeUInt16LE(1, 22); wav.writeUInt32LE(8000, 24); wav.writeUInt32LE(16000, 28);
  wav.writeUInt16LE(2, 32); wav.writeUInt16LE(16, 34); wav.write('data', 36); wav.writeUInt32LE(1600, 40);
  await d.locator('input[type=file]').setInputFiles({ name: 'hello.wav', mimeType: 'audio/wav', buffer: wav });
  await d.getByRole('button', { name: 'Save to Safe Box' }).click();
  await expect(d).toBeHidden();
  await page.getByRole('tab', { name: 'Voice notes', exact: true }).click();
  await expect(page.getByText('Mum saying hello')).toBeVisible();
});

test('items saved on the phone show on the web, open, can be edited and deleted, and the deletion reaches the server', async ({ page }) => {
  const email = await freshPatient(page, 'sbsync');
  const headers = await headersFor(page, email);
  // What the phone sends: the item with its own id, then its file.
  const photo = hexId();
  const note = hexId();
  expect((await page.request.put(`/api/v1/safebox/items/${photo}`, { headers, data: { kind: 'photo', title: 'From my phone' } })).status()).toBe(201);
  expect((await page.request.post(`/api/v1/safebox/items/${photo}/file`, { headers: { ...headers, 'Content-Type': 'image/png' }, data: PNG })).status()).toBe(201);
  expect((await page.request.put(`/api/v1/safebox/items/${note}`, { headers, data: { kind: 'note', title: 'Phone note', text: 'Written on Android' } })).status()).toBe(201);

  await page.goto('/app/safebox');
  await expect(page.getByRole('img', { name: 'From my phone' })).toBeVisible();
  await page.getByRole('button', { name: 'Open: From my phone' }).click();
  const viewer = page.getByRole('dialog', { name: 'From my phone' });
  await expect(viewer.getByRole('img', { name: 'From my phone' })).toBeVisible();
  await viewer.getByRole('button', { name: 'Close' }).click();

  await page.getByRole('tab', { name: 'Notes', exact: true }).click();
  await expect(page.getByText('Written on Android')).toBeVisible();
  await page.getByRole('button', { name: 'Edit: Phone note' }).click();
  const d = page.getByRole('dialog', { name: 'Edit' });
  await d.locator('#sb-note').fill('Edited on the web');
  await d.getByRole('button', { name: 'Save changes' }).click();
  await expect(d).toBeHidden();
  await expect(page.getByText('Edited on the web')).toBeVisible();
  const list = await (await page.request.get('/api/v1/safebox/items', { headers })).json();
  expect(list.items.find((i: { id: string }) => i.id === note).text).toBe('Edited on the web');

  page.once('dialog', (dlg) => void dlg.accept());
  await page.getByRole('button', { name: 'Remove from Safe Box' }).click();
  await expect(page.getByText('Edited on the web')).toBeHidden();
  const after = await (await page.request.get('/api/v1/safebox/items', { headers })).json();
  expect(after.items.map((i: { id: string }) => i.id)).toEqual([photo]);

  // Made on the phone while this page is open: it shows within the 15-second refresh.
  await page.request.put(`/api/v1/safebox/items/${hexId()}`, { headers, data: { kind: 'note', title: 'Just now', text: 'While the web was open' } });
  await expect(page.getByText('While the web was open')).toBeVisible({ timeout: 25_000 });
});

test('items kept only in this browser by the older version move to the account once', async ({ page }) => {
  const email = await freshPatient(page, 'sbmove');
  const login = await (await page.request.post('/api/v1/auth/login', { data: { email, password: 'Passw0rd!x' } })).json();
  const headers = { Authorization: `Bearer ${login.accessToken}` };
  const userId = login.user.id as string;
  expect(userId).toBeTruthy();
  await page.goto('/app/safebox');
  await expect(page.getByRole('button', { name: '+ Add something comforting' })).toBeVisible();
  // Two items where the older version kept them: IndexedDB, encrypted in the browser.
  const ids = await page.evaluate(async (uid) => {
    const mod = await import('/src/lib/safebox.ts');
    const a = crypto.randomUUID();
    const b = crypto.randomUUID();
    await mod.putItem(uid, { id: a, kind: 'note', title: 'Old browser note', text: 'From before', createdAt: '2026-11-01T10:00:00.000Z' });
    await mod.putItem(uid, { id: b, kind: 'playlist', title: 'Old browser link', text: 'https://open.spotify.com/playlist/old', createdAt: '2026-11-02T10:00:00.000Z' });
    return [a, b];
  }, userId);
  await page.reload();
  await page.getByRole('tab', { name: 'Notes', exact: true }).click();
  await expect(page.getByText('From before')).toBeVisible();
  // On the server now, with the same ids, and no longer only in the browser.
  await expect.poll(async () => ((await (await page.request.get('/api/v1/safebox/items', { headers })).json()).items as { id: string }[]).map((i) => i.id).sort()).toEqual([...ids].sort());
  await expect.poll(() => page.evaluate(async (uid) => (await (await import('/src/lib/safebox.ts')).listItems(uid)).length, userId)).toBe(0);
  await expect(page.getByText('Not synced yet')).toBeHidden();
  await page.getByRole('tab', { name: 'Playlists', exact: true }).click();
  await expect(page.getByText('Old browser link')).toBeVisible();
});
