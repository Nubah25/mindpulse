import { expect, test } from '@playwright/test';
import { freshPatient } from './helpers';

/** Music: pick a mood → play → favourite → make a playlist → reorder → remove (undo) → delete. */
test('music for your mood, favourites and playlists', async ({ page }) => {
  await freshPatient(page, 'music');
  await page.getByRole('link', { name: 'Music' }).first().click();
  await expect(page.getByRole('heading', { name: 'Music', level: 1 })).toBeVisible();

  // Pick a mood; the bundled (always available) tracks are listed with play buttons.
  await page.getByRole('radio', { name: /Anxious/ }).click();
  await expect(page.getByRole('radio', { name: /Anxious/ })).toHaveAttribute('aria-checked', 'true');
  await expect(page.getByRole('switch', { name: 'Instrumental only' })).toBeChecked();
  const firstPlay = page.getByRole('button', { name: /^Play / }).first();
  await expect(firstPlay).toBeVisible();

  // Play all → the mini-player appears and keeps playing across pages.
  await page.getByRole('button', { name: /Play all/ }).click();
  const mini = page.getByRole('button', { name: /^Open the player/ });
  await expect(mini).toBeVisible();
  await page.getByRole('link', { name: 'Today' }).first().click();
  await expect(mini).toBeVisible();
  await mini.click();
  await expect(page.getByRole('dialog', { name: 'Now playing' })).toBeVisible();
  // Every track names its source and licence (bundled, or Jamendo when a key is set).
  await expect(page.getByRole('dialog', { name: 'Now playing' }).getByText(/^Source: /)).toBeVisible();
  await page.getByRole('button', { name: /Close/ }).first().click();
  await page.goto('/app/music');
  // The page starts from the last mood picked in Music (never from a check-in).
  await expect(page.getByText('Your last pick')).toBeVisible();
  await expect(page.getByRole('radio', { name: /Anxious/ })).toHaveAttribute('aria-checked', 'true');
  // Switch to a mood not played yet (a mix skips songs just played, so favouriting would reshuffle it).
  await page.getByRole('radio', { name: /Happy/ }).click();
  await expect(page.getByRole('radio', { name: /Happy/ })).toHaveAttribute('aria-checked', 'true');
  await expect(page.getByRole('button', { name: /^Play / }).first()).toBeVisible();

  // Favourite two songs.
  const favButtons = page.getByRole('button', { name: /^Add .* to favourites$/ });
  const firstTitle = (await favButtons.first().getAttribute('aria-label'))!.replace(/^Add (.*) to favourites$/, '$1');
  await favButtons.first().click();
  await expect(page.getByRole('button', { name: `Remove ${firstTitle} from favourites` })).toBeVisible();
  const second = page.getByRole('button', { name: /^Add .* to favourites$/ }).first();
  const secondTitle = (await second.getAttribute('aria-label'))!.replace(/^Add (.*) to favourites$/, '$1');
  await second.click();
  await expect(page.getByRole('button', { name: `Remove ${secondTitle} from favourites` })).toBeVisible(); // saved
  await page.getByRole('tab', { name: 'Favourites' }).click();
  await expect(page.getByRole('list', { name: 'Favourites' }).getByRole('listitem')).toHaveCount(2);

  // A YouTube link that isn't one is refused kindly.
  await page.getByLabel('Paste a YouTube link').fill('https://example.com/video');
  await page.getByRole('button', { name: 'Add', exact: true }).click();
  await expect(page.getByText("That doesn't look like a YouTube video link.")).toBeVisible();

  // Copy a starter playlist, open it, reorder, remove with undo, then delete it.
  await page.getByRole('tab', { name: 'Playlists' }).click();
  await page.getByRole('button', { name: 'Copy' }).first().click();
  await expect(page.getByText('Copied to your playlists.')).toBeVisible();
  await page.getByRole('button', { name: 'Calm down 4 songs' }).click();
  const list = page.getByRole('list', { name: 'Calm down' });
  await expect(list.getByRole('listitem')).toHaveCount(4);
  const titles = async () => (await list.locator('li span.font-medium').allInnerTexts()).map((x) => x.replace(/^♪\s*/, ''));
  const before = await titles();
  await page.getByRole('button', { name: /Reorder/ }).click();
  await page.getByRole('button', { name: `Move ${before[1]} up` }).click();
  await expect.poll(titles).toEqual([before[1], before[0], ...before.slice(2)]);
  await page.getByRole('button', { name: 'Done' }).click();
  await page.reload();
  await expect.poll(titles).toEqual([before[1], before[0], ...before.slice(2)]); // saved on the server

  await page.getByRole('button', { name: `Remove ${before[2]}` }).click();
  await expect(list.getByRole('listitem')).toHaveCount(3);
  await page.getByRole('button', { name: 'Undo' }).click();
  await expect.poll(titles).toEqual([before[1], before[0], ...before.slice(2)]);

  page.once('dialog', (d) => void d.accept());
  await page.getByRole('button', { name: 'Delete playlist' }).click();
  await expect(page.getByText('No playlists yet. Make one, or copy a starter.')).toBeVisible();
});
