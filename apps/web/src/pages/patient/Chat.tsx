import { useEffect, useRef, useState, type FormEvent } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { useAuth } from '../../auth/AuthContext';
import { speechSupported, useDictation } from '../../lib/speech';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';
import { api, authFetch, call, readSse, type Schemas } from '../../api/client';
import { Button, Card, Disclaimer, ErrorText, cx } from '../../components/ui';
import { MOOD_EMOJI, usePlayer, type Mood } from '../../music/player';

type Msg = Schemas['ChatMessage'] & { pending?: boolean };
type Support = Schemas['EmergencySupport'];

interface Notice {
  afterId: string;
  crisis: boolean;
  fallback: boolean;
  /** The person's message showed distress — show support options even if only the reply failed. */
  distress: boolean;
  safeboxKind: string | null | undefined; // undefined = no suggestion
  support: Support | null;
  eventId: string | null;
}

export function Chat() {
  const { t, i18n } = useTranslation();
  const { me } = useAuth();
  const dict = useDictation({ lang: i18n.language === 'bn' ? 'bn' : 'en', maxSeconds: 60 });
  const today = useQuery({ queryKey: ['risk', 'today'], queryFn: () => call(api.GET('/risk/today')) });
  const heavy = today.data?.band === 'high';
  const qc = useQueryClient();
  const [convId, setConvId] = useState<string | null>(null);
  const [messages, setMessages] = useState<Msg[]>([]);
  const [notices, setNotices] = useState<Notice[]>([]);
  const [musicCards, setMusicCards] = useState<{ afterId: string; mood: Mood }[]>([]);
  const [text, setText] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>(null);
  const bottom = useRef<HTMLDivElement>(null);

  // Continue the most recent conversation (it may have started on the phone).
  const convs = useQuery({ queryKey: ['chat', 'list'], queryFn: () => call(api.GET('/chat/conversations')) });
  useEffect(() => {
    if (convId || !convs.data) return;
    const latest = convs.data[0];
    if (latest) {
      setConvId(latest.id);
      call(api.GET('/chat/conversations/{id}', { params: { path: { id: latest.id } } })).then((c) => setMessages(c.messages ?? []), setError);
    }
  }, [convs.data, convId]);

  // Braces matter: newer browsers return a Promise from scrollIntoView, and an effect must not return one.
  useEffect(() => {
    bottom.current?.scrollIntoView({ behavior: 'smooth', block: 'end' });
  }, [messages, notices]);

  // Voice input: when listening ends, what the browser heard goes into the text box to review before sending.
  const wasListening = useRef(false);
  useEffect(() => {
    if (wasListening.current && !dict.listening && dict.transcript) {
      const heard = dict.transcript;
      setText((cur) => (cur.trim() ? `${cur.trim()} ${heard}` : heard));
      dict.reset();
    }
    wasListening.current = dict.listening;
  }, [dict]);

  const createConversation = async () => {
    const c = await call(api.POST('/chat/conversations', { body: { source: 'web' } }));
    setConvId(c.id);
    void qc.invalidateQueries({ queryKey: ['chat', 'list'] });
    return c.id;
  };

  /** "New conversation" button: start fresh and clear the screen. */
  const newConversation = async () => {
    await createConversation();
    setMessages([]);
    setNotices([]);
  };

  /** Reads a streamed reply (meta → delta… → reset? → done) into the given placeholder bubble. */
  const consume = async (res: Response, tempBotId: string, tempUserId: string | null, t0 = performance.now()) => {
    let firstAt = 0;
    let meta: { userMessage: Msg; riskLevel: string; supportEvent: Schemas['SupportEvent'] | null; safeboxSuggestion: { kind: string | null } | null; support: Support | null } | null = null;
    await readSse(res, (event, data) => {
      const d = data as Record<string, unknown>;
      if (event === 'meta') {
        meta = d as never;
        if (tempUserId) setMessages((m) => m.map((x) => (x.id === tempUserId ? (d.userMessage as Msg) : x)));
      } else if (event === 'delta') {
        if (!firstAt) firstAt = performance.now() - t0;
        setMessages((m) => m.map((x) => (x.id === tempBotId ? { ...x, content: x.content + (d.text as string) } : x)));
      } else if (event === 'reset') {
        setMessages((m) => m.map((x) => (x.id === tempBotId ? { ...x, content: d.text as string } : x)));
      } else if (event === 'done') {
        if (import.meta.env.DEV) console.debug(`[chat] first text ${Math.round(firstAt)} ms, total ${Math.round(performance.now() - t0)} ms`);
        const reply = d.assistantMessage as Msg;
        setMessages((m) => m.map((x) => (x.id === tempBotId ? reply : x)));
        // The support event and final risk level arrive with "done" (they're saved while the reply streams).
        const mm = { ...meta!, ...(d.supportEvent !== undefined && { supportEvent: d.supportEvent as Schemas['SupportEvent'] | null }), ...(typeof d.riskLevel === 'string' && { riskLevel: d.riskLevel }) };
        const crisis = mm.riskLevel === 'crisis';
        if (crisis || d.fallback || mm.safeboxSuggestion) {
          setNotices((n) => [...n, {
            afterId: reply.id,
            crisis,
            fallback: !!d.fallback,
            distress: crisis || mm.riskLevel === 'concern' || !!mm.supportEvent,
            safeboxKind: mm.safeboxSuggestion ? mm.safeboxSuggestion.kind : undefined,
            support: (d.support as Support | null) ?? mm.support,
            eventId: mm.supportEvent?.id ?? null,
          }]);
        }
        if (mm.supportEvent) void qc.invalidateQueries({ queryKey: ['support'] });
        // They asked for music (or said yes to it): a card that plays a mood mix right here.
        if (typeof d.musicMood === 'string' && !crisis && !d.fallback) setMusicCards((c) => [...c, { afterId: reply.id, mood: d.musicMood as Mood }]);
      }
    });
  };

  /** "Try again" on a reply that failed: the server regenerates it for the same message. */
  const retry = async (failedId: string) => {
    if (!convId || busy) return;
    setBusy(true);
    setError(null);
    const tempBot: Msg = { id: `tmp-a-${Date.now()}`, role: 'assistant', content: '', createdAt: new Date().toISOString(), crisisFlag: false, pending: true };
    const failed = messages.find((m) => m.id === failedId);
    setMessages((m) => m.map((x) => (x.id === failedId ? tempBot : x)));
    setNotices((n) => n.filter((x) => x.afterId !== failedId));
    try {
      const res = await authFetch(`/chat/conversations/${convId}/retry`, { method: 'POST', headers: { accept: 'text/event-stream' } });
      if (!res.ok) {
        const body = await res.json().catch(() => ({}));
        throw new Error(res.status === 429 ? t('chat.rateLimited') : body?.error?.message ?? t('common.error'));
      }
      await consume(res, tempBot.id, null);
    } catch (err) {
      if (failed) setMessages((m) => m.map((x) => (x.id === tempBot.id ? failed : x)));
      setError(err);
    } finally {
      setBusy(false);
    }
  };

  const send = async (e: FormEvent) => {
    e.preventDefault();
    const content = text.trim();
    if (!content || busy) return;
    const t0 = performance.now(); // debug timing: time to first visible text and total (dev builds only)
    setBusy(true);
    setError(null);
    setText('');
    const tempUser: Msg = { id: `tmp-u-${Date.now()}`, role: 'user', content, createdAt: new Date().toISOString(), crisisFlag: false, pending: true };
    const tempBot: Msg = { id: `tmp-a-${Date.now()}`, role: 'assistant', content: '', createdAt: new Date().toISOString(), crisisFlag: false, pending: true };
    setMessages((m) => [...m, tempUser, tempBot]);
    try {
      // First message ever: create the conversation without clearing the optimistic bubbles.
      const id = convId ?? (await createConversation());
      const res = await authFetch(`/chat/conversations/${id}/messages`, {
        method: 'POST',
        headers: { 'content-type': 'application/json', accept: 'text/event-stream' },
        body: JSON.stringify({ content }),
      });
      if (!res.ok) {
        const body = await res.json().catch(() => ({}));
        throw new Error(res.status === 429 ? t('chat.rateLimited') : body?.error?.message ?? t('common.error'));
      }
      await consume(res, tempBot.id, tempUser.id, t0);
    } catch (err) {
      setMessages((m) => m.filter((x) => x.id !== tempBot.id && x.id !== tempUser.id));
      setText(content);
      setError(err);
    } finally {
      setBusy(false);
    }
  };

  return (
    <div className="mx-auto flex h-[calc(100vh-4rem)] max-w-3xl flex-col gap-4">
      <header className="flex flex-wrap items-center justify-between gap-3">
        <div className="flex items-center gap-3">
          <span aria-hidden className="grid h-11 w-11 place-items-center rounded-full bg-sage-600 text-lg font-semibold text-white">M</span>
          <div>
            <h1 className="text-2xl font-semibold text-sage-800 dark:text-sage-100">{t('chat.title')}</h1>
            <p className="text-sm font-medium text-sage-600 dark:text-sage-300">{t('chat.status')}</p>
          </div>
        </div>
        <Button variant="secondary" onClick={() => void newConversation()} disabled={busy}>{t('chat.newChat')}</Button>
      </header>
      <p className="-mt-2 text-sm text-ink-500 dark:text-sand-200">{t('chat.subtitle')}</p>

      <div role="log" tabIndex={0} aria-live="polite" aria-label={t('chat.title')} className="flex-1 space-y-3 overflow-y-auto rounded-3xl bg-white p-4 ring-1 ring-sand-200 dark:bg-ink-900 dark:ring-ink-700">
        {messages.length === 0 && (
          <>
            <Bubble role="assistant" content={heavy ? t('chat.heavyOpener', { name: me?.profile?.displayName ?? '' }) : t('chat.empty')} label={t('chat.companion')} />
            <QuickChips />
          </>
        )}
        {messages.map((m) => (
          <div key={m.id}>
            <Bubble role={m.role} content={m.content || (m.pending ? t('chat.thinking') : '')} label={m.role === 'user' ? t('chat.you') : t('chat.companion')} muted={m.pending && !m.content} />
            {notices.filter((n) => n.afterId === m.id).map((n, i) => (
              <NoticeCard key={i} n={n} busy={busy} onRetry={n.fallback && m.id === messages.at(-1)?.id ? () => void retry(m.id) : undefined} />
            ))}
            {musicCards.filter((c) => c.afterId === m.id).map((c) => <MusicCard key={c.afterId} mood={c.mood} />)}
          </div>
        ))}
        <div ref={bottom} />
      </div>

      <ErrorText error={error} />
      {messages.length > 0 && <QuickChips />}
      <form onSubmit={send} className="flex items-end gap-2">
        {speechSupported() && (
          <button
            type="button"
            onClick={() => (dict.listening ? dict.stop() : void dict.start())}
            aria-label={dict.listening ? t('chat.stopVoice') : t('chat.voice')}
            aria-pressed={dict.listening}
            className={cx(
              'grid h-12 w-12 shrink-0 place-items-center rounded-full border-2 transition focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200',
              dict.listening ? 'border-rose-500 bg-rose-50 text-rose-600 dark:bg-rose-700/20' : 'border-sand-200 bg-white text-ink-500 hover:border-sage-300 dark:border-ink-700 dark:bg-ink-900',
            )}
          >
            <svg aria-hidden width="18" height="18" viewBox="0 0 24 24" fill="none"><rect x="9" y="2" width="6" height="12" rx="3" stroke="currentColor" strokeWidth="1.8" /><path d="M5 11a7 7 0 0014 0M12 18v3" stroke="currentColor" strokeWidth="1.8" /></svg>
          </button>
        )}
        <label htmlFor="chat-input" className="sr-only">{t('chat.placeholder')}</label>
        <textarea
          id="chat-input"
          rows={1}
          value={dict.listening && dict.interim ? `${text}${text ? ' ' : ''}${dict.interim}` : text}
          maxLength={4000}
          onChange={(e) => setText(e.target.value)}
          onKeyDown={(e) => { if (e.key === 'Enter' && !e.shiftKey) { e.preventDefault(); void send(e); } }}
          placeholder={t('chat.placeholder')}
          className="min-h-12 flex-1 resize-none rounded-3xl border border-sand-300 bg-white px-4 py-3 text-base focus:border-sage-500 focus:outline-none focus:ring-4 focus:ring-sage-100 dark:border-ink-700 dark:bg-ink-900"
        />
        <button
          type="submit" disabled={busy || !text.trim()} aria-label={t('chat.sendAria')}
          className="grid h-12 w-12 shrink-0 place-items-center rounded-full bg-sage-600 text-white transition hover:bg-sage-700 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-300 disabled:opacity-50"
        >
          <svg aria-hidden width="18" height="18" viewBox="0 0 24 24"><path d="M4 12l16-8-6 8 6 8-16-8z" fill="currentColor" /></svg>
        </button>
      </form>
      {dict.error === 'mic' && <p role="alert" className="text-sm text-rose-600">{t('journal.micBlocked')}</p>}
    </div>
  );
}

