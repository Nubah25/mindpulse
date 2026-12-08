import http from 'http';
import { createApp } from './app';
import { env } from './lib/env';
import { startJobs } from './jobs';
import { attachRealtime } from './lib/realtime';

const server = http.createServer(createApp());
attachRealtime(server);
server.listen(env.PORT, () => console.log(`MindPulse API on http://localhost:${env.PORT} (realtime on /socket.io)`));
if (process.env.DISABLE_JOBS !== '1') startJobs();
