import { defineConfig } from 'vitest/config';
import 'dotenv/config';

// Integration tests run against a separate database: mindpulse_test.
const testDbUrl =
  process.env.TEST_DATABASE_URL ??
  (process.env.DATABASE_URL ?? '').replace(/\/mindpulse(\?|$)/, '/mindpulse_test$1');

export default defineConfig({
  test: {
    // Tests never call a real AI service (and never spend the developer's quota): no key, no model.
    env: { NODE_ENV: 'test', DATABASE_URL: testDbUrl, GEMINI_API_KEY: '' },
    globalSetup: ['./test/global-setup.ts'],
    fileParallelism: false,
    testTimeout: 20_000,
    hookTimeout: 60_000,
  },
});