/** One-tap ways to feel a little better, under the companion's message. */
function QuickChips() {
  const { t } = useTranslation();
  const chip = 'inline-flex min-h-10 items-center rounded-full border-2 px-4 text-sm font-medium transition focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200';
  return (
    <div className="flex flex-wrap gap-2">
      <Link to="/app/games?play=breathsync" className={cx(chip, 'border-sage-600 bg-white text-sage-700 hover:bg-sage-50 dark:bg-ink-900 dark:text-sage-200')}>{t('chat.chips.breath')}</Link>
      <Link to="/app/safebox" className={cx(chip, 'border-sand-200 bg-white hover:border-sage-300 dark:border-ink-700 dark:bg-ink-900')}>{t('chat.chips.safebox')}</Link>
      <Link to="/app/support" className={cx(chip, 'border-sand-200 bg-white hover:border-sage-300 dark:border-ink-700 dark:bg-ink-900')}>{t('chat.chips.helpline')}</Link>
    </div>
  );
}

/** "🌊 Anxious · a mix for you  ▶ Play" — starts the mood mix in the mini-player without leaving the chat. */
function MusicCard({ mood }: { mood: Mood }) {
  const { t } = useTranslation();
  const player = usePlayer();
  const navigate = useNavigate();
  const [busy, setBusy] = useState(false);
  const [err, setErr] = useState<unknown>(null);
  const start = async () => {
    setBusy(true);
    setErr(null);
    try {
      const mix = await call(api.GET('/music/mix', { params: { query: { mood } } }));
      if (mix.support) navigate(`/app/support?event=${mix.support.supportEventId}`);
      else player.play(mix.tracks, { mood, fallback: mix.source === 'fallback' });
    } catch (e) {
      setErr(e);
    } finally {
      setBusy(false);
    }
  };
  return (
    <div className="my-2 ml-0 flex max-w-sm items-center gap-3 rounded-2xl bg-sage-50 p-3 ring-1 ring-sage-100 dark:bg-sage-900/60 dark:ring-sage-800">
      <span aria-hidden className="text-2xl">{MOOD_EMOJI[mood]}</span>
      <span className="flex-1 text-sm font-medium">🎵 {t('music.chatCard.title', { mood: t(`music.moods.${mood}`) })}</span>
      <button onClick={() => void start()} disabled={busy} className="min-h-11 rounded-full bg-sage-600 px-4 text-sm font-medium text-white hover:bg-sage-700 disabled:opacity-50">▶ {t('music.chatCard.play')}</button>
      <ErrorText error={err} />
    </div>
  );
}

