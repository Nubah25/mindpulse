import { expect, test, type Page } from '@playwright/test';
import { freshPatient } from './helpers';

// Needs the Flutter embed built into public/games (`npm run build:games`).
const shots = process.env.E2E_SHOTS;
const snap = async (page: Page, name: string) => { if (shots) await page.screenshot({ path: `${shots}/${name}.png` }); };

async function login(page: Page, email: string) {
  await page.goto('/login');
  await page.getByLabel('Email').fill(email);
  await page.getByLabel('Password').fill('MindPulse!2026');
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
  // While the game is open, the tab shows its logo.
  await expect(page.locator('link[rel="icon"]')).toHaveAttribute('href', '/game-logos/echoes-of-joy.svg');
  await snap(page, 'g-first-launch');
  await press(f, "Let's play");
  await leave(f);
  await expect(page).toHaveURL(/\/app\/games$/);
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

/** Leave a game through its shell: Pause → Exit (a short visit closes straight away). */
async function leave(f: ReturnType<Page['frameLocator']>) {
  await press(f, 'Pause');
  await expect(f.getByRole('button', { name: 'Exit', exact: true })).toBeVisible();
  await press(f, 'Exit');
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
