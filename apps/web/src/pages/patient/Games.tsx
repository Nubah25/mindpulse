import { useEffect, useRef, useState, type ReactNode } from 'react';
import { useNavigate, useSearchParams } from 'react-router-dom';
import { retiredModeRedirect } from '../../games/retiredModes';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';
import { api, ApiError, call, type Schemas } from '../../api/client';
import { Button, ErrorText, Spinner } from '../../components/ui';
import { flushSessions, queueDraft, recordSession, saveDraft } from '../../games/queue';
import { flushUnsent, saveProgress, saveSettings, unsent } from '../../games/unsent';
import { MOOD_SUGGESTIONS, continueFrom, lookOf, logoUrl, suggestedGame, tint, isFirstLaunch, markSeen } from '../../games/look';
import { GameLogo } from '../../games/GameLogo';
import { useAuth } from '../../auth/AuthContext';
import { artworksSupported, deleteArtwork, downloadPng, listLocal, loadLocal, pngBlob, saveArtwork, syncAll, type Artwork } from '../../lib/artworks';
import { saveSafebox } from '../../lib/safeboxApi';
import { usePlayer } from '../../music/player';

/** The answer to "Pause your music while playing?" ('pause' or 'keep'), asked once in this browser. */
const MUSIC_CHOICE_KEY = 'mindpulse.games.musicChoice';

type Game = Schemas['Game'];
const CHANNEL = 'mindpulse-game';
const MOODS = Object.keys(MOOD_SUGGESTIONS);

/**
 * The Games hub: a calm header with the sound switch, "How are you feeling?" (which suggests a game), a Continue
 * card for a game left part-way, and the game cards. A card opens the game's intro (how to play, why it helps,
 * modes); a game opens full screen in the Flutter embed (/games/), the same code as the phone.
 */
