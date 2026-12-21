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
  await page.getByRole('tab', { name: 'My Library' }).click();
  await expect(page.getByRole('list', { name: 'Songs' }).getByRole('listitem')).toHaveCount(2);

  // Removing a song (♥ → ♡) hides it at once, with Undo for a few seconds.
  await page.getByRole('list', { name: 'Songs' }).getByRole('button', { name: `Remove ${firstTitle} from favourites` }).click();
  await expect(page.getByRole('list', { name: 'Songs' }).getByRole('listitem')).toHaveCount(1);
  await page.getByRole('button', { name: 'Undo' }).click();
  await expect(page.getByRole('list', { name: 'Songs' }).getByRole('listitem')).toHaveCount(2);
  await page.getByLabel('Filter your songs').fill(secondTitle.slice(0, 6));
  await expect(page.getByRole('list', { name: 'Songs' }).getByText(secondTitle)).toBeVisible();
  await page.getByLabel('Filter your songs').fill('');

  // A YouTube link that isn't one is refused kindly.
  await page.getByLabel('Paste a YouTube link').fill('https://example.com/video');
  await page.getByRole('button', { name: 'Add', exact: true }).click();
  await expect(page.getByText("That doesn't look like a YouTube video link.")).toBeVisible();

  // Copy a starter playlist, open it, reorder, remove with undo, then delete it (and undo that).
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
  await page.getByRole('button', { name: 'Undo' }).click();
  await expect(page.getByRole('button', { name: 'Calm down 4 songs' })).toBeVisible();
});

/**
 * The large catalogue: search → play → change page, still playing → ♡ add to My Library → new playlist →
 * add the song → reload, still there. Run with the providers off (as in CI), so search answers from the
 * bundled songs and nothing calls Audius or Jamendo.
 */
test('search, play, save to My Library and a playlist, and it is all still there after a reload', async ({ page }) => {
  test.setTimeout(120_000);
  await freshPatient(page, 'music-search');
  await page.goto('/app/music');
  // The home: categories and rows, each with "See all".
  await expect(page.getByRole('navigation', { name: 'Browse' }).getByRole('button', { name: 'Sleep' })).toBeVisible();
  await expect(page.getByRole('button', { name: 'See all: Calm & Relax' })).toBeVisible();

  // Before typing: the category chips. Then search (from 2 characters).
  const search = page.getByLabel('Search music');
  await search.click();
  await expect(page.getByRole('region', { name: 'Recent searches and categories' })).toBeVisible();
  await search.fill('still water');
  await search.press('Enter');
  const results = page.getByRole('list', { name: 'Results for still water' });
  const row = results.getByRole('listitem').filter({ has: page.getByText('Still Water', { exact: true }) }).first();
  await expect(row).toBeVisible({ timeout: 20_000 });

  // Play → the mini-player; it keeps playing on another page.
  await row.getByRole('button', { name: 'Play Still Water' }).click();
  const mini = page.getByRole('button', { name: /^Open the player/ });
  await expect(mini).toBeVisible({ timeout: 20_000 });
  await page.getByRole('link', { name: 'Today' }).first().click();
  await expect(mini).toBeVisible();
  await page.goto('/app/music');

  // ♡ → ♥ In Library.
  await search.fill('still water');
  await row.getByRole('button', { name: 'Add Still Water to My Library' }).click();
  await expect(row.getByRole('button', { name: 'Still Water is in My Library. Remove it' })).toBeVisible();

  // ⋯ → Add to playlist → a new playlist with this song.
  await row.getByRole('button', { name: 'More for Still Water' }).click();
  await row.getByRole('button', { name: /Add to playlist/ }).click();
  const dialog = page.getByRole('dialog', { name: 'Add to playlist' });
  await dialog.getByPlaceholder('New playlist').fill('Evening');
  await dialog.getByRole('button', { name: 'Add', exact: true }).click();
  await expect(dialog.getByText('Added to Evening.')).toBeVisible();
  await dialog.getByRole('button', { name: 'Close' }).click();

  // Reload: still saved.
  await page.reload();
  await page.getByRole('tab', { name: 'My Library' }).click();
  await expect(page.getByRole('list', { name: 'Songs' }).getByText('Still Water')).toBeVisible();
  await page.getByRole('tab', { name: 'Playlists' }).click();
  await page.getByRole('button', { name: /^Evening/ }).click();
  await expect(page.getByRole('list', { name: 'Evening' }).getByText('Still Water')).toBeVisible();
});

