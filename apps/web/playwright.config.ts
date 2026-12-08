import { defineConfig } from '@playwright/test';

// Expects the API on :4000 (npm run dev -w apps/api) against a seeded database.
export default defineConfig({
  testDir: './e2e',
  timeout: 60_000,
  // Many browsers share one dev server, so pages can take a few seconds to settle under load.
  expect: { timeout: 15_000 },
  use: { baseURL: 'http://localhost:5173', trace: 'retain-on-failure', screenshot: 'only-on-failure' },
  webServer: { command: 'npx vite --port 5173 --strictPort', url: 'http://localhost:5173', reuseExistingServer: true },
});