export function Games() {
  const { t, i18n } = useTranslation();
  const qc = useQueryClient();
  const [params, setParams] = useSearchParams();
  const [notice, setNotice] = useState<string | null>(null);
  const [mood, setMood] = useState<string | null>(null);
  const [intro, setIntro] = useState<Game | null>(null);
  const games = useQuery({ queryKey: ['games'], queryFn: () => call(api.GET('/games')) });
  const progress = useQuery({ queryKey: ['games', 'progress'], queryFn: () => call(api.GET('/games/progress')) });
  const settings = useQuery({ queryKey: ['games', 'settings'], queryFn: () => call(api.GET('/games/settings')) });
  const bn = i18n.language === 'bn';
  // An old link to a mode that is no longer offered goes to the right place instead (never an error).
  const modeRedirect = retiredModeRedirect(params.get('play'), params.get('mode'));
  const playing = modeRedirect ? null : (games.data?.find((g) => g.id === params.get('play')) ?? null);
  useEffect(() => {
    if (!modeRedirect || !games.data) return;
    if ('intro' in modeRedirect) {
      setParams({}, { replace: true });
      setIntro(games.data.find((g) => g.id === modeRedirect.intro) ?? null);
    } else {
      setParams({ play: modeRedirect.play, mode: modeRedirect.mode }, { replace: true });
    }
  }, [modeRedirect, games.data, setParams]);
  // An old link to a game that has been retired: back to the hub with a gentle note (never an error).
  const retired = !!games.data && !!params.get('play') && !playing && !modeRedirect;
  useEffect(() => {
    if (!retired) return;
    setParams({}, { replace: true });
    setNotice(t('games.retired'));
  }, [retired, setParams, t]);

  // Sessions, progress and the sound setting from while offline go up when Games opens, and when the browser comes
  // back online.
  useEffect(() => {
    const send = () => {
      void flushSessions();
      void flushUnsent().then(() => qc.invalidateQueries({ queryKey: ['games'] }));
    };
    send();
    window.addEventListener('online', send);
    return () => window.removeEventListener('online', send);
  }, [qc]);

  if (games.isPending) return <Spinner />;
  if (games.error) {
    const offline = !navigator.onLine || !(games.error instanceof ApiError);
    if (!offline) return <ErrorText error={games.error} />;
    return (
      <OfflineNotice>
        <Button onClick={() => void games.refetch()}>{t('games.offline.retry')}</Button>
      </OfflineNotice>
    );
  }

  const title = (g: Game) => (bn && g.titleBn) || g.title;
  const play = (id: string, mode?: string) => { setNotice(null); setIntro(null); setParams(mode ? { play: id, mode } : { play: id }); };
  const close = (msg?: string) => {
    setParams({}, { replace: true });
    void qc.invalidateQueries({ queryKey: ['games', 'progress'] });
    if (msg) setNotice(msg);
  };

  const soundOn = unsent().settings?.soundOn ?? settings.data?.soundOn ?? true;
  const toggleSound = () => {
    const s = settings.data;
    const body = { soundOn: !soundOn, volume: s?.volume ?? 0.6, hapticsOn: s?.hapticsOn ?? true, options: s?.options ?? {} };
    if (s) qc.setQueryData(['games', 'settings'], { ...s, ...body }); // shows at once, even offline
    void saveSettings(body).then((r) => r && qc.setQueryData(['games', 'settings'], r));
  };

  const ids = games.data.map((g) => g.id);
  const suggestedId = suggestedGame(mood, ids);
  const suggested = games.data.find((g) => g.id === suggestedId) ?? null;
  const rest = games.data.filter((g) => g.id !== suggestedId);
  const cont = continueFrom(progress.data ?? [], ids, bn);
  const contGame = cont && games.data.find((g) => g.id === cont.gameId);

  return (
    <>
    <div className="mx-auto max-w-4xl space-y-6">
      <header className="flex items-start gap-3">
        <div className="flex-1">
          <h1 className="text-3xl font-semibold text-sage-800 dark:text-sage-100">{t('games.title')}</h1>
          <p className="mt-1 text-ink-500 dark:text-sand-200">{t('games.subtitle')}</p>
        </div>
        <button
          onClick={toggleSound}
          aria-label={soundOn ? t('games.soundOn') : t('games.soundOff')}
          title={soundOn ? t('games.soundOn') : t('games.soundOff')}
          aria-pressed={!soundOn}
          className="grid h-14 w-14 shrink-0 place-items-center rounded-full bg-white text-2xl ring-1 ring-sand-200 hover:ring-sage-300 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200 dark:bg-ink-900 dark:ring-ink-700"
        >
          <span aria-hidden>{soundOn ? '🔊' : '🔇'}</span>
        </button>
      </header>
      {notice && <p role="status" className="rounded-2xl bg-sage-50 px-4 py-3 text-sage-900 ring-1 ring-sage-100 dark:bg-sage-900 dark:text-sage-50">{notice}</p>}

      <section aria-labelledby="mood-prompt">
        <h2 id="mood-prompt" className="mb-2 font-semibold">{t('games.moodPrompt')}</h2>
        <div className="flex flex-wrap gap-2" role="group" aria-labelledby="mood-prompt">
          {MOODS.map((m) => (
            <button
              key={m}
              aria-pressed={mood === m}
              onClick={() => setMood(mood === m ? null : m)}
              className={`min-h-[44px] rounded-full px-4 text-sm font-medium ring-1 transition focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200 ${
                mood === m ? 'bg-sage-600 text-white ring-sage-600' : 'bg-white text-ink-900 ring-sand-200 hover:ring-sage-300 dark:bg-ink-900 dark:text-sand-50 dark:ring-ink-700'
              }`}
            >
              {t(`games.moods.${m}`)}
            </button>
          ))}
        </div>
      </section>

      {cont && contGame && (
        <button
          onClick={() => play(contGame.id)}
          className="flex w-full items-center gap-4 rounded-3xl bg-white p-3 text-left ring-1 ring-sand-200 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200 dark:bg-ink-900 dark:ring-ink-700"
          style={{ backgroundImage: tint(lookOf(contGame.id, contGame.colorTokens), 0x33) }}
        >
          <GameLogo id={contGame.id} size={40} />
          <span className="flex-1 font-semibold">{t('games.continue', { game: title(contGame), label: cont.label })}</span>
          <span aria-hidden className="text-3xl text-sage-700 dark:text-sage-200">▶</span>
        </button>
      )}

      <section aria-label={t('games.title')} className="space-y-3">
        {suggested && (
          <GameCard game={suggested} title={title(suggested)} wide reason={t(`games.reason.${suggested.id}`)} onOpen={() => setIntro(suggested)} />
        )}
        <ul className="grid grid-cols-2 gap-3 md:grid-cols-3">
          {rest.map((g) => (
            <li key={g.id}><GameCard game={g} title={title(g)} onOpen={() => setIntro(g)} /></li>
          ))}
        </ul>
      </section>
    </div>
    {intro && <Intro game={intro} title={title(intro)} onPlay={play} onClose={() => setIntro(null)} />}
    {/* Outside the spaced column: a margin on a fixed overlay would push it down. */}
    {playing && <Player game={playing} mode={params.get('mode') ?? undefined} lang={bn ? 'bn' : 'en'} onClose={close} />}
    </>
  );
}

