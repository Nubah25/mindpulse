/**
 * Realtime sync: when the API runs as a long-lived server it pushes `data.changed` to the room
 * user:{id} after any write by that user, and we refresh whatever this tab is showing. On
 * serverless hosting `/realtime` says disabled and we never open a socket (react-query's
 * refetch-on-focus still keeps things fresh).
 */
import { useEffect } from 'react';
import { useQueryClient } from '@tanstack/react-query';
import type { Socket } from 'socket.io-client';
import { api, refreshSession, tokens } from './client';

export function useRealtime(userId: string | null | undefined) {
  const qc = useQueryClient();
  useEffect(() => {
    if (!userId) return;
    let socket: Socket | null = null;
    let cancelled = false;
    (async () => {
      const info = await api.GET('/realtime').catch(() => null);
      if (cancelled || !info?.data?.enabled) return;
      const { io } = await import('socket.io-client');
      if (cancelled) return;
      socket = io({
        path: info.data.path,
        transports: ['websocket'],
        // Called on every (re)connect, so an expired 15-minute token is swapped for a fresh one.
        auth: (cb) => void tokens.access().then((token) => cb({ token })),
      });
      // A refused handshake isn't retried automatically: refresh the session once, then reconnect.
      let retried = false;
      socket.on('connect', () => (retried = false));
      socket.on('connect_error', (e) => {
        if (e.message !== 'unauthorized' || retried) return;
        retried = true;
        void refreshSession().then((ok) => ok && !cancelled && socket?.connect());
      });
      socket.on(info.data.event, () => void qc.invalidateQueries());
    })();
    return () => {
      cancelled = true;
      socket?.close();
    };
  }, [userId, qc]);
}
