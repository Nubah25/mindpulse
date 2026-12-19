import { readFileSync } from 'node:fs';
import { expect, test, type Page } from '@playwright/test';
import { freshPatient } from './helpers';

// Needs the Flutter embed built into public/games (`npm run build:games`).
const shots = process.env.E2E_SHOTS;
const snap = async (page: Page, name: string) => { if (shots) await page.screenshot({ path: `${shots}/${name}.png` }); };

async function login(page: Page, email: string) {
  await page.goto('/login');
  await page.getByLabel('Email').fill(email);
  await page.getByLabel('Password', { exact: true }).fill('MindPulse!2026');
  await page.getByRole('button', { name: 'Sign in' }).click();
  await page.waitForURL(/\/app$/);
}

async function enableSemantics(page: Page) {
  await expect(page.getByText('Opening the game…')).toHaveCount(0, { timeout: 60_000 });
  const f = page.frameLocator('iframe');
  // Flutter web keeps its accessibility tree off until asked; turn it on so we can use roles.
  await f.locator('flt-semantics-placeholder').evaluate((el: HTMLElement) => el.click());
  return f;
}

/** Opens a game straight from a link; its first launch shows the how-to-play card, which we close. */
async function openGame(page: Page, id: string) {
  await page.goto(`/app/games?play=${id}`);
  const f = await enableSemantics(page);
  await press(f, "Let's play");
  return f;
}

test.describe.configure({ timeout: 120_000 });

test('the hub: header, sound switch, mood row, and an illustrated card for Echoes of Joy', async ({ page }) => {
  await login(page, 'ayesha@demo.mindpulse.dev');
  await page.goto('/app/games');
  await expect(page.getByRole('heading', { name: 'Games', level: 1 })).toBeVisible();
  await expect(page.getByText('Play, relax and refresh your mind')).toBeVisible();
  const card = page.getByRole('button', { name: /Echoes of Joy/ });
  await expect(card).toBeVisible();
  await expect(card).toContainText('Match warm, happy moments');
  await expect(card).toContainText('Memory');
  // The card leads with the game's logo (the same SVG file as the app), 72 px, and it loads.
  const img = card.locator('img');
  await expect(img).toHaveAttribute('src', '/game-logos/echoes-of-joy.svg');
  await expect(img).toHaveAttribute('alt', ''); // decorative: the name is right next to it
  await expect.poll(() => img.evaluate((el: HTMLImageElement) => el.complete && el.naturalWidth > 0)).toBe(true);
  expect((await img.boundingBox())?.width).toBe(72);
  await expect(page.getByRole('group', { name: 'How are you feeling?' }).getByRole('button')).toHaveText(['Stressed', 'Angry', 'Low', 'Bored', 'Want to focus', 'Just relaxing']);
  await snap(page, 'g-hub');

  // A mood suggests the best available game, with the reason; choosing it again clears it.
  await page.getByRole('button', { name: 'Low' }).click();
  await expect(page.getByRole('button', { name: /Suggested for you.*Echoes of Joy.*Remember some warm moments/ })).toBeVisible();
  await snap(page, 'g-hub-suggested');
  await page.getByRole('button', { name: 'Low' }).click();
  await expect(page.getByText('Suggested for you')).toHaveCount(0);
});

test('one sound setting: the hub switch mutes the game too, and it is saved', async ({ page }) => {
  await freshPatient(page, 'games');
  await page.goto('/app/games');
  const saved = page.waitForResponse((r) => r.url().endsWith('/api/v1/games/settings') && r.request().method() === 'PUT');
  await page.getByRole('button', { name: 'Sound on — turn off' }).click();
  const body = await (await saved).json();
  expect(body).toMatchObject({ soundOn: false, volume: 0.6 });
  await expect(page.getByRole('button', { name: 'Sound off — turn on' })).toBeVisible();
  // In the game, the top bar's switch shows the same setting, and the pause sheet has one Sound switch and one volume.
  const f = await openGame(page, 'echoes_of_joy');
  await expect(f.getByRole('button', { name: 'Sound off — turn on', exact: true })).toBeVisible();
  await press(f, 'Pause');
  await expect(f.getByRole('switch', { name: 'Sound' })).toHaveCount(1);
  await expect(f.getByText('Volume', { exact: true })).toHaveCount(1); // one volume (disabled while muted)
  await expect(f.getByText('Music', { exact: true })).toHaveCount(0);
});

test('a card opens the intro (how to play, why it helps); Play starts the game with its how-to card the first time only', async ({ page }) => {
  await freshPatient(page, 'games');
  await page.goto('/app/games');
  await page.getByRole('button', { name: /Echoes of Joy/ }).click();
  const intro = page.getByRole('dialog', { name: 'Echoes of Joy' });
  await expect(intro).toBeVisible();
  await expect(intro.getByText(/Turn over two cards/)).toBeVisible();
  expect((await intro.locator('img[src="/game-logos/echoes-of-joy.svg"]').boundingBox())?.width).toBe(96);
  await snap(page, 'g-intro');
  await intro.getByRole('button', { name: /Play/ }).click();
  await expect(page).toHaveURL(/play=echoes_of_joy/);
  let f = await enableSemantics(page);
  await expect(f.getByRole('button', { name: "Let's play", exact: true })).toBeVisible();
  // While the game is open, the tab shows its logo (every icon link, so the browser can't pick MindPulse's).
  const icons = page.locator('link[rel="icon"]');
  await expect(icons).toHaveCount(2);
  for (const i of [0, 1]) await expect(icons.nth(i)).toHaveAttribute('href', '/game-logos/echoes-of-joy.svg');
  await snap(page, 'g-first-launch');
  await press(f, "Let's play");
  await leave(f);
  await expect(page).toHaveURL(/\/app\/games$/);
  // Back in MindPulse: its own icons again.
  await expect(icons.nth(0)).toHaveAttribute('href', /^\/favicon\.ico/);
  await expect(icons.nth(1)).toHaveAttribute('href', /^\/favicon\.svg/);
  await expect(icons.nth(0)).not.toHaveAttribute('type', /./);
  // Second time: straight into the game.
  await page.goto('/app/games?play=echoes_of_joy');
  f = await enableSemantics(page);
  await expect(f.getByRole('button', { name: 'Pause', exact: true })).toBeVisible();
  await expect(f.getByRole('button', { name: "Let's play", exact: true })).toHaveCount(0);
});

