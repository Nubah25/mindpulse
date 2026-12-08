import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';

export default defineConfig({
  plugins: [react()],
  server: {
    port: 5173,
    // Lets testers reach the dev server through a Cloudflare quick tunnel (cloudflared tunnel --url http://localhost:5173).
    allowedHosts: ['.trycloudflare.com'],
    proxy: { '/api': 'http://localhost:4000', '/socket.io': { target: 'http://localhost:4000', ws: true } },
  },
});
