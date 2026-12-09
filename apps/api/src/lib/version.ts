/**
 * The app version and the commit it was built from, so a bug report can say exactly which build it
 * came from. Exposed at GET /health. Must equal the root package.json version (a unit test checks).
 */
export const APP_VERSION = '1.0.0';

const commit = process.env.VERCEL_GIT_COMMIT_SHA || process.env.GITHUB_SHA || process.env.APP_COMMIT || '';
export const VERSION = { version: APP_VERSION, commit: commit.slice(0, 7) || 'dev' };
