/**
 * Realtime sync (spec §6, "optional but nice"): a Socket.IO room per user, `user:{id}`, that gets a
 * `data.changed` event whenever that user's data changes, so their other open client (phone or web)
 * refreshes at once. Only the long-running server (npm run dev / start / Docker) attaches Socket.IO;
 * on serverless hosts `realtimeEnabled()` is false and clients simply don't connect.
 */
import type { Server as HttpServer } from 'http';
import type { NextFunction, Request, Response } from 'express';
import { Server } from 'socket.io';
import { verifyAccessToken } from './tokens';
import { env } from './env';

let io: Server | null = null;

export const realtimeEnabled = () => io !== null;

export function attachRealtime(server: HttpServer) {
  io = new Server(server, {
    path: '/socket.io',
    cors: { origin: env.WEB_ORIGIN.split(','), credentials: true },
  });
  io.use((socket, next) => {
    try {
      const token = String(socket.handshake.auth?.token ?? '');
      socket.data.user = verifyAccessToken(token);
      next();
    } catch {
      next(new Error('unauthorized'));
    }
  });
  io.on('connection', (socket) => {
    const user = socket.data.user as { id: string };
    void socket.join(`user:${user.id}`);
  });
  return io;
}

/** Tell every open client of this user that something changed. Never throws. */
export function notifyUser(userId: string, topic: string) {
  io?.to(`user:${userId}`).emit('data.changed', { topic, at: new Date().toISOString() });
}

/**
 * After any successful write by a signed-in user, notify their other clients. The topic is the
 * first path segment (checkins, journal, medicine, …) so clients can refresh selectively.
 */
export function notifyOnWrite(req: Request, res: Response, next: NextFunction) {
  if (req.method !== 'GET' && req.method !== 'HEAD' && req.method !== 'OPTIONS') {
    res.on('finish', () => {
      // A route can stay quiet (res.locals.quiet): a background record nobody waits for on another screen.
      if (req.user && res.statusCode >= 200 && res.statusCode < 300 && !res.locals.quiet) {
        const topic = req.path.replace(/^\/+/, '').split('/')[0] || 'data';
        if (topic !== 'auth') notifyUser(req.user.id, topic);
      }
    });
  }
  next();
}
