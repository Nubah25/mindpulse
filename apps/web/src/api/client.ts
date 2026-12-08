/**
 * Typed API client generated from packages/api-contract/openapi.yaml
 * (`npm run gen:api`). The access token lives only in memory; the rotating
 * refresh token is kept in localStorage so a reload keeps you signed in.
 */
import createClient, { type Middleware } from 'openapi-fetch';
import type { components, paths } from './schema';

export type Schemas = components['schemas'];
export type Me = Schemas['Me'];
export type SupportEvent = Schemas['SupportEvent'];
export type QuestionSet = Schemas['QuestionSet'];
export type Question = Schemas['Question'];

const RT_KEY = 'mp.refreshToken';
let accessToken: string | null = null;
let refreshing: Promise<boolean> | null = null;
const listeners = new Set<() => void>();

export const tokens = {
  set(access: string, refresh: string) {
    accessToken = access;
    localStorage.setItem(RT_KEY, refresh);
  },
  clear() {
    accessToken = null;
    localStorage.removeItem(RT_KEY);
    listeners.forEach((l) => l());
  },
  hasSession: () => !!localStorage.getItem(RT_KEY),
  /** A current access token (refreshing first if needed), for the realtime socket. */
  async access(): Promise<string | null> {
    if (!accessToken && localStorage.getItem(RT_KEY)) await refreshSession();
    return accessToken;
  },
  refreshToken: () => localStorage.getItem(RT_KEY),
  onSignedOut(fn: () => void) {
    listeners.add(fn);
    return () => {
      listeners.delete(fn);
    };
  },
};

/** One refresh at a time, even when several requests 401 together. */
export function refreshSession(): Promise<boolean> {
  const rt = tokens.refreshToken();
  if (!rt) return Promise.resolve(false);
  refreshing ??= fetch('/api/v1/auth/refresh', {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ refreshToken: rt }),
  })
    .then(async (r) => {
      if (!r.ok) {
        tokens.clear();
        return false;
      }
      const b = await r.json();
      tokens.set(b.accessToken, b.refreshToken);
      return true;
    })
    .catch(() => false)
    .finally(() => {
      refreshing = null;
    });
  return refreshing;
}

const authMiddleware: Middleware = {
  async onRequest({ request }) {
    if (!accessToken && tokens.hasSession() && !request.url.includes('/auth/')) await refreshSession();
    if (accessToken) request.headers.set('Authorization', `Bearer ${accessToken}`);
    (request as Request & { _retry?: Request })._retry = request.clone();
    return request;
  },
  async onResponse({ request, response }) {
    if (response.status !== 401 || request.url.includes('/auth/')) return response;
    if (!(await refreshSession())) return response;
    const retry = (request as Request & { _retry?: Request })._retry ?? request;
    retry.headers.set('Authorization', `Bearer ${accessToken}`);
    return fetch(retry);
  },
};

export const api = createClient<paths>({ baseUrl: '/api/v1' });
api.use(authMiddleware);

/** fetch() with the bearer token and one refresh-and-retry — for streaming endpoints (SSE). */
export async function authFetch(path: string, init: RequestInit = {}): Promise<Response> {
  if (!accessToken && tokens.hasSession()) await refreshSession();
  const go = () => {
    const headers = new Headers(init.headers);
    if (accessToken) headers.set('Authorization', `Bearer ${accessToken}`);
    return fetch(`/api/v1${path}`, { ...init, headers });
  };
  const res = await go();
  if (res.status === 401 && (await refreshSession())) return go();
  return res;
}

/** Parse a text/event-stream body, calling onEvent for each complete event. */
export async function readSse(res: Response, onEvent: (event: string, data: unknown) => void) {
  const reader = res.body!.pipeThrough(new TextDecoderStream()).getReader();
  let buf = '';
  for (;;) {
    const { value, done } = await reader.read();
    if (done) break;
    buf += value;
    let i: number;
    while ((i = buf.indexOf('\n\n')) >= 0) {
      const block = buf.slice(0, i);
      buf = buf.slice(i + 2);
      const ev = /^event: (.*)$/m.exec(block)?.[1] ?? 'message';
      const data = /^data: (.*)$/m.exec(block)?.[1];
      if (data) onEvent(ev, JSON.parse(data));
    }
  }
}

export class ApiError extends Error {
  constructor(public status: number, public code: string, message: string) {
    super(message);
  }
}

/** Unwrap an openapi-fetch result or throw a friendly ApiError. */
export async function call<T>(
  p: Promise<{ data?: T; error?: unknown; response: Response }>,
): Promise<T> {
  const { data, error, response } = await p;
  if (error || !response.ok) {
    const e = (error as { error?: { code?: string; message?: string } } | undefined)?.error;
    throw new ApiError(response.status, e?.code ?? 'error', e?.message ?? 'Something went wrong. Please try again.');
  }
  return data as T;
}
