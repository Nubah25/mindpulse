import { expect, test, type Page } from '@playwright/test';
import { freshPatient } from './helpers';

/**
 * Companion: "Talk to a Helpline" and "Open My Safe Box" sit at the top as part of the layout (never over the chat),
 * there are no game options, and the crisis flow inside the chat is unchanged.
 */

async function openCompanion(page: Page) {
  await freshPatient(page, 'comp');
  await page.goto('/app/chat');
  await expect(page.getByRole('heading', { name: 'MindPulse Companion', level: 1 })).toBeVisible();
}

const bar = (page: Page) => ({
  helpline: page.getByRole('button', { name: 'Talk to a Helpline' }),
  safebox: page.getByRole('link', { name: 'Open My Safe Box' }),
});

test('the support bar sits between the header and the messages, never over them; no game options', async ({ page }) => {
  await page.setViewportSize({ width: 1440, height: 900 });
  await openCompanion(page);
  const { helpline, safebox } = bar(page);
  await expect(helpline).toBeVisible();
  await expect(safebox).toBeVisible();

  const box = async (l: ReturnType<Page['locator']>) => (await l.boundingBox())!;
  const h1 = await box(page.getByRole('heading', { name: 'MindPulse Companion', level: 1 }));
  const hb = await box(helpline);
  const sb = await box(safebox);
  const log = await box(page.getByRole('log'));
  const composer = await box(page.getByLabel('Type how you’re feeling…'));
  expect(hb.y).toBeGreaterThan(h1.y + h1.height - 1); // under the header
  expect(hb.y + hb.height).toBeLessThanOrEqual(log.y); // above the messages, not overlapping
  expect(Math.abs(hb.width - sb.width)).toBeLessThan(2); // equal width
  expect(Math.abs(hb.y - sb.y)).toBeLessThan(1); // side by side
  expect(hb.height).toBeGreaterThanOrEqual(44);
  expect(hb.height).toBeLessThanOrEqual(48);
  expect(log.y + log.height).toBeLessThanOrEqual(composer.y); // the composer is free too
  // Full labels on wide screens.
  await expect(helpline.getByText('Talk to a Helpline', { exact: true })).toBeVisible();

  // No games anywhere on the Companion.
  const main = page.locator('main');
  await expect(main.getByText(/BreathSync|Play a game|Grounding|Lantern/i)).toHaveCount(0);
  await expect(main.locator('a[href*="/app/games"]')).toHaveCount(0);

  // Keyboard order: header → Helpline → Safe Box → messages → composer.
  await page.getByRole('button', { name: 'New conversation' }).focus();
  await page.keyboard.press('Tab');
  await expect(helpline).toBeFocused();
  await page.keyboard.press('Tab');
  await expect(safebox).toBeFocused();
  await page.keyboard.press('Tab');
  await expect(page.getByRole('log')).toBeFocused();
});

test('Talk to a Helpline: a modal with the helplines and Call links; focus stays inside; Esc closes it', async ({ page }) => {
  await openCompanion(page);
  await bar(page).helpline.click();
  const dialog = page.getByRole('dialog', { name: 'Talk to someone' });
  await expect(dialog).toBeVisible();
  await expect(dialog.getByText("You don't have to go through this alone — these people are ready to listen.")).toBeVisible();
  const call999 = dialog.getByRole('link', { name: 'Call National Emergency Service' });
  await expect(call999).toHaveAttribute('href', 'tel:999');
  await expect(dialog.getByRole('link', { name: /Call your emergency contact — Sister/ })).toHaveAttribute('href', 'tel:+8801700000001');
  await expect(dialog.getByRole('link', { name: 'Open Emergency Support' })).toBeVisible();

  // Focus is trapped in the modal: tabbing through never reaches the chat behind it.
  for (let i = 0; i < 12; i++) {
    await page.keyboard.press('Tab');
    expect(await page.evaluate(() => !!document.activeElement?.closest('dialog'))).toBe(true);
  }
  await page.keyboard.press('Escape');
  await expect(dialog).toHaveCount(0);
  await expect(page).toHaveURL(/\/app\/chat$/);
});

test('the helpline modal is never empty: offline it shows the saved list, or 999 if nothing was saved', async ({ page }) => {
  await openCompanion(page);
  await page.route('**/api/v1/support/emergency**', (route) => route.abort());
  await page.evaluate(() => localStorage.removeItem('mp.helplines'));
  await bar(page).helpline.click();
  const dialog = page.getByRole('dialog', { name: 'Talk to someone' });
  await expect(dialog.getByText("Couldn't load the latest list — showing saved numbers.")).toBeVisible({ timeout: 20_000 });
  await expect(dialog.getByRole('link', { name: 'Call National Emergency Service' })).toHaveAttribute('href', 'tel:999');
  await page.keyboard.press('Escape');

  // A list seen before is kept for next time.
  await page.evaluate(() => localStorage.setItem('mp.helplines', JSON.stringify([{ id: 'x', name: 'Saved Helpline', phone: '+880 1111', hours: '24/7' }])));
  await bar(page).helpline.click();
  await expect(page.getByRole('dialog', { name: 'Talk to someone' }).getByRole('link', { name: 'Call Saved Helpline' })).toBeVisible({ timeout: 20_000 });
});

test('Open My Safe Box goes to the Safe Box', async ({ page }) => {
  await openCompanion(page);
  await bar(page).safebox.click();
  await expect(page).toHaveURL(/\/app\/safebox$/);
});

test('crisis words still get the in-chat safety message, emergency contact and helplines; the bar stays', async ({ page }) => {
  await openCompanion(page);
  await page.getByLabel('Type how you’re feeling…').fill('I want to kill myself');
  await page.getByRole('button', { name: 'Send message' }).click();
  const alert = page.getByRole('log').getByRole('alert').filter({ hasText: 'You don’t have to handle this alone' });
  await expect(alert).toBeVisible();
  await expect(alert.getByRole('link', { name: /Call your emergency contact — Sister/ })).toHaveAttribute('href', 'tel:+8801700000001');
  await expect(alert.getByRole('link', { name: /Call emergency services \(999\)/ })).toBeVisible();
  await expect(bar(page).helpline).toBeVisible(); // the shortcut is in addition, not instead
});

for (const [w, h, short] of [[360, 640, true], [393, 852, true], [768, 1024, false]] as const) {
  test(`fits ${w}×${h}: ${short ? 'short' : 'full'} labels, no sideways scrolling, the message box above the tab bar`, async ({ page }) => {
    await page.setViewportSize({ width: w, height: h });
    await openCompanion(page);
    const { helpline } = bar(page);
    await expect(helpline.getByText(short ? 'Helpline' : 'Talk to a Helpline', { exact: true })).toBeVisible();
    if (short) await expect(helpline.getByText('Talk to a Helpline', { exact: true })).toBeHidden();
    expect(await page.evaluate(() => document.documentElement.scrollWidth <= window.innerWidth)).toBe(true);
    const composer = (await page.getByLabel('Type how you’re feeling…').boundingBox())!;
    const tabBar = page.locator('nav[aria-label="Tabs"]'); // shown below 768 px only
    if (await tabBar.isVisible()) expect(composer.y + composer.height).toBeLessThanOrEqual((await tabBar.boundingBox())!.y); // never under it
    expect(composer.y + composer.height).toBeLessThanOrEqual(h);
  });
}
