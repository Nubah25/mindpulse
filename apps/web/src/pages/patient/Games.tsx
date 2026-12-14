import { useEffect, useRef, useState } from 'react';
import { useNavigate, useSearchParams } from 'react-router-dom';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';
import { api, call, type Schemas } from '../../api/client';
import { ErrorText, Spinner } from '../../components/ui';
import { flushSessions, recordSession } from '../../games/queue';

type Game = Schemas['Game'];
const CHANNEL = 'mindpulse-game';
const ICON: Record<string, string> = {
  echoes_of_joy: '🃏',
};

/** The Games hub; a game opens full screen in the Flutter embed (/games/). */
export function Games() {
  const { t, i18n } = useTranslation();
  const [params, setParams] = useSearchParams();
  const [notice, setNotice] = useState<string | null>(null);
  const games = useQuery({ queryKey: ['games'], queryFn: () => call(api.GET('/games')) });
  const bn = i18n.language === 'bn';
  const playing = games.data?.find((g) => g.id === params.get('play')) ?? null;
  // An old link to a game that has been retired: back to the hub with a gentle note (never an error).
  const retired = !!games.data && !!params.get('play') && !playing;
  useEffect(() => {
    if (!retired) return;
    setParams({}, { replace: true });
    setNotice(t('games.retired'));
  }, [retired, setParams, t]);

  // Sessions played offline go up when Games opens, and when the browser comes back online.
  useEffect(() => {
    void flushSessions();
    const online = () => void flushSessions();
    window.addEventListener('online', online);
    return () => window.removeEventListener('online', online);
  }, []);

  if (games.isPending) return <Spinner />;
  if (games.error) return <ErrorText error={games.error} />;

  const open = (id: string) => { setNotice(null); setParams({ play: id }); };
  const close = (msg?: string) => { setParams({}, { replace: true }); if (msg) setNotice(msg); };

  const grid = (list: Game[]) => (
    <ul className="grid gap-3 sm:grid-cols-2">
      {list.map((g) => (
        <li key={g.id}>
          <button
            onClick={() => open(g.id)}
            className="flex h-full w-full items-start gap-4 rounded-3xl bg-white p-5 text-left ring-1 ring-sand-200 transition hover:ring-sage-300 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200 dark:bg-ink-900 dark:ring-ink-700"
          >
            <span aria-hidden className="grid h-12 w-12 shrink-0 place-items-center rounded-2xl bg-sage-50 text-2xl dark:bg-sage-900">{ICON[g.id] ?? '🌿'}</span>
            <span className="flex-1">
              <span className="block font-semibold">{(bn && g.titleBn) || g.title}</span>
              <span className="mt-0.5 block text-sm text-ink-500 dark:text-sand-200">{t(`games.desc.${g.id}`, { defaultValue: '' })}</span>
            </span>
            <span className="self-center rounded-full bg-sage-600 px-4 py-2 text-sm font-medium text-white">{t('games.play')}</span>
          </button>
        </li>
      ))}
    </ul>
  );

  return (
    <>
    <div className="mx-auto max-w-3xl space-y-6">
      <header>
        <h1 className="text-3xl font-semibold text-sage-800 dark:text-sage-100">{t('games.title')}</h1>
        <p className="mt-1 text-ink-500 dark:text-sand-200">{t('games.subtitle')}</p>
      </header>
      {notice && <p role="status" className="rounded-2xl bg-sage-50 px-4 py-3 text-sage-900 ring-1 ring-sage-100 dark:bg-sage-900 dark:text-sage-50">{notice}</p>}
      <section aria-label={t('games.title')}>{grid(games.data)}</section>
    </div>
    {/* Outside the spaced column: a margin on a fixed overlay would push it down. */}
    {playing && <Player game={playing} lang={bn ? 'bn' : 'en'} onClose={close} />}
    </>
  );
}

type GameResultMsg = { completed: boolean; metrics: Record<string, unknown>; freeText?: string; mode?: string; feelingAfter?: number };
type EmbedMsg = { type?: string; event?: string; result?: GameResultMsg; settings?: Record<string, unknown>; state?: Record<string, unknown> };

