import { expect, test } from '@playwright/test';

// Sign In and Create Account: hidden by default, the eye shows it, a second tap hides it again,
// the typed text stays, and the eye never sends the form.
for (const [name, path] of [['sign in', '/login'], ['create account', '/register']] as const) {
  test(`${name}: the eye shows and hides the password`, async ({ page }) => {
    await page.goto(path);
    const box = page.getByLabel('Password', { exact: true });
    await box.fill('Secret#123');
    await expect(box).toHaveAttribute('type', 'password');

    await page.getByRole('button', { name: 'Show password' }).click();
    await expect(box).toHaveAttribute('type', 'text');
    await expect(box).toHaveValue('Secret#123');
    await expect(page.getByRole('button', { name: 'Hide password' })).toBeVisible();

    await page.getByRole('button', { name: 'Hide password' }).click();
    await expect(box).toHaveAttribute('type', 'password');
    await expect(box).toHaveValue('Secret#123');
    await expect(page).toHaveURL(new RegExp(`${path}$`));
    await expect(page.getByRole('alert')).toHaveCount(0); // no validation ran, nothing was sent
  });
}

test('the eye can be used from the keyboard', async ({ page }) => {
  await page.goto('/login');
  const box = page.getByLabel('Password', { exact: true });
  await box.fill('Secret#123');
  await page.keyboard.press('Tab');
  await expect(page.getByRole('button', { name: 'Show password' })).toBeFocused();
  await page.keyboard.press('Enter');
  await expect(box).toHaveAttribute('type', 'text');
});