test('an old link to a retired game lands on the hub with a gentle note, never an error', async ({ page }) => {
  await freshPatient(page, 'games');
  await page.goto('/app/games?play=a_retired_game');
  await expect(page.getByText('This game has been retired. Try one of our new ones!')).toBeVisible();
  await expect(page).toHaveURL(/\/app\/games$/);
  await expect(page.locator('iframe')).toHaveCount(0);
});

/**
 * Activates a button in the Flutter game the way assistive technology does (a click on its accessibility node).
 * Playwright's simulated mouse can land on a layer of Flutter's web accessibility overlay instead, while real
 * mouse clicks go to the game itself.
 */
const press = (f: ReturnType<Page['frameLocator']>, name: string) => f.getByRole('button', { name, exact: true }).dispatchEvent('click');

/**
 * Leave a game through its shell: Pause → Exit. A short visit closes straight away; after 30 s (a slow machine can
 * take that long) the end sheet comes first, and "Back to games" leaves.
 */
async function leave(f: ReturnType<Page['frameLocator']>) {
  await press(f, 'Pause');
  await expect(f.getByRole('button', { name: 'Exit', exact: true })).toBeVisible();
  await press(f, 'Exit');
  const back = f.getByRole('button', { name: 'Back to games', exact: true });
  if (await back.waitFor({ timeout: 3000 }).then(() => true, () => false)) await press(f, 'Back to games');
}

test('the game runs in its shell; leaving early logs an unfinished session (batched, with a client id) and returns to the hub', async ({ page }) => {
  await freshPatient(page, 'games');
  const f = await openGame(page, 'echoes_of_joy');
  await expect(f.getByRole('button', { name: 'Sound on — turn off' })).toBeVisible();
  let body = '';
  await page.route('**/api/v1/games/sessions', async (route) => {
    body = route.request().postData() ?? '';
    await route.continue();
  });
  const saved = page.waitForResponse((r) => r.url().endsWith('/api/v1/games/sessions') && r.request().method() === 'POST');
  await leave(f);
  const res = await saved;
  expect(res.status()).toBe(201);
  const sent = JSON.parse(body) as { sessions: { gameId: string; completed: boolean; clientId: string; source: string; metrics: Record<string, unknown> }[] };
  expect(sent.sessions).toHaveLength(1);
  expect(sent.sessions[0]).toMatchObject({ gameId: 'echoes_of_joy', completed: false, source: 'web' });
  expect(sent.sessions[0].clientId).toMatch(/^[0-9a-f-]{36}$/);
  expect(sent.sessions[0].metrics).toHaveProperty('sessionLengthS');
  expect((await res.json()).results[0].status).toBe('created');
  await expect(page).toHaveURL(/\/app\/games$/);
});

test('offline: a session waits in the browser and goes up when Games opens again, once', async ({ page }) => {
  await freshPatient(page, 'games');
  const f = await openGame(page, 'echoes_of_joy');
  await page.route('**/api/v1/games/sessions', (r) => r.abort('internetdisconnected'));
  await leave(f);
  await expect(page).toHaveURL(/\/app\/games$/);
  expect(await page.evaluate(() => JSON.parse(localStorage.getItem('mp.games.pending') ?? '[]').length)).toBe(1);

  await page.unroute('**/api/v1/games/sessions');
  const saved = page.waitForResponse((r) => r.url().endsWith('/api/v1/games/sessions') && r.request().method() === 'POST');
  await page.goto('/app/games');
  expect((await saved).status()).toBe(201);
  await expect.poll(() => page.evaluate(() => JSON.parse(localStorage.getItem('mp.games.pending') ?? '[]').length)).toBe(0);
});

test('MindWord: its card and intro offer Clue Mode and Relax Mode only; an old word-of-the-day link opens the intro', async ({ page }) => {
  await freshPatient(page, 'games');
  await page.goto('/app/games');
  const card = page.getByRole('button', { name: /MindWord/ });
  await expect(card).toContainText('Guess words, learn and feel inspired');
  await expect(card.locator('img')).toHaveAttribute('src', '/game-logos/mindword.svg');
  await card.click();
  const intro = page.getByRole('dialog');
  for (const m of ['Clue Mode', 'Relax Mode']) await expect(intro.getByRole('button', { name: new RegExp(m) })).toBeVisible();
  await expect(intro.getByText(/Daily/)).toHaveCount(0);
  await page.keyboard.press('Escape');
  await expect(intro).toBeHidden();

  // A bookmark or old notification pointing at the retired mode lands on MindWord's intro, with no error.
  await page.goto('/app/games?play=mindword&mode=daily');
  await expect(page.getByRole('dialog')).toBeVisible();
  await expect(page.getByRole('dialog').getByRole('button', { name: /Clue Mode/ })).toBeVisible();
  await expect(page).not.toHaveURL(/mode=daily/);
  await snap(page, 'g-mindword-intro');
});