/** One game, full screen, in the Flutter embed (same code as the phone). */
function Player({ game, lang, onClose }: { game: Game; lang: 'en' | 'bn'; onClose(msg?: string): void }) {
  const { t } = useTranslation();
  const nav = useNavigate();
  const qc = useQueryClient();
  const frame = useRef<HTMLIFrameElement>(null);
  const started = useRef(new Date());
  const savedAny = useRef(false);
  const progressTimer = useRef<number>();
  const [loaded, setLoaded] = useState(false);
  const settings = useQuery({ queryKey: ['games', 'settings'], queryFn: () => call(api.GET('/games/settings')) });
  const progress = useQuery({ queryKey: ['games', 'progress'], queryFn: () => call(api.GET('/games/progress')) });
  const ready = settings.isFetched && progress.isFetched;
  const [embedReady, setEmbedReady] = useState(false);

  // Start the game once both the embed and the person's settings/progress are ready.
  useEffect(() => {
    if (!embedReady || !ready) return;
    setLoaded(true);
    frame.current?.contentWindow?.postMessage(JSON.stringify({
      type: CHANNEL, event: 'init', config: game.config ?? {},
      settings: settings.data ?? null,
      // Offline (settings didn't load): no feeling question, since the daily limit can't be checked.
      feelingPromptsLeft: settings.data?.feelingPromptsLeftToday ?? 0,
      progress: progress.data?.find((p) => p.gameId === game.id)?.state ?? null,
    }), window.location.origin);
  }, [embedReady, ready, game, settings.data, progress.data]);

  useEffect(() => {
    const onMessage = async (e: MessageEvent) => {
      // Only our own embed, in our own iframe.
      if (e.origin !== window.location.origin || e.source !== frame.current?.contentWindow || typeof e.data !== 'string') return;
      let msg: EmbedMsg;
      try { msg = JSON.parse(e.data); } catch { return; }
      if (msg.type !== CHANNEL) return;
      if (msg.event === 'ready') {
        setEmbedReady(true);
      } else if (msg.event === 'session' && msg.result) {
        const startedAt = started.current;
        started.current = new Date(); // "Play again" starts a new session
        const res = await recordSession({ gameId: game.id, startedAt, result: msg.result });
        if (msg.result.completed && res) savedAny.current = true;
        void qc.invalidateQueries({ queryKey: ['risk'] });
        void qc.invalidateQueries({ queryKey: ['games', 'settings'] }); // the daily feeling-prompt count
        const ev = res?.results.map((r) => r.supportEvent).find((s) => s?.level === 'emergency');
        if (res?.results.some((r) => r.supportEvent)) void qc.invalidateQueries({ queryKey: ['support'] });
        // Crisis words in a reflection open Emergency Support straight away.
        if (ev) nav(`/app/support?event=${ev.id}`, { replace: true });
      } else if (msg.event === 'exit') {
        onClose(savedAny.current ? t('games.saved') : undefined);
      } else if (msg.event === 'settings' && msg.settings) {
        const { soundOn, effectsVolume, musicVolume, hapticsOn, options } = msg.settings as Schemas['GameSettingsInput'];
        void call(api.PUT('/games/settings', { body: { soundOn, effectsVolume, musicVolume, hapticsOn, options } })).then((s) => qc.setQueryData(['games', 'settings'], s)).catch(() => {});
      } else if (msg.event === 'progress' && msg.state) {
        const state = msg.state;
        window.clearTimeout(progressTimer.current);
        progressTimer.current = window.setTimeout(() => {
          void call(api.PUT('/games/progress/{gameId}', { params: { path: { gameId: game.id } }, body: { state, updatedAt: new Date().toISOString(), platform: 'web' } })).catch(() => {});
        }, 1000);
      }
    };
    window.addEventListener('message', onMessage);
    return () => window.removeEventListener('message', onMessage);
  }, [game, nav, onClose, qc, t]);

  useEffect(() => () => window.clearTimeout(progressTimer.current), []);

  useEffect(() => {
    const onKey = (e: KeyboardEvent) => { if (e.key === 'Escape') onClose(); };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [onClose]);

  return (
    <div role="dialog" aria-modal="true" aria-label={(lang === 'bn' && game.titleBn) || game.title} className="fixed inset-0 z-50 bg-sand-50 dark:bg-ink-950">
      {!loaded && <p className="absolute inset-0 grid place-items-center text-ink-500">{t('games.loading')}</p>}
      <iframe
        ref={frame}
        title={(lang === 'bn' && game.titleBn) || game.title}
        src={`/games/index.html?game=${encodeURIComponent(game.id)}&lang=${lang}`}
        allow="autoplay"
        className="block h-full w-full border-0"
      />
    </div>
  );
}
