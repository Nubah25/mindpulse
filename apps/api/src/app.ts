import express from 'express';
import helmet from 'helmet';
import cors from 'cors';
import rateLimit from 'express-rate-limit';
import fs from 'fs';
import path from 'path';
import YAML from 'yaml';
import swaggerUi from 'swagger-ui-express';
import { env } from './lib/env';
import { VERSION } from './lib/version';
import { errorHandler, HttpError } from './lib/errors';
import { authRouter } from './routes/auth';
import { meRouter } from './routes/me';
import { onboardingRouter } from './routes/onboarding';
import { supportRouter } from './routes/support';
import { gamesRouter } from './routes/games';
import { moodCanvasRouter } from './routes/moodCanvas';
import { chatRouter } from './routes/chat';
import { riskRouter } from './routes/risk';
import { adminRouter } from './routes/admin';
import { checkinsRouter } from './routes/checkins';
import { journalAudioRouter, journalRouter } from './routes/journal';
import { safeboxRouter } from './routes/safebox';
import { medicineRouter } from './routes/medicine';
import { prescriptionScanRouter } from './routes/prescriptionScans';
import { cronRouter } from './routes/cron';
import { staffRouter } from './routes/staff';
import { assessmentsRouter } from './routes/assessments';
import { reportsRouter } from './routes/reports';
import { insightsRouter } from './routes/insights';
import { musicRouter } from './routes/music';
import { musicAdminRouter } from './routes/musicAdmin';
import { weeklyProgressRouter } from './routes/weeklyProgress';
import { notifyOnWrite, realtimeEnabled } from './lib/realtime';

export function createApp() {
  const app = express();
  app.set('trust proxy', 1);
  app.use(helmet());
  app.use(cors({ origin: env.WEB_ORIGIN.split(','), credentials: true }));
  // A synced MoodCanvas picture (PNG up to 5 MB, as base64) is bigger than everything else the API takes.
  const bigJson = express.json({ limit: '8mb' });
  app.use((req, res, next) => (/\/games\/mood-canvas\/artworks\//.test(req.path) ? bigJson(req, res, next) : next()));
  app.use(express.json({ limit: '1mb' }));

  app.get('/health', (_req, res) => res.json({ ok: true, ...VERSION }));

  // From src/ (tsx, Vercel) or dist/src/ (compiled, Docker).
  const specPath = ['../../../packages/api-contract/openapi.yaml', '../../../../packages/api-contract/openapi.yaml']
    .map((p) => path.resolve(__dirname, p))
    .find((p) => fs.existsSync(p));
  if (specPath) {
    const spec = YAML.parse(fs.readFileSync(specPath, 'utf8'));
    app.get('/api/v1/openapi.json', (_req, res) => res.json(spec));
    app.use('/api/docs', swaggerUi.serve, swaggerUi.setup(spec));
  }

  const v1 = express.Router();
  // A broad per-IP ceiling for everything (auth and chat have their own, tighter limits).
  v1.use(
    rateLimit({
      windowMs: 60_000,
      limit: process.env.NODE_ENV === 'test' ? 100_000 : Number(process.env.API_RATE_LIMIT ?? 600),
      standardHeaders: 'draft-7',
      legacyHeaders: false,
      message: { error: { code: 'rate_limited', message: 'Too many requests. Please slow down a little.' } },
    }),
  );
  v1.use(notifyOnWrite);
  // Lets clients know whether to open a socket (false on serverless hosts such as Vercel).
  v1.get('/realtime', (_req, res) => res.json({ enabled: realtimeEnabled(), path: '/socket.io', event: 'data.changed' }));
  v1.use(authRouter);
  v1.use(cronRouter); // Vercel Cron: bearer CRON_SECRET, no user
  // Before meRouter and medicineRouter: its own guard answers 404 (not 403) to anyone but the owning patient,
  // and the signed photo link needs no bearer token.
  v1.use(prescriptionScanRouter);
  v1.use(meRouter);
  v1.use(onboardingRouter);
  v1.use(supportRouter);
  v1.use(moodCanvasRouter);
  v1.use(gamesRouter);
  v1.use(chatRouter);
  v1.use(riskRouter);
  v1.use(checkinsRouter);
  v1.use(weeklyProgressRouter);
  v1.use(journalAudioRouter); // signed links, no bearer token (an <audio> element can't send one)
  v1.use(journalRouter);
  v1.use(safeboxRouter);
  v1.use(musicRouter);
  v1.use(medicineRouter);
  v1.use(assessmentsRouter);
  v1.use(reportsRouter);
  // Before adminRouter: its /admin guard is admin-only, but the medicine workflow is shared with reviewers.
  v1.use(staffRouter);
  v1.use(insightsRouter);
  v1.use(musicAdminRouter); // before adminRouter, with its own admin guard
  v1.use(adminRouter);
  app.use('/api/v1', v1);

  app.use((_req, _res, next) => next(new HttpError(404, 'Not found', 'not_found')));
  app.use(errorHandler);
  return app;
}