function Bubble({ role, content, label, muted }: { role: string; content: string; label: string; muted?: boolean }) {
  const mine = role === 'user';
  return (
    <div className={`flex ${mine ? 'justify-end' : 'justify-start'}`}>
      <div className={`max-w-[85%] whitespace-pre-wrap rounded-3xl px-4 py-3 ${mine ? 'rounded-br-md bg-sage-600 text-white' : 'rounded-bl-md bg-sand-100 text-ink-900 dark:bg-ink-950 dark:text-sand-100'} ${muted ? 'italic opacity-70' : ''}`}>
        <span className="sr-only">{label}: </span>
        {content}
      </div>
    </div>
  );
}

function NoticeCard({ n, onRetry, busy }: { n: Notice; onRetry?: () => void; busy?: boolean }) {
  const { t } = useTranslation();
  return (
    <div className="my-3 space-y-3">
      {n.fallback && (
        <div className="flex flex-wrap items-center gap-3">
          <p className="text-sm text-ink-500">{t('chat.fallbackNote')}</p>
          {onRetry && <Button variant="secondary" disabled={busy} onClick={onRetry}>{t('chat.tryAgain')}</Button>}
        </div>
      )}
      {n.safeboxKind !== undefined && !n.crisis && (
        <Card className="bg-sage-50 dark:bg-sage-900">
          <h3 className="font-semibold">🔒 {t('chat.safeboxTitle')}</h3>
          <p className="mt-1">{n.safeboxKind ? t('chat.safeboxBody', { kind: t(`chat.kinds.${n.safeboxKind}`) }) : t('chat.safeboxEmpty')}</p>
        </Card>
      )}
      {(n.crisis || (n.fallback && n.distress)) && n.support && (
        <div role="alert" className="space-y-3 rounded-3xl bg-rose-50 p-5 ring-1 ring-rose-100 dark:bg-rose-700/20 dark:ring-rose-700/40">
          <h3 className="font-semibold text-rose-700 dark:text-rose-100">{t('chat.supportTitle')}</h3>
          <div className="flex flex-wrap gap-2">
            {n.support.emergencyContacts[0] && (
              <a href={`tel:${n.support.emergencyContacts[0].phone.replace(/[^+\d]/g, '')}`} className="inline-flex min-h-12 items-center rounded-2xl bg-sage-600 px-4 font-medium text-white hover:bg-sage-700">
                📞 {t('emergency.callTrusted', { name: n.support.emergencyContacts[0].name })}
              </a>
            )}
            {n.support.emergencyNumber && (
              <a href={`tel:${n.support.emergencyNumber}`} className="inline-flex min-h-12 items-center rounded-2xl bg-rose-600 px-4 font-medium text-white hover:bg-rose-700">
                {t('emergency.callEmergency', { number: n.support.emergencyNumber })}
              </a>
            )}
            <Link to={n.eventId ? `/app/support?event=${n.eventId}` : '/app/support'} className="inline-flex min-h-12 items-center rounded-2xl bg-white px-4 font-medium text-rose-700 ring-1 ring-rose-200 hover:bg-rose-50 dark:bg-ink-900 dark:text-rose-100">
              {t('chat.openSupport')}
            </Link>
          </div>
          <ul className="text-sm text-ink-700 dark:text-sand-200">
            {n.support.helplines.slice(0, 3).map((h) => <li key={h.id}>{h.name}: <a className="font-mono underline" href={`tel:${h.phone.replace(/[^+\d]/g, '')}`}>{h.phone}</a></li>)}
          </ul>
          {n.crisis && <Disclaimer />}
        </div>
      )}
    </div>
  );
}