/** A pause in typing repeats the search in more depth. The results stay in place meanwhile, so an open menu stays open. */
test('search results stay on screen, menu open, while the fuller search loads', async ({ page }) => {
  await freshPatient(page, 'music-steady');
  let release = () => {};
  const held = new Promise<void>((r) => { release = r; });
  await page.route(/\/music\/search\?.*settled=true/, async (r) => { await held; await r.continue(); });
  await page.goto('/app/music');
  const fuller = page.waitForRequest(/\/music\/search\?.*settled=true/);
  await page.getByLabel('Search music').fill('still water');
  const row = page.getByRole('list', { name: 'Results for still water' }).getByRole('listitem')
    .filter({ has: page.getByText('Still Water', { exact: true }) }).first();
  await row.getByRole('button', { name: 'More for Still Water' }).click();
  await fuller;
  await page.waitForTimeout(300);
  await expect(row.getByRole('button', { name: /Add to playlist/ })).toBeVisible({ timeout: 2000 });
  const answered = page.waitForResponse(/\/music\/search\?.*settled=true/);
  release();
  await answered;
  await page.waitForTimeout(300);
  await expect(row.getByRole('button', { name: /Add to playlist/ })).toBeVisible({ timeout: 2000 });
});

/** A playlist with a song its provider removed: greyed out, skipped by Play all, removable. And 500 songs scroll. */
test('playlist: a removed song is greyed out and skipped; a long playlist scrolls to its end', async ({ page }) => {
  test.setTimeout(120_000);
  await freshPatient(page, 'music-gone');
  let size = 3;
  // The real answer for a copied starter, with its first song marked as gone and repeated up to [size] songs.
  await page.route(/\/api\/v1\/music\/playlists\/[0-9a-f-]{36}$/, async (route) => {
    if (route.request().method() !== 'GET') return route.continue();
    const res = await route.fetch();
    const body = await res.json();
    const base = body.tracks[1];
    body.tracks = [{ ...body.tracks[0], title: 'Old song', available: false }, ...Array.from({ length: size - 1 }, (_, i) => ({ ...base, id: `${base.id}-${i}`, title: `Track ${i + 1}` }))];
    await route.fulfill({ response: res, json: body });
  });
  await page.goto('/app/music?tab=library&lib=playlists');
  await page.getByRole('button', { name: 'Copy' }).first().click();
  await page.getByRole('button', { name: /^Calm down/ }).click();
  const list = page.getByRole('list', { name: 'Calm down' });
  const gone = list.getByRole('listitem').filter({ hasText: 'Old song' });
  await expect(gone.getByText(/Unavailable/)).toBeVisible();
  await expect(gone.getByRole('button', { name: 'Remove Old song' })).toBeVisible();
  await expect(gone.getByRole('button', { name: /Play/ })).toHaveCount(0);
  await page.getByRole('button', { name: /Play all/ }).click();
  await expect(page.getByRole('button', { name: /^Open the player.*Track 1/ })).toBeVisible();

  size = 500;
  await page.reload();
  await expect(list.getByRole('listitem')).toHaveCount(500);
  await list.getByText('Track 499', { exact: true }).scrollIntoViewIfNeeded();
  await expect(list.getByText('Track 499', { exact: true })).toBeInViewport();
});