/**
 * One game: its logo (72 px, top-left), name, one line and what it's good for, on a very light tint of the game's
 * gradient. The suggested game is wide, with a glow and the reason.
 */
function GameCard({ game, title, onOpen, wide = false, reason }: { game: Game; title: string; onOpen(): void; wide?: boolean; reason?: string }) {
  const { t } = useTranslation();
  const look = lookOf(game.id, game.colorTokens);
  const line = wide && reason ? reason : t(`games.line.${game.id}`);
  return (
    <button
      onClick={onOpen}
      className={`flex h-full w-full gap-4 rounded-3xl bg-white p-4 text-left ring-1 ring-sand-200 transition hover:ring-sage-300 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200 active:scale-[0.99] dark:bg-ink-900 dark:ring-ink-700 ${wide ? 'items-center' : 'flex-col'}`}
      style={{ backgroundImage: tint(look), ...(wide ? { boxShadow: `0 0 0 2px ${look.to}, 0 0 22px 2px ${look.to}99` } : {}) }}
    >
      <GameLogo id={game.id} size={72} />
      <span className="flex flex-1 flex-col">
        {wide && <span className="text-sm font-bold text-sage-700 dark:text-sage-200">{t('games.suggested')}</span>}
        <span className="text-lg font-semibold">{title}</span>
        <span className="mt-0.5 text-sm text-ink-500 dark:text-sand-200">{line}</span>
        {game.goodFor && (
          <span className="mt-2 self-start rounded-full px-2.5 py-0.5 text-xs font-semibold" style={{ background: look.from, color: look.ink }}>
            {t(`games.goodFor.${game.goodFor}`)}
          </span>
        )}
      </span>
    </button>
  );
}

/** A game's intro: its logo, how to play, why it helps, and one button per mode. */
function Intro({ game, title, onPlay, onClose }: { game: Game; title: string; onPlay(id: string, mode?: string): void; onClose(): void }) {
  const { t } = useTranslation();
  const ref = useRef<HTMLDialogElement>(null);
  useEffect(() => {
    const d = ref.current;
    if (d && !d.open) d.showModal();
  }, []);
  const modes = game.modes?.length ? game.modes : ['classic'];
  return (
    <dialog
      ref={ref}
      onClose={onClose}
      onClick={(e) => { if (e.target === ref.current) onClose(); }}
      aria-labelledby="game-intro-title"
      className="w-[min(32rem,calc(100vw-2rem))] rounded-3xl bg-sand-50 p-0 text-ink-900 backdrop:bg-ink-950/50 dark:bg-ink-900 dark:text-sand-50"
    >
      <div className="space-y-4 p-5">
        <GameLogo id={game.id} size={96} className="mx-auto" />
        <h2 id="game-intro-title" className="text-2xl font-semibold">{title}</h2>
        <p className="leading-relaxed">{t(`games.intro.${game.id}.how`)}</p>
        <p className="leading-relaxed text-ink-500 dark:text-sand-200">{t(`games.intro.${game.id}.why`)}</p>
        <div className="flex flex-col gap-2">
          {modes.map((m, i) => (
            <button
              key={m}
              onClick={() => onPlay(game.id, m)}
              className={`min-h-[56px] rounded-2xl px-5 font-semibold focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200 ${i === 0 ? 'bg-sage-600 text-white hover:bg-sage-700' : 'bg-white text-sage-800 ring-1 ring-sage-300 dark:bg-ink-950 dark:text-sage-100'}`}
            >
              ▶ {modes.length > 1 ? t(`games.modes.${game.id}.${m}`) : t('games.play')}
            </button>
          ))}
          <button onClick={onClose} className="min-h-[48px] rounded-2xl px-5 text-ink-500 hover:text-ink-900 dark:text-sand-200">{t('common.close')}</button>
        </div>
      </div>
    </dialog>
  );
}

