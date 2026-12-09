import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';
import { execSync } from 'node:child_process';
import rootPkg from '../../package.json';

// Version shown in the app (root package.json) + the commit it was built from.
const commit = (process.env.VERCEL_GIT_COMMIT_SHA || process.env.GITHUB_SHA || (() => {
  try { return execSync('git rev-parse HEAD', { stdio: ['ignore', 'pipe', 'ignore'] }).toString().trim(); } catch { return ''; }
})()).slice(0, 7) || 'dev';

export default defineConfig({
  plugins: [react()],
  define: { __APP_VERSION__: JSON.stringify(rootPkg.version), __APP_COMMIT__: JSON.stringify(commit) },
  server: {
    port: 5173,
    // Lets testers reach the dev server through a Cloudflare quick tunnel (cloudflared tunnel --url http://localhost:5173).
    allowedHosts: ['.trycloudflare.com'],
    proxy: { '/api': 'http://localhost:4000', '/socket.io': { target: 'http://localhost:4000', ws: true } },
  },
});
