import { createContext, useCallback, useContext, useEffect, useState, type ReactNode } from 'react';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import { api, call, tokens, type Me, type Schemas } from '../api/client';

interface AuthState {
  me: Me | null;
  loading: boolean;
  signIn(email: string, password: string): Promise<Me>;
  signUp(form: Schemas['SignupRequest']): Promise<Me>;
  signOut(): Promise<void>;
  refreshMe(): Promise<void>;
}

const Ctx = createContext<AuthState | null>(null);

/** Signing out forgets the music player's remembered song, so the next person on this browser never sees it. */
function forgetLastSongs() {
  try {
    for (const k of Object.keys(localStorage)) if (k.startsWith('mindpulse.music.last.')) localStorage.removeItem(k);
  } catch { /* private mode */ }
}

export function AuthProvider({ children }: { children: ReactNode }) {
  const qc = useQueryClient();
  const [hasSession, setHasSession] = useState(tokens.hasSession());

  useEffect(() => tokens.onSignedOut(() => {
    setHasSession(false);
    qc.clear();
    forgetLastSongs();
  }), [qc]);

  const meQuery = useQuery({
    queryKey: ['me'],
    enabled: hasSession,
    queryFn: () => call(api.GET('/me/profile')),
    retry: false,
  });

  const afterAuth = useCallback(
    async (res: { accessToken: string; refreshToken: string }) => {
      tokens.set(res.accessToken, res.refreshToken);
      setHasSession(true);
      const me = await call(api.GET('/me/profile'));
      qc.setQueryData(['me'], me);
      return me;
    },
    [qc],
  );

  const value: AuthState = {
    me: hasSession ? meQuery.data ?? null : null,
    loading: hasSession && meQuery.isPending,
    signIn: async (email, password) => afterAuth(await call(api.POST('/auth/login', { body: { email, password } }))),
    signUp: async (form) => afterAuth(await call(api.POST('/auth/register', { body: form }))),
    signOut: async () => {
      const rt = tokens.refreshToken();
      if (rt) await api.POST('/auth/logout', { body: { refreshToken: rt } }).catch(() => undefined);
      tokens.clear();
    },
    refreshMe: async () => {
      await qc.invalidateQueries({ queryKey: ['me'] });
    },
  };
  return <Ctx.Provider value={value}>{children}</Ctx.Provider>;
}

export function useAuth() {
  const v = useContext(Ctx);
  if (!v) throw new Error('useAuth outside AuthProvider');
  return v;
}