test('MindWord Clue Mode: pick a category, "Show me the word", and the Word Card', async ({ page }) => {
  await freshPatient(page, 'games');
  await page.goto('/app/games?play=mindword&mode=clue');
  const f = await enableSemantics(page);
  await press(f, "Let's play");
  await expect(f.getByText('Pick a category')).toBeVisible();
  await press(f, 'Peaceful. 0 of 60 words learned');
  await expect(f.getByRole('button', { name: 'Show me the word', exact: true })).toBeVisible();
  await snap(page, 'g-mindword-clue');
  await press(f, 'Show me the word');
  await expect(f.getByText('Learned a new word!')).toBeVisible();
  await expect(f.getByRole('button', { name: /^Hear "/ })).toBeVisible();
  await expect(f.getByRole('button', { name: 'Save to My Words', exact: true })).toBeVisible();
  await snap(page, 'g-mindword-card');
  if (shots) {
    // The same card on a phone-sized screen (for the docs).
    await page.setViewportSize({ width: 390, height: 844 });
    await page.waitForTimeout(800);
    await snap(page, 'g-mindword-card-phone');
    await page.setViewportSize({ width: 1280, height: 720 });
  }
  const saved = page.waitForResponse((r) => r.url().endsWith('/api/v1/games/sessions') && r.request().method() === 'POST');
  await press(f, 'Done for now');
  await press(f, 'Back to games');
  expect((await (await saved).json()).results[0].status).toBe('created');
  await expect(page).toHaveURL(/\/app\/games$/);
});

test('Candy Bloom: its card and intro (a single Play opens the path); a garden, the hint shows a move, and the attempt is logged', async ({ page }) => {
  await freshPatient(page, 'games');
  await page.goto('/app/games');
  const card = page.getByRole('button', { name: /Candy Bloom/ });
  await expect(card.locator('img')).toHaveAttribute('src', '/game-logos/candy-bloom.svg');
  await card.click();
  const intro = page.getByRole('dialog');
  await expect(intro.getByRole('button', { name: /▶/ })).toHaveText([/Play/]); // one Play, no mode to pick
  await expect(intro.getByText(/Zen/)).toHaveCount(0);
  await intro.getByRole('button', { name: /Play/ }).click();
  await expect(page).toHaveURL(/play=candy_bloom&mode=levels/);
  const f = await enableSemantics(page);
  await press(f, "Let's play");
  await expect(f.getByText('Garden Levels')).toBeVisible();
  await press(f, 'Garden 1, ready to play');
  await expect(f.getByText('Level 1')).toBeVisible();
  await expect(f.getByText(/^10 moves left$/)).toBeVisible();
  await snap(page, 'g-candy-garden');

  // After a quiet moment two flowers wiggle: press them, one then the other, to swap.
  const hinted = f.getByRole('button', { name: /, try this one$/ });
  await expect(hinted).toHaveCount(2, { timeout: 15_000 });
  await hinted.nth(0).dispatchEvent('click');
  await hinted.nth(1).dispatchEvent('click');
  await expect(f.getByText(/^9 moves left$/)).toBeVisible();

  let body = '';
  await page.route('**/api/v1/games/sessions', async (route) => {
    body = route.request().postData() ?? '';
    await route.continue();
  });
  const saved = page.waitForResponse((r) => r.url().endsWith('/api/v1/games/sessions') && r.request().method() === 'POST');
  await leave(f);
  const res = await saved;
  expect((await res.json()).results[0].status).toBe('created');
  const sent = JSON.parse(body) as { sessions: { gameId: string; mode: string; metrics: Record<string, unknown> }[] };
  expect(sent.sessions[0]).toMatchObject({ gameId: 'candy_bloom', mode: 'levels' });
  expect(sent.sessions[0].metrics).toMatchObject({ mode: 'levels', levelId: 1, movesUsed: 1, hintsShown: 1, stars: 0 });
});

test('Candy Bloom: an old Zen Garden link opens the path of gardens, with no error', async ({ page }) => {
  await freshPatient(page, 'games');
  await page.goto('/app/games?play=candy_bloom&mode=zen');
  await expect(page).toHaveURL(/play=candy_bloom&mode=levels/);
  const f = await enableSemantics(page);
  await press(f, "Let's play");
  await expect(f.getByRole('button', { name: 'Garden 1, ready to play' })).toBeVisible();
  await expect(f.getByText(/Zen/)).toHaveCount(0);
});

test('Fresh Slash: Angry suggests it, a single Play starts Frenzy; tense before and after, no support pop-up, straight on to breathing', async ({ page }) => {
  test.setTimeout(240_000);
  await freshPatient(page, 'games');
  await page.goto('/app/games');
  await page.getByRole('button', { name: 'Angry' }).click();
  const suggested = page.getByRole('button', { name: /Suggested for you.*Fresh Slash.*Let some of it out/ });
  await expect(suggested).toBeVisible();
  await expect(suggested.locator('img')).toHaveAttribute('src', '/game-logos/fresh-slash.svg');
  await suggested.click();
  const intro = page.getByRole('dialog');
  await expect(intro.getByRole('button', { name: /▶/ })).toHaveText([/Play/]); // Frenzy only: no mode to pick
  await expect(intro.getByText(/Release|Zen/)).toHaveCount(0);
  await intro.getByRole('button', { name: /Play/ }).click();
  await expect(page).toHaveURL(/play=fresh_slash&mode=frenzy/);
  const f = await enableSemantics(page);
  await press(f, "Let's play");
  await expect(f.getByText('How frustrated or tense do you feel?')).toBeVisible();
  await press(f, '2');
  await expect(f.getByText(/^\d+ seconds left$/)).toBeVisible();
  await snap(page, 'g-slash-frenzy');

  // The 60-second round plays out; then the same question again.
  await expect(f.getByText('And now — how frustrated or tense do you feel?')).toBeVisible({ timeout: 120_000 });
  await press(f, '5, a lot');
  // Even a very tense answer goes straight on to the breaths: nothing pops up over the game.
  await expect(f.getByText('Breathe in…').first()).toBeVisible(); // (also announced to screen readers)
  await expect(f.getByText(/Still feeling a lot/)).toHaveCount(0);
  await expect(f.getByRole('button', { name: 'Get support now', exact: true })).toHaveCount(0);
  await snap(page, 'g-slash-breathe');

  let body = '';
  await page.route('**/api/v1/games/sessions', async (route) => {
    body = route.request().postData() ?? '';
    await route.continue();
  });
  const saved = page.waitForResponse((r) => r.url().endsWith('/api/v1/games/sessions') && r.request().method() === 'POST');
  await press(f, 'Skip');
  await press(f, 'Back to games');
  await expect(page).toHaveURL(/\/app\/games/);
  const res = await (await saved).json();
  expect(res.results[0]).toMatchObject({ status: 'created', supportEvent: { level: 'comfort', trigger: 'game_frustration' } });
  const sent = JSON.parse(body) as { sessions: { gameId: string; mode: string; metrics: Record<string, unknown> }[] };
  expect(sent.sessions[0]).toMatchObject({ gameId: 'fresh_slash', mode: 'frenzy' });
  expect(sent.sessions[0].metrics).toMatchObject({ mode: 'frenzy', frustrationBefore: 2, frustrationAfter: 5, frustrationDelta: 3 });
});

test('Fresh Slash: old Release and Zen Orchard links open Frenzy, with no error', async ({ page }) => {
  await freshPatient(page, 'games');
  for (const old of ['release', 'zen']) {
    await page.goto(`/app/games?play=fresh_slash&mode=${old}`);
    await expect(page).toHaveURL(/play=fresh_slash&mode=frenzy/);
    const f = await enableSemantics(page);
    if (old === 'release') await press(f, "Let's play"); // the how-to card, the first time only
    await expect(f.getByText('How frustrated or tense do you feel?')).toBeVisible();
  }
});

test('admin: the Candy Bloom level editor paints tiles, checks a garden with the game itself, and saves', async ({ page }) => {
  await page.goto('/login');
  await page.getByLabel('Email').fill('admin@mindpulse.dev');
  await page.getByLabel('Password', { exact: true }).fill('MindPulse!2026');
  await page.getByRole('button', { name: 'Sign in' }).click();
  await page.waitForURL(/\/admin$/);
  await page.goto('/admin/games');
  await page.getByRole('button', { name: 'Candy Bloom' }).click();
  await expect(page.getByLabel('Garden', { exact: true })).toHaveValue('0');
  await expect(page.getByLabel('Moves')).toHaveValue('10');
  await page.getByLabel('Moves').fill('12');
  await page.getByRole('radio', { name: 'Dew' }).check();
  await page.getByRole('gridcell', { name: 'Row 4, column 4: Open' }).click();
  await expect(page.getByRole('gridcell', { name: 'Row 4, column 4: Dew' })).toBeVisible();
  await expect(page.getByText('Clear all the dew')).toBeVisible(); // the dew goal comes with the dew
  await page.getByRole('button', { name: 'Check' }).click();
  await expect(page.getByRole('status').filter({ hasText: /of plays finish on 8 × 8/ })).toBeVisible({ timeout: 90_000 });
  await snap(page, 'g-candy-editor');
  // Back as it was, then save: the server checks every garden again.
  await page.getByRole('radio', { name: 'Open' }).check();
  await page.getByRole('gridcell', { name: 'Row 4, column 4: Dew' }).click();
  await expect(page.getByText('Clear all the dew')).toHaveCount(0);
  await page.getByLabel('Moves').fill('10');
  await page.getByRole('button', { name: 'Save content' }).click();
  await expect(page.getByRole('status').filter({ hasText: 'Saved' })).toBeVisible();
});

/** The middle of the game's drawing area (below the top bars, above the tool rows). */
async function pagePoint(page: Page, dx = 0, dy = 0) {
  const box = (await page.locator('iframe').boundingBox())!;
  return { x: box.x + box.width / 2 + dx, y: box.y + box.height * 0.42 + dy };
}

test('MoodCanvas: Stressed suggests it, Mood Coloring first; tap to fill, Magic colour, finish, save, export and Safe Box', async ({ page }) => {
  test.setTimeout(240_000);
  await freshPatient(page, 'games');
  await page.goto('/app/games');
  await page.getByRole('button', { name: 'Stressed' }).click();
  const suggested = page.getByRole('button', { name: /Suggested for you.*MoodCanvas/ });
  await expect(suggested).toBeVisible();
  await expect(suggested.locator('img')).toHaveAttribute('src', '/game-logos/moodcanvas.svg');
  await suggested.click();
  const intro = page.getByRole('dialog');
  await expect(intro.getByRole('button')).toContainText(['Mood Coloring', 'Free Painting']);
  await intro.getByRole('button', { name: /Mood Coloring/ }).click();
  await expect(page).toHaveURL(/play=mood_canvas&mode=coloring/);
  const f = await enableSemantics(page);
  await press(f, "Let's play");
  await expect(f.getByRole('heading', { name: 'Mood Coloring' })).toBeVisible();
  await snap(page, 'g-canvas-pick');

  await press(f, 'Sun mandala, Simple');
  const canvas = f.getByRole('img', { name: /^Coloring page: .*\. 0 of \d+ areas coloured\.$/ });
  await expect(canvas).toBeVisible({ timeout: 30_000 });
  const total = Number((await canvas.getAttribute('aria-label'))!.match(/of (\d+) areas/)![1]);
  const p = await pagePoint(page);
  await page.mouse.click(p.x, p.y);
  await expect(f.getByRole('img', { name: new RegExp(`1 of ${total} areas coloured`) })).toBeVisible();
  await press(f, 'Undo');
  await expect(f.getByRole('img', { name: new RegExp(`0 of ${total} areas coloured`) })).toBeVisible();
  await press(f, 'Redo');
  await press(f, 'Magic colour: fill the empty areas');
  await expect(f.getByRole('img', { name: new RegExp(`${total} of ${total} areas coloured`) })).toBeVisible();
  await snap(page, 'g-canvas-magic');

  await press(f, 'Finish');
  await expect(f.getByRole('heading', { name: 'Beautiful work' })).toBeVisible({ timeout: 30_000 });
  await page.waitForTimeout(1800); // the sparkle
  await snap(page, 'g-canvas-done');
  await expect(f.getByRole('button', { name: 'Set as wallpaper' })).toHaveCount(0); // Android only
  await expect(f.getByText('Save to Gallery')).toHaveCount(0); // removed: pictures save by themselves
  for (const name of ['Export PNG', 'Add to Safe Box', 'Color another', 'Keep coloring']) await expect(f.getByRole('button', { name })).toBeVisible();

  const download = page.waitForEvent('download');
  await press(f, 'Export PNG');
  expect((await download).suggestedFilename()).toMatch(/^moodcanvas-.*\.png$/);
  await press(f, 'Add to Safe Box');
  await expect(f.getByText('Added to your Safe Box.').first()).toBeVisible({ timeout: 15_000 });
  await snap(page, 'g-canvas-safebox');

  let body = '';
  await page.route('**/api/v1/games/sessions', async (route) => {
    body = route.request().postData() ?? '';
    await route.continue();
  });
  const saved = page.waitForResponse((r) => r.url().endsWith('/api/v1/games/sessions') && r.request().method() === 'POST');
  await press(f, 'Color another');
  expect((await (await saved).json()).results[0].status).toBe('created');
  const m = (JSON.parse(body) as { sessions: { metrics: Record<string, unknown> }[] }).sessions[0].metrics;
  expect(m).toMatchObject({ mode: 'coloring', category: 'mandala', completed: true, exported: true, undoCount: 1, fills: total });
  await expect(f.getByRole('heading', { name: 'Mood Coloring' })).toBeVisible();

  // The picture is in the Safe Box (kept in this browser) …
  await page.goto('/app/safebox');
  await expect(page.getByText('Sun mandala').first()).toBeVisible();
});

test('MoodCanvas Free Painting: a brush stroke, the bucket, undo; leaving keeps it in My Gallery on this device', async ({ page }) => {
  test.setTimeout(180_000);
  await freshPatient(page, 'games');
  await page.goto('/app/games?play=mood_canvas&mode=free');
  const f = await enableSemantics(page);
  await press(f, "Let's play");
  await expect(f.getByText('Free painting')).toBeVisible();
  const a = await pagePoint(page, -80, -40);
  await page.mouse.move(a.x, a.y);
  await page.mouse.down();
  for (let i = 1; i <= 12; i++) await page.mouse.move(a.x + i * 14, a.y + Math.sin(i / 2) * 30);
  await page.mouse.up();
  await expect(f.getByRole('img', { name: 'Painting page. 1 strokes.' })).toBeVisible();
  await press(f, 'Brush: Ink pen');
  await expect(f.getByText('Brushes')).toBeVisible();
  await snap(page, 'g-canvas-brushes');
  await f.getByRole('button', { name: 'Watercolor', exact: true }).dispatchEvent('click');
  const b = await pagePoint(page, -60, 50);
  await page.mouse.move(b.x, b.y);
  await page.mouse.down();
  for (let i = 1; i <= 10; i++) await page.mouse.move(b.x + i * 12, b.y + i * 4);
  await page.mouse.up();
  await press(f, 'More: paper, export, clear');
  await expect(f.getByText('Clear the page')).toBeVisible();
  await expect(f.getByText('Export PNG')).toBeVisible();
  await expect(f.getByText('Save to Gallery')).toHaveCount(0);
  await snap(page, 'g-canvas-more');
  await page.keyboard.press('Escape');
  await expect(f.getByText('Clear the page')).toHaveCount(0);
  await press(f, 'Paint bucket');
  const c = await pagePoint(page, 120, 100);
  await page.mouse.click(c.x, c.y);
  await page.waitForTimeout(800);
  await snap(page, 'g-canvas-paint');
  await press(f, 'Undo');

  let body = '';
  await page.route('**/api/v1/games/sessions', async (route) => {
    body = route.request().postData() ?? '';
    await route.continue();
  });
  const saved = page.waitForResponse((r) => r.url().endsWith('/api/v1/games/sessions') && r.request().method() === 'POST');
  await press(f, 'Back to MoodCanvas');
  expect((await (await saved).json()).results[0].status).toBe('created');
  const m = (JSON.parse(body) as { sessions: { metrics: Record<string, unknown> }[] }).sessions[0].metrics;
  expect(m).toMatchObject({ mode: 'free', strokes: 2, fills: 0, undoCount: 1, saved: true });
  expect(m).not.toHaveProperty('designId');
  await expect(f.getByText('What would you like to do?')).toBeVisible();
  await expect(f.getByText('1 pictures')).toBeVisible();
  await press(f, 'My Gallery. 1 pictures');
  await expect(f.getByRole('button', { name: /^Painting, Painting, / })).toBeVisible();
  await snap(page, 'g-canvas-gallery');
});

/** The colour on screen at one page point (red, green, blue). */
async function pixelAt(page: Page, p: { x: number; y: number }) {
  const png = await page.screenshot({ clip: { x: Math.round(p.x), y: Math.round(p.y), width: 1, height: 1 } });
  return page.evaluate(async (b64) => {
    const img = new Image();
    img.src = `data:image/png;base64,${b64}`;
    await img.decode();
    const c = document.createElement('canvas');
    c.width = c.height = 1;
    const g = c.getContext('2d')!;
    g.drawImage(img, 0, 0);
    return Array.from(g.getImageData(0, 0, 1, 1).data.slice(0, 3));
  }, png.toString('base64'));
}

test('MoodCanvas Free Painting: the eraser removes paint and shows the paper, then the brush paints again', async ({ page }) => {
  test.setTimeout(180_000);
  await freshPatient(page, 'games');
  await page.goto('/app/games?play=mood_canvas&mode=free');
  const f = await enableSemantics(page);
  await press(f, "Let's play");
  await expect(f.getByText('Free painting')).toBeVisible();
  const drag = async (from: { x: number; y: number }, to: { x: number; y: number }) => {
    await page.mouse.move(from.x, from.y);
    await page.mouse.down();
    for (let i = 1; i <= 16; i++) await page.mouse.move(from.x + ((to.x - from.x) * i) / 16, from.y + ((to.y - from.y) * i) / 16);
    await page.mouse.up();
  };
  const mid = await pagePoint(page, 0, 0);
  const side = await pagePoint(page, -70, 0);
  const paper = await pixelAt(page, mid);

  await drag(await pagePoint(page, -110, 0), await pagePoint(page, 110, 0));
  await expect(f.getByRole('img', { name: 'Painting page. 1 strokes.' })).toBeVisible();
  const ink = await pixelAt(page, mid);
  expect(ink).not.toEqual(paper);

  await press(f, 'Eraser');
  await drag(await pagePoint(page, 0, -60), await pagePoint(page, 0, 60));
  await expect(f.getByRole('img', { name: 'Painting page. 2 strokes.' })).toBeVisible();
  await page.waitForTimeout(300);
  expect(await pixelAt(page, mid)).toEqual(paper); // erased: the paper shows, no added colour
  expect(await pixelAt(page, side)).toEqual(ink); // the rest of the line stays
  await snap(page, 'g-canvas-eraser');

  await press(f, 'Undo');
  await page.waitForTimeout(300);
  expect(await pixelAt(page, mid)).toEqual(ink); // undo brings the paint back
  await press(f, 'Redo');
  await page.waitForTimeout(300);
  expect(await pixelAt(page, mid)).toEqual(paper);

  await press(f, 'Brush: Ink pen'); // with the eraser on, this switches straight back to the brush
  await drag(await pagePoint(page, -110, 0), await pagePoint(page, 110, 0));
  await page.waitForTimeout(300);
  expect(await pixelAt(page, mid)).toEqual(ink); // back to the brush: it paints over the erased gap
});

test('admin: MoodCanvas designs — the built-in ones, an upload checked and previewed, then switched off', async ({ page }) => {
  await page.goto('/login');
  await page.getByLabel('Email').fill('admin@mindpulse.dev');
  await page.getByLabel('Password', { exact: true }).fill('MindPulse!2026');
  await page.getByRole('button', { name: 'Sign in' }).click();
  await page.waitForURL(/\/admin$/);
  await page.goto('/admin/games');
  await page.getByRole('button', { name: 'MoodCanvas' }).click();
  await expect(page.getByText(/of \d+ designs are switched on/)).toBeVisible();
  const title = `Quiet hills ${Date.now()}`;
  const svg = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 200" data-title="${title}" data-category="landscapes" data-difficulty="simple"><g id="regions"><path id="sky" d="M0 0H200V120H0Z"/><path id="hill" d="M0 120Q100 60 200 120V200H0Z"/></g><g id="lines"><path d="M20 40 L40 40"/></g></svg>`;
  await page.getByLabel('SVG file').setInputFiles({ name: 'hills.svg', mimeType: 'image/svg+xml', buffer: Buffer.from(svg) });
  await expect(page.getByRole('status').filter({ hasText: 'Ready: 2 areas to colour.' })).toBeVisible();
  await expect(page.getByLabel('Title')).toHaveValue(title);
  await expect(page.getByLabel('Category', { exact: true })).toHaveValue('landscapes');
  await page.getByRole('img', { name: `Preview of ${title}` }).locator('path').first().click();
  await expect(page.getByText('Tap an area to fill it (1 of 2 filled).')).toBeVisible();
  await page.getByLabel('Source').fill('Drawn for the e2e test');
  await snap(page, 'g-canvas-admin');
  await page.getByRole('button', { name: 'Save design' }).click();
  const toggle = page.getByRole('checkbox', { name: `${title} is on — switch off` });
  await expect(toggle).toBeVisible();
  await toggle.click();
  await expect(page.getByRole('checkbox', { name: `${title} is off — switch on` })).toBeVisible();

  // Filed in the wrong category? Find it with the filter (each category shows its count) and move it.
  await page.getByLabel('Show').selectOption('landscapes');
  await expect(page.getByLabel('Show').locator('option:checked')).toHaveText(/^Landscapes \(\d+\)$/);
  await page.getByLabel(`Category of ${title}`).selectOption('cozy');
  await expect(page.getByLabel(`Category of ${title}`)).toHaveCount(0); // no longer in Landscapes
  await page.getByLabel('Show').selectOption('cozy');
  await expect(page.getByLabel(`Category of ${title}`)).toHaveValue('cozy');

  // An upload with no category in its SVG can't be saved until one is chosen.
  await page.getByLabel('SVG file').setInputFiles({ name: 'plain.svg', mimeType: 'image/svg+xml', buffer: Buffer.from(svg.replace(' data-category="landscapes"', '')) });
  await expect(page.getByRole('status').filter({ hasText: 'Ready: 2 areas to colour.' })).toBeVisible();
  await expect(page.getByLabel('Category', { exact: true })).toHaveValue('');
  await page.getByLabel('Source').fill('Drawn for the e2e test');
  await expect(page.getByRole('button', { name: 'Save design' })).toBeDisabled();
  await page.getByLabel('Category', { exact: true }).selectOption('ocean');
  await expect(page.getByRole('button', { name: 'Save design' })).toBeEnabled();

  // A broken design names its problem.
  await page.getByLabel('SVG file').setInputFiles({ name: 'open.svg', mimeType: 'image/svg+xml', buffer: Buffer.from(svg.replace('V200H0Z', 'V200H0')) });
  await expect(page.getByRole('alert')).toContainText('Area "hill" is not closed');
});

test('MoodCanvas categories: Flowers, Mandalas and Animals each show only their own pages and pictures, also after fast switching', async ({ page }) => {
  test.setTimeout(180_000);
  const index = JSON.parse(readFileSync(new URL('../../../packages/games/assets/mood_canvas/index.json', import.meta.url), 'utf8')) as { designs: { title: string; category: string }[] };
  const titles = (c: string) => new Set(index.designs.filter((d) => d.category === c).map((d) => d.title));
  await freshPatient(page, 'games');
  await page.goto('/app/games?play=mood_canvas&mode=coloring');
  const f = await enableSemantics(page);
  await press(f, "Let's play");
  await expect(f.getByRole('heading', { name: 'Mood Coloring' })).toBeVisible();
  const tiles = f.getByRole('button', { name: /, (Simple|Medium|Detailed)$/ });
  /** The first tile's picture (not its title), once the pictures have loaded. */
  const picture = async () => {
    await page.waitForTimeout(1500);
    const b = (await tiles.first().boundingBox())!;
    return (await page.screenshot({ clip: { x: b.x + 12, y: b.y + 12, width: b.width - 24, height: b.height - 64 } })).toString('base64');
  };
  const check = async (chip: string, category: string) => {
    await expect(tiles.first()).toBeVisible();
    const names = (await tiles.evaluateAll((els) => els.map((e) => e.getAttribute('aria-label') ?? e.textContent ?? ''))).map((l) => l.replace(/, (Simple|Medium|Detailed)$/, ''));
    expect(names.length, chip).toBeGreaterThan(0);
    for (const n of names) expect(titles(category), `${n} under ${chip}`).toContain(n);
  };
  const pictures: Record<string, string> = {};
  for (const [chip, category] of [['Flowers', 'flowers'], ['Mandalas', 'mandala'], ['Animals', 'animals']]) {
    await f.getByRole('button', { name: chip, exact: true }).or(f.getByRole('checkbox', { name: chip, exact: true })).or(f.getByRole('radio', { name: chip, exact: true })).first().dispatchEvent('click');
    await check(chip, category);
    pictures[category] = await picture();
    await snap(page, `g-canvas-${category}`);
  }
  // Each category's first tile shows its own picture, not the one the grid showed before.
  expect(new Set(Object.values(pictures)).size).toBe(3);

  // Fast switching: Flowers → Animals → Flowers within a second ends on Flowers, with Flowers' pictures.
  for (const chip of ['Flowers', 'Animals', 'Flowers']) {
    await f.getByRole('button', { name: chip, exact: true }).or(f.getByRole('checkbox', { name: chip, exact: true })).or(f.getByRole('radio', { name: chip, exact: true })).first().dispatchEvent('click');
  }
  await check('Flowers', 'flowers');
  expect(await picture()).toBe(pictures.flowers);
});

test('music playing: a game asks once to pause it, pauses it for the game and plays it again after', async ({ page }) => {
  test.setTimeout(120_000);
  await freshPatient(page, 'games');
  await page.getByRole('link', { name: 'Music' }).first().click();
  await page.getByRole('radio', { name: /Anxious/ }).click();
  await page.getByRole('button', { name: /Play all/ }).click();
  const toggle = page.getByRole('button', { name: 'Pause', exact: true }).first(); // the mini-player, playing
  await expect(toggle).toBeVisible();

  await page.getByRole('link', { name: 'Games' }).first().click(); // in-app, so the music keeps going
  await page.getByRole('button', { name: /Echoes of Joy/ }).click();
  await page.getByRole('dialog').getByRole('button', { name: /Play/ }).click();
  const ask = page.getByRole('alertdialog', { name: 'Pause your music while playing?' });
  await expect(ask).toBeVisible();
  await snap(page, 'g-music-ask');
  await ask.getByRole('button', { name: 'Pause my music' }).click();
  await expect(ask).toHaveCount(0);
  await expect(page.getByRole('button', { name: 'Play', exact: true }).first()).toBeAttached(); // paused for the game
  const f = await enableSemantics(page);
  await press(f, "Let's play");
  await leave(f);
  await expect(page.getByRole('button', { name: 'Pause', exact: true }).first()).toBeVisible(); // playing again

  // Next time: no question, the same answer.
  await page.getByRole('button', { name: /Echoes of Joy/ }).click();
  await page.getByRole('dialog').getByRole('button', { name: /Play/ }).click();
  await expect(page.getByText('Opening the game…')).toHaveCount(0, { timeout: 60_000 });
  await expect(page.getByRole('alertdialog')).toHaveCount(0);
  await expect(page.getByRole('button', { name: 'Play', exact: true }).first()).toBeAttached();
});

/**
 * Definition of done: what's done on one device shows up on another. Two separate browser contexts are two
 * devices (each with its own storage); the phone app's calls are made straight to the same API it uses.
 */
test('across devices: words saved and mute set on the phone, and a picture coloured elsewhere, carry on here', async ({ page, browser }) => {
  test.setTimeout(240_000);
  const email = await freshPatient(page, 'games');

  // "The phone": signs in and saves two words to My Words, turns the sound off and artwork sync on.
  const login = await page.request.post('/api/v1/auth/login', { data: { email, password: 'Passw0rd!x' } });
  expect(login.ok()).toBe(true);
  const headers = { Authorization: `Bearer ${(await login.json()).accessToken}` };
  const phone = (method: 'put', path: string, data: unknown) => page.request[method](`/api/v1${path}`, { headers, data });
  expect((await phone('put', '/games/settings', { soundOn: false, options: { canvasSync: true } })).ok()).toBe(true);
  const words = await phone('put', '/games/progress/mindword', { state: { v: 1, saved: ['curious', 'learn'] }, updatedAt: new Date().toISOString(), platform: 'mobile' });
  expect((await words.json()).applied).toBe(true);

  // Device one (sync on): colours the butterfly (Magic colour) and leaves without finishing it.
  await page.goto('/app/games?play=mood_canvas&mode=coloring');
  let f = await enableSemantics(page);
  await press(f, "Let's play");
  await f.getByRole('checkbox', { name: 'Butterflies', exact: true }).dispatchEvent('click');
  await press(f, 'Butterfly in the garden, Medium');
  let canvas = f.getByRole('img', { name: /^Coloring page: .*\. 0 of 28 areas coloured\.$/ });
  await expect(canvas).toBeVisible({ timeout: 30_000 });
  await press(f, 'Magic colour: fill the empty areas');
  await expect(f.getByRole('img', { name: /28 of 28 areas coloured/ })).toBeVisible();
  const uploaded = page.waitForResponse((r) => /\/games\/mood-canvas\/artworks\/[^/]+$/.test(r.url()) && r.request().method() === 'PUT');
  const progress = page.waitForResponse((r) => r.url().endsWith('/games/progress/mood_canvas') && r.request().method() === 'PUT');
  await press(f, 'Back to MoodCanvas');
  expect((await uploaded).ok()).toBe(true);
  expect((await progress).ok()).toBe(true);

  // Device two: a fresh browser, nothing stored in it.
  const other = await browser.newContext();
  const two = await other.newPage();
  await login2(two, email);
  await two.goto('/app/games');
  // Mute set on the phone is remembered here.
  await expect(two.getByRole('button', { name: 'Sound off — turn on' })).toBeVisible();
  // The Continue card opens the butterfly, brought over from the other device.
  await two.getByRole('button', { name: 'Continue: MoodCanvas, Butterfly in the garden' }).click();
  f = await enableSemantics(two);
  canvas = f.getByRole('img', { name: /^Coloring page: Butterfly in the garden\. 28 of 28 areas coloured\.$/ });
  await expect(canvas).toBeVisible({ timeout: 30_000 });
  await snap(two, 'g-cross-device-butterfly');
  await press(f, 'Back to MoodCanvas');

  // The words saved on the phone are in My Words.
  await two.goto('/app/games?play=mindword&mode=clue');
  f = await enableSemantics(two);
  await press(f, "Let's play");
  await press(f, 'My Words (2)');
  await expect(f.getByText('curious', { exact: false }).first()).toBeVisible();
  await expect(f.getByText('learn', { exact: false }).first()).toBeVisible();
  await snap(two, 'g-cross-device-words');
  await other.close();
});

async function login2(page: Page, email: string) {
  await page.goto('/login');
  await page.getByLabel('Email').fill(email);
  await page.getByLabel('Password', { exact: true }).fill('Passw0rd!x');
  await page.getByRole('button', { name: 'Sign in' }).click();
  await page.waitForURL(/\/app$/);
}

test('closing the tab mid-game: the session so far is still logged, once', async ({ page, context }) => {
  test.setTimeout(150_000);
  const email = await freshPatient(page, 'games');
  await openGame(page, 'echoes_of_joy');
  // The game checks in every 15 s; the page keeps the latest as a draft.
  const drafts = (p: Page) => p.evaluate(() => Object.values(JSON.parse(localStorage.getItem('mp.games.drafts') ?? '{}')) as { item: { gameId: string; metrics: { sessionLengthS?: number } } }[]);
  await expect.poll(async () => (await drafts(page)).length, { timeout: 40_000 }).toBe(1);
  expect((await drafts(page))[0].item.gameId).toBe('echoes_of_joy');

  await page.close(); // no Exit, no Pause: the tab just goes

  const two = await context.newPage();
  await two.goto('/app/games');
  await expect(two.getByRole('heading', { name: 'Games', level: 1 })).toBeVisible();
  const login = await two.request.post('/api/v1/auth/login', { data: { email, password: 'Passw0rd!x' } });
  const headers = { Authorization: `Bearer ${(await login.json()).accessToken}` };
  const sessions = async () => (await (await two.request.get('/api/v1/games/sessions', { headers })).json()) as { gameId: string; completed: boolean; metrics: { sessionLengthS: number } }[];
  await expect.poll(async () => (await sessions()).length, { timeout: 20_000 }).toBe(1);
  const [s] = await sessions();
  expect(s).toMatchObject({ gameId: 'echoes_of_joy', completed: false });
  expect(s.metrics.sessionLengthS).toBeGreaterThanOrEqual(15);
  expect(await drafts(two)).toHaveLength(0);
  // Opening Games again doesn't send it twice.
  await two.reload();
  await expect(two.getByRole('heading', { name: 'Games', level: 1 })).toBeVisible();
  await two.waitForTimeout(1500);
  expect(await sessions()).toHaveLength(1);
});

test('offline on the web: a calm note instead of an endless wait, and a mute made offline is sent when back online', async ({ page, context }) => {
  const email = await freshPatient(page, 'games');

  // The game list can't load: say why, and Try again works once it can.
  await page.route('**/api/v1/games', (r) => r.abort('internetdisconnected'));
  await page.goto('/app/games');
  await expect(page.getByRole('heading', { name: "You're offline" })).toBeVisible();
  await snap(page, 'g-offline-hub');
  await page.unroute('**/api/v1/games');
  await page.getByRole('button', { name: 'Try again' }).click();
  await expect(page.getByRole('heading', { name: 'Games', level: 1 })).toBeVisible();

  await context.setOffline(true);
  // The sound switch still works, and the change waits in the browser.
  await page.getByRole('button', { name: 'Sound on — turn off' }).click();
  await expect(page.getByRole('button', { name: 'Sound off — turn on' })).toBeVisible();
  expect(await page.evaluate(() => JSON.parse(localStorage.getItem('mp.games.unsent') ?? '{}').settings?.soundOn)).toBe(false);
  // Opening a game: the note, and Back to the hub (not "Opening the game…" for ever).
  await page.getByRole('button', { name: /Echoes of Joy/ }).click();
  await page.getByRole('dialog').getByRole('button', { name: /Play/ }).click();
  await expect(page.getByRole('heading', { name: "You're offline" })).toBeVisible();
  await snap(page, 'g-offline-game');
  await page.getByRole('button', { name: 'Back', exact: true }).click();
  await expect(page.getByRole('heading', { name: 'Games', level: 1 })).toBeVisible();

  // Back online: the mute goes up by itself.
  const sent = page.waitForResponse((r) => r.url().endsWith('/api/v1/games/settings') && r.request().method() === 'PUT');
  await context.setOffline(false);
  expect((await sent).ok()).toBe(true);
  const login = await page.request.post('/api/v1/auth/login', { data: { email, password: 'Passw0rd!x' } });
  const s = await (await page.request.get('/api/v1/games/settings', { headers: { Authorization: `Bearer ${(await login.json()).accessToken}` } })).json();
  expect(s.soundOn).toBe(false);
  expect(await page.evaluate(() => localStorage.getItem('mp.games.unsent'))).toBeNull();
});
