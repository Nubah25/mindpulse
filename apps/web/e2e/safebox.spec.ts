import { expect, test, type Page } from '@playwright/test';
import { freshPatient } from './helpers';

/**
 * Safe Box on the web: "Save to Safe Box" can always be pressed. If something is missing it says what, next to
 * that field (it used to stay grey with no reason given). A link without https:// is accepted, as on the phone.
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