/** The player: Up next, ♡ from the mini-player, the song kept (paused) after a reload, forgotten on sign-out. */
test('player: up next, heart, the last song waits paused after a reload, and signing out forgets it', async ({ page }) => {
  test.setTimeout(120_000);
  await freshPatient(page, 'music-player');
  await page.goto('/app/music');
  await page.getByRole('radio', { name: /Anxious/ }).click();
  await page.getByRole('button', { name: /Play all/ }).click();
  const mini = page.getByRole('button', { name: /^Open the player/ });
  await expect(mini).toBeVisible();
  const first = (await mini.innerText()).split('\n').find((x) => x && !x.startsWith('Open the player'))!.trim();

  // Full player: Up next lists the coming songs; tapping one plays it.
  await mini.click();
  const full = page.getByRole('dialog', { name: 'Now playing' });
  await full.getByRole('button', { name: /Up next/ }).click();
  const coming = full.getByRole('region', { name: 'Up next' }).getByRole('button');
  await expect(coming.first()).toBeVisible();
  const target = (await coming.nth(1).locator('span.font-medium').innerText()).trim();
  await coming.nth(1).click();
  await expect(full.getByRole('heading', { level: 2, name: target })).toBeVisible();
  await expect(full.getByText(/^Source: /)).toBeVisible();
  await full.getByRole('button', { name: /Close/ }).first().click();
  expect(target).not.toBe(first);

  // ♡ in the mini-player saves the playing song to Favourites.
  await page.getByRole('button', { name: `Add ${target} to favourites` }).last().click();
  await expect(page.getByRole('button', { name: `Remove ${target} from favourites` }).last()).toBeVisible();

  // A reload: the same song waits, paused (nothing starts without a tap).
  await page.waitForTimeout(5500); // the position is remembered every few seconds
  await page.reload();
  await expect(mini).toBeVisible();
  await expect(mini).toContainText(target);
  await expect(page.getByRole('button', { name: 'Play', exact: true }).last()).toBeVisible();
  expect(await page.evaluate(() => Object.keys(localStorage).some((k) => k.startsWith('mindpulse.music.last.')))).toBe(true);

  // Signing out forgets it.
  await page.getByRole('button', { name: 'Sign out' }).first().click();
  await expect(page).toHaveURL(/\/login/);
  expect(await page.evaluate(() => Object.keys(localStorage).some((k) => k.startsWith('mindpulse.music.last.')))).toBe(false);
});

/** Both open at once, with live push off (as on the hosted site): what the phone saves shows on the web by itself. */
test('a song and a playlist saved on the phone appear on the open web page within half a minute', async ({ page }) => {
  test.setTimeout(150_000);
  const email = await freshPatient(page, 'music-sync');
  await page.route('**/api/v1/realtime', (r) => r.fulfill({ json: { enabled: false } }));
  await page.route('**/socket.io/**', (r) => r.abort());
  const login = await (await page.request.post('/api/v1/auth/login', { data: { email, password: 'Passw0rd!x' } })).json();
  const headers = { Authorization: `Bearer ${login.accessToken}` };

  await page.goto('/app/music');
  const search = page.getByLabel('Search music');
  await search.fill('still water');
  await search.press('Enter');
  const row = page.getByRole('list', { name: 'Results for still water' }).getByRole('listitem')
    .filter({ has: page.getByText('Still Water', { exact: true }) }).first();
  await expect(row.getByRole('button', { name: 'Add Still Water to My Library' })).toBeVisible({ timeout: 20_000 });

  // "The phone": the same account saves the song and makes a playlist.
  const found = await (await page.request.get('/api/v1/music/search?q=still%20water&settled=true&cursor=&limit=20', { headers })).json();
  const ref = (found.items as { ref: string; title: string }[]).find((i) => i.title === 'Still Water')!.ref;
  expect((await page.request.put(`/api/v1/music/library/${encodeURIComponent(ref)}`, { headers })).status()).toBe(200);
  expect((await page.request.post('/api/v1/music/playlists', { headers, data: { name: 'From my phone' } })).status()).toBe(201);

  // No reload, no focus change: the heart on the search result follows.
  await expect(row.getByRole('button', { name: 'Still Water is in My Library. Remove it' })).toBeVisible({ timeout: 30_000 });
  await search.fill('');
  await page.getByRole('tab', { name: 'My Library' }).click();
  await expect(page.getByRole('list', { name: 'Songs' }).getByText('Still Water')).toBeVisible({ timeout: 30_000 });
  await page.getByRole('tab', { name: 'Playlists' }).click();
  await expect(page.getByRole('button', { name: /^From my phone/ })).toBeVisible({ timeout: 30_000 });
});
