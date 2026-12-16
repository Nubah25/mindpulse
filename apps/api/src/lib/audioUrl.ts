/**
 * Short-lived signed links for voice-note audio. A browser's <audio> element can't send the bearer token, so the
 * owner asks for a link (GET /journal/:id/audio-url) and the player streams from it. The link names the entry, its
 * owner and the exact storage key, and is checked against the database on every request: a deleted entry stops
 * playing at once. Links are never logged.
 */
import { randomBytes } from 'crypto';
import jwt from 'jsonwebtoken';
import { env } from './env';

const AUDIENCE = 'journal-audio';
const secret = () => `${env.JWT_SECRET}:journal-audio`;

export const AUDIO_LINK_SECONDS = 10 * 60;

export interface AudioClaims {
  entryId: string;
  userId: string;
  key: string;
}

export function signAudioToken(c: AudioClaims, seconds = AUDIO_LINK_SECONDS) {
  const exp = Math.floor(Date.now() / 1000) + seconds;
  // jwtid: every link is different, so a renewed link always makes the player load again.
  return jwt.sign({ e: c.entryId, u: c.userId, k: c.key, exp }, secret(), { audience: AUDIENCE, algorithm: 'HS256', noTimestamp: true, jwtid: randomBytes(6).toString('base64url') });
}

export type Verified = { ok: true; claims: AudioClaims } | { ok: false; reason: 'expired' | 'invalid' };

export function verifyAudioToken(token: string): Verified {
  try {
    const p = jwt.verify(token, secret(), { audience: AUDIENCE, algorithms: ['HS256'] }) as { e: string; u: string; k: string };
    return { ok: true, claims: { entryId: p.e, userId: p.u, key: p.k } };
  } catch (e) {
    return { ok: false, reason: e instanceof jwt.TokenExpiredError ? 'expired' : 'invalid' };
  }
}
