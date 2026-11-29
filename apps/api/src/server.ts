import { createApp } from './app';
import { env } from './lib/env';
import { startJobs } from './jobs';

createApp().listen(env.PORT, () => console.log(`MindPulse API on http://localhost:${env.PORT}`));
if (process.env.DISABLE_JOBS !== '1') startJobs();
