import { useEffect, useRef, useState } from 'react';
import { useNavigate, useSearchParams } from 'react-router-dom';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';
import { api, call, type Schemas } from '../../api/client';
import { useAuth } from '../../auth/AuthContext';
import { ErrorText, Spinner } from '../../components/ui';

type Game = Schemas['Game'];
const CHANNEL = 'mindpulse-game';
const ICON: Record<string, string> = {
  breathsync: '🫧', thought_cloud_sorter: '☁️', echoes_of_joy: '🃏', lantern_drift: '🏮', tiny_steps_garden: '🌷',
  perspective_lens: '🔍', grounding_54321: '🏞️', gratitude_constellation: '✨', echo_dialogue: '💬', soundscape_weaver: '🎶',
};

/** Catalogue of the ten games; one opens full screen in the Flutter embed (/games/). */
export function Games() {
  const { t, i18n } = useTranslation();
  const { me } = useAuth();
  const [params, setParams] = useSearchParams();
  const [notice, setNotice] = useState<string | null>(null);
  const games = useQuery({ queryKey: ['games'], queryFn: () => call(api.GET('/games')) });
  const bn = i18n.language === 'bn';
  const playing = games.data?.find((g) => g.id === params.get('play')) ?? null;

  if (games.isPending) return <Spinner />;
  if (games.error) return <ErrorText error={games.error} />;
  const picks = new Set(me?.profile?.preferredGames ?? []);
  const mine = games.data.filter((g) => picks.has(g.id));
  const rest = games.data.filter((g) => !picks.has(g.id));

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
      {mine.length > 0 && (
        <section aria-labelledby="g-mine" className="space-y-3">
          <h2 id="g-mine" className="font-semibold text-ink-500 dark:text-sand-200">{t('games.forYou')}</h2>
          {grid(mine)}
        </section>
      )}
      <section aria-labelledby="g-more" className="space-y-3">
        {mine.length > 0 && <h2 id="g-more" className="font-semibold text-ink-500 dark:text-sand-200">{t('games.more')}</h2>}
        {grid(rest)}
      </section>
    </div>
    {/* Outside the spaced column: a margin on a fixed overlay would push it down. */}
    {playing && <Player game={playing} lang={bn ? 'bn' : 'en'} onClose={close} />}
    </>
  );
}

function Player({ game, lang, onClose }: { game: Game; lang: 'en' | 'bn'; onClose(msg?: string): void }) {
  const { t } = useTranslation();
  const nav = useNavigate();
  const qc = useQueryClient();
  const frame = useRef<HTMLIFrameElement>(null);
  const started = useRef(new Date());
  const done = useRef(false);
  const [loaded, setLoaded] = useState(false);

  useEffect(() => {
    const onMessage = async (e: MessageEvent) => {
      // Only our own embed, in our own iframe.
      if (e.origin !== window.location.origin || e.source !== frame.current?.contentWindow || typeof e.data !== 'string') return;
      let msg: { type?: string; event?: string; result?: { completed: boolean; metrics: Record<string, unknown>; freeText?: string } };
      try { msg = JSON.parse(e.data); } catch { return; }
      if (msg.type !== CHANNEL) return;
      if (msg.event === 'ready') {
        setLoaded(true);
        frame.current?.contentWindow?.postMessage(JSON.stringify({ type: CHANNEL, event: 'init', config: game.config ?? {} }), window.location.origin);
      } else if (msg.event === 'done' && msg.result && !done.current) {
        done.current = true;
        try {
          const res = await call(api.POST('/games/{id}/sessions', {
            params: { path: { id: game.id } },
            body: {
              startedAt: started.current.toISOString(), endedAt: new Date().toISOString(), completed: !!msg.result.completed,
              localHour: started.current.getHours(), metrics: msg.result.metrics ?? {}, freeText: msg.result.freeText || undefined, source: 'web',
            },
          }));
          void qc.invalidateQueries({ queryKey: ['risk'] });
          if (res.supportEvent) void qc.invalidateQueries({ queryKey: ['support'] });
          // Crisis words in a worry or reflection open Emergency Support straight away.
          if (res.supportEvent?.level === 'emergency') return nav(`/app/support?event=${res.supportEvent.id}`, { replace: true });
          onClose(msg.result.completed ? t('games.saved') : undefined);
        } catch {
          onClose(t('games.notSaved'));
        }
      }
    };
    window.addEventListener('message', onMessage);
    return () => window.removeEventListener('message', onMessage);
  }, [game, nav, onClose, qc, t]);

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