type GameResultMsg = { completed: boolean; metrics: Record<string, unknown>; freeText?: string; mode?: string; feelingAfter?: number };
type EmbedMsg = { type?: string; event?: string; result?: GameResultMsg; settings?: Record<string, unknown>; state?: Record<string, unknown>; requestId?: number; method?: string; args?: Record<string, unknown> };

/** One game, full screen, in the Flutter embed (same code as the phone). */
function Player({ game, mode, lang, onClose }: { game: Game; mode?: string; lang: 'en' | 'bn'; onClose(msg?: string): void }) {
  const { t } = useTranslation();
  const nav = useNavigate();
  const qc = useQueryClient();
  const { me } = useAuth();
  const frame = useRef<HTMLIFrameElement>(null);
  const started = useRef(new Date());
  // The client id of the session being played: its drafts and the finished session share it (see games/drafts.ts).
  const sessionId = useRef(crypto.randomUUID());
  const savedAny = useRef(false);
  const progressTimer = useRef<number>();
  const pendingSave = useRef<() => void>();
  const [loaded, setLoaded] = useState(false);
  const [offline, setOffline] = useState(() => !navigator.onLine);
  useEffect(() => {
    const on = () => setOffline(false);
    const off = () => setOffline(true);
    window.addEventListener('online', on);
    window.addEventListener('offline', off);
    return () => {
      window.removeEventListener('online', on);
      window.removeEventListener('offline', off);
    };
  }, []);
  const settings = useQuery({ queryKey: ['games', 'settings'], queryFn: () => call(api.GET('/games/settings')) });
  const progress = useQuery({ queryKey: ['games', 'progress'], queryFn: () => call(api.GET('/games/progress')) });
  const ready = settings.isFetched && progress.isFetched;
  const [embedReady, setEmbedReady] = useState(false);
  // Read once per opening: the how-to-play card shows on a game's very first launch in this browser.
  const [firstLaunch] = useState(() => isFirstLaunch(game.id));

  // The person's music (the Music feature): if it is playing, pause it for the game or keep it with softer game
  // sounds. Asked the first time; after that the answer stands.
  const player = usePlayer();
  const playerRef = useRef(player);
  playerRef.current = player;
  const pausedMusic = useRef(false);
  const [music, setMusic] = useState<'ask' | 'pause' | 'keep' | 'none'>(() => {
    if (!player.playing) return 'none';
    const saved = localStorage.getItem(MUSIC_CHOICE_KEY);
    return saved === 'pause' || saved === 'keep' ? saved : 'ask';
  });
  useEffect(() => {
    if (music === 'pause' && !pausedMusic.current && playerRef.current.playing) {
      pausedMusic.current = true;
      playerRef.current.toggle();
    }
  }, [music]);
  // The music paused for the game carries on afterwards.
  useEffect(
    () => () => {
      if (pausedMusic.current && !playerRef.current.playing) playerRef.current.toggle();
    },
    [],
  );
  const answerMusic = (choice: 'pause' | 'keep') => {
    localStorage.setItem(MUSIC_CHOICE_KEY, choice);
    setMusic(choice);
  };

  // Start the game once both the embed and the person's settings/progress are ready.
  useEffect(() => {
    if (!embedReady || !ready || music === 'ask') return;
    setLoaded(true);
    frame.current?.contentWindow?.postMessage(JSON.stringify({
      type: CHANNEL, event: 'init', config: game.config ?? {},
      settings: settings.data ?? null,
      // Offline (settings didn't load): no feeling question, since the daily limit can't be checked.
      feelingPromptsLeft: settings.data?.feelingPromptsLeftToday ?? 0,
      progress: progress.data?.find((p) => p.gameId === game.id)?.state ?? null,
      firstLaunch,
      softerEffects: music === 'keep',
    }), window.location.origin);
    markSeen(game.id);
  }, [embedReady, ready, game, settings.data, progress.data, firstLaunch, music]);

  useEffect(() => {
    const userId = me?.id ?? 'anon';
    const sync = () => (qc.getQueryData(['games', 'settings']) as Schemas['GameSettings'] | undefined)?.options?.canvasSync === true;
    let synced = false;
    const embedCall = async (method: string, a: Record<string, unknown>): Promise<unknown> => {
      switch (method) {
        case 'art.list':
          if (!artworksSupported()) return [];
          // Once per opening, with sync on: bring pictures from other devices (never waits more than 4 s).
          if (sync() && !synced) {
            synced = true;
            await Promise.race([syncAll(userId), new Promise((r) => setTimeout(r, 4000))]);
          }
          return listLocal(userId);
        case 'art.load':
          return loadLocal(userId, String(a.id));
        case 'art.save':
          return saveArtwork(userId, a.artwork as Artwork, sync());
        case 'art.delete':
          return deleteArtwork(userId, String(a.id), sync());
        case 'export':
          downloadPng(String(a.png), String(a.name || 'moodcanvas'));
          return true;
        case 'safebox.add': {
          const title = String(a.title || 'MoodCanvas');
          // Kept with the account, so the picture is in the Safe Box on the phone too.
          await saveSafebox({ id: crypto.randomUUID(), kind: 'photo', title, caption: 'MoodCanvas', createdAt: new Date().toISOString() }, pngBlob(String(a.png)));
          void qc.invalidateQueries({ queryKey: ['safebox'] });
          return true;
        }
        default:
          throw new Error(`unknown ${method}`);
      }
    };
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
        const clientId = sessionId.current;
        started.current = new Date(); // "Play again" starts a new session
        sessionId.current = crypto.randomUUID();
        const res = await recordSession({ gameId: game.id, startedAt, result: msg.result }, clientId);
        if (msg.result.completed && res) savedAny.current = true;
        void qc.invalidateQueries({ queryKey: ['risk'] });
        void qc.invalidateQueries({ queryKey: ['games', 'settings'] }); // the daily feeling-prompt count
        const ev = res?.results.map((r) => r.supportEvent).find((s) => s?.level === 'emergency');
        if (res?.results.some((r) => r.supportEvent)) void qc.invalidateQueries({ queryKey: ['support'] });
        // Crisis words in a reflection open Emergency Support straight away.
        if (ev) nav(`/app/support?event=${ev.id}`, { replace: true });
      } else if (msg.event === 'checkpoint' && msg.result) {
        saveDraft({ gameId: game.id, startedAt: started.current, result: msg.result }, sessionId.current);
      } else if (msg.event === 'exit') {
        onClose(savedAny.current ? t('games.saved') : undefined);
      } else if (msg.event === 'settings' && msg.settings) {
        const { soundOn, volume, hapticsOn, options } = msg.settings as Schemas['GameSettingsInput'];
        const before = qc.getQueryData(['games', 'settings']) as Schemas['GameSettings'] | undefined;
        if (before) qc.setQueryData(['games', 'settings'], { ...before, soundOn, volume, hapticsOn, options: { ...before.options, ...options } });
        void saveSettings({ soundOn, volume, hapticsOn, options }).then((r) => r && qc.setQueryData(['games', 'settings'], r));
      } else if (msg.event === 'rpc' && typeof msg.requestId === 'number' && msg.method) {
        // MoodCanvas: My Gallery, export and Safe Box (the game asks; this page does it and answers).
        const reply = (ok: boolean, data?: unknown) =>
          frame.current?.contentWindow?.postMessage(JSON.stringify({ type: CHANNEL, event: 'reply', requestId: msg.requestId, ok, data: data ?? null }), window.location.origin);
        try {
          reply(true, await embedCall(msg.method, msg.args ?? {}));
        } catch {
          reply(false);
        }
      } else if (msg.event === 'progress' && msg.state) {
        const state = msg.state;
        const save = () => {
          pendingSave.current = undefined;
          void saveProgress(game.id, state); // offline, it waits in the browser
        };
        pendingSave.current = save;
        window.clearTimeout(progressTimer.current);
        progressTimer.current = window.setTimeout(save, 1000);
      }
    };
    window.addEventListener('message', onMessage);
    return () => window.removeEventListener('message', onMessage);
  }, [game, nav, onClose, qc, t, me?.id]);

  // Leaving the page (e.g. Get support now) before the debounced save: send it now rather than lose it. The same
  // for a session still being played: its latest draft is queued and sent.
  useEffect(() => {
    const leaving = () => {
      queueDraft(sessionId.current);
      void flushSessions();
    };
    window.addEventListener('pagehide', leaving); // the tab is closing or navigating away
    return () => {
      window.removeEventListener('pagehide', leaving);
      window.clearTimeout(progressTimer.current);
      pendingSave.current?.();
      leaving();
    };
  }, []);

  // While a game is open, the browser tab shows that game's logo (every icon link the page has, so the
  // browser can't pick the MindPulse .ico or .svg instead); closing it puts the MindPulse icons back.
  useEffect(() => {
    const href = logoUrl(game.id);
    if (!href) return;
    let links = [...document.querySelectorAll<HTMLLinkElement>('link[rel="icon"]')];
    const added = links.length === 0;
    if (added) {
      const link = document.createElement('link');
      link.rel = 'icon';
      document.head.appendChild(link);
      links = [link];
    }
    const before = links.map((l) => ({ href: l.getAttribute('href'), type: l.getAttribute('type') }));
    for (const l of links) {
      l.type = 'image/svg+xml';
      l.href = href;
    }
    return () => {
      if (added) links[0].remove();
      else links.forEach((l, i) => {
        const was = before[i];
        if (was.href != null) l.setAttribute('href', was.href);
        if (was.type == null) l.removeAttribute('type');
        else l.setAttribute('type', was.type);
      });
    };
  }, [game.id]);

  useEffect(() => {
    const onKey = (e: KeyboardEvent) => { if (e.key === 'Escape') onClose(); };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [onClose]);

  return (
    <div role="dialog" aria-modal="true" aria-label={(lang === 'bn' && game.titleBn) || game.title} className="fixed inset-0 z-50 bg-sand-50 dark:bg-ink-950">
      {!loaded && (
        // While the game gets ready: its logo, glowing softly (still when the person prefers less motion).
        <div role="status" className="absolute inset-0 grid place-items-center">
          <span className="sr-only">{t('games.loading')}</span>
          <GameLogo id={game.id} size={96} className="motion-safe:animate-pulse" />
        </div>
      )}
      {offline && !loaded && (
        <div className="absolute inset-0 z-20 grid place-items-center bg-sand-50 p-4 dark:bg-ink-950">
          <OfflineNotice>
            <Button onClick={() => onClose()}>{t('games.offline.back')}</Button>
          </OfflineNotice>
        </div>
      )}
      {music === 'ask' && (
        <div className="absolute inset-0 z-10 grid place-items-center bg-ink-950/30 p-4">
          <div role="alertdialog" aria-modal="true" aria-labelledby="music-ask-title" aria-describedby="music-ask-body" className="w-full max-w-sm rounded-3xl bg-white p-6 shadow-xl dark:bg-ink-900">
            <h2 id="music-ask-title" className="text-lg font-semibold text-ink-900 dark:text-sand-50">{t('games.musicAsk.title')}</h2>
            <p id="music-ask-body" className="mt-2 text-ink-700 dark:text-sand-200">{t('games.musicAsk.body')}</p>
            <div className="mt-5 flex flex-wrap justify-end gap-2">
              <button type="button" onClick={() => answerMusic('keep')} className="min-h-12 rounded-2xl px-4 font-medium text-sage-800 hover:bg-sage-50 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-300 dark:text-sage-200 dark:hover:bg-ink-800">{t('games.musicAsk.keep')}</button>
              <button type="button" autoFocus onClick={() => answerMusic('pause')} className="min-h-12 rounded-2xl bg-sage-600 px-4 font-medium text-white hover:bg-sage-700 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-300">{t('games.musicAsk.pause')}</button>
            </div>
          </div>
        </div>
      )}
      <iframe
        ref={frame}
        title={(lang === 'bn' && game.titleBn) || game.title}
        src={`/games/index.html?game=${encodeURIComponent(game.id)}&lang=${lang}${mode ? `&mode=${encodeURIComponent(mode)}` : ''}`}
        allow="autoplay"
        className="block h-full w-full border-0"
      />
    </div>
  );
}

/** No connection: what works and what doesn't, calmly (a game already open keeps working). */
function OfflineNotice({ children }: { children: ReactNode }) {
  const { t } = useTranslation();
  return (
    <div role="status" className="mx-auto max-w-md space-y-3 rounded-3xl bg-white p-6 text-center ring-1 ring-sand-200 dark:bg-ink-900 dark:ring-ink-700">
      <h2 className="text-lg font-semibold text-ink-900 dark:text-sand-50">{t('games.offline.title')}</h2>
      <p className="text-ink-700 dark:text-sand-200">{t('games.offline.body')}</p>
      {children}
    </div>
  );
}
