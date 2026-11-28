import { createApp } from './app';
import { env } from './lib/env';

createApp().listen(env.PORT, () => console.log(`MindPulse API on http://localhost:${env.PORT}`));
