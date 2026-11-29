import { useEffect, useRef, useState, type FormEvent } from 'react';
import { Link } from 'react-router-dom';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';
import { api, authFetch, call, readSse, type Schemas } from '../../api/client';
import { Button, Card, Disclaimer, ErrorText } from '../../components/ui';

type Msg = Schemas['ChatMessage'] & { pending?: boolean };
type Support = Schemas['EmergencySupport'];

interface Notice {
  afterId: string;
  crisis: boolean;
  fallback: boolean;
  safeboxKind: string | null | undefined; // undefined = no suggestion
  support: Support | null;
  eventId: string | null;
}

export function Chat() {
  const { t } = useTranslation();
  const qc = useQueryClient();
  const [convId, setConvId] = useState<string | null>(null);
  const [messages, setMessages] = useState<Msg[]>([]);
  const [notices, setNotices] = useState<Notice[]>([]);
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

  const send = async (e: FormEvent) => {
    e.preventDefault();
    const content = text.trim();
    if (!content || busy) return;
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
      let meta: { userMessage: Msg; riskLevel: string; supportEvent: Schemas['SupportEvent'] | null; safeboxSuggestion: { kind: string | null } | null; support: Support | null } | null = null;
      await readSse(res, (event, data) => {
        const d = data as Record<string, unknown>;
        if (event === 'meta') {
          meta = d as never;
          setMessages((m) => m.map((x) => (x.id === tempUser.id ? (d.userMessage as Msg) : x)));
        } else if (event === 'delta') {
          setMessages((m) => m.map((x) => (x.id === tempBot.id ? { ...x, content: x.content + (d.text as string) } : x)));
        } else if (event === 'reset') {
          setMessages((m) => m.map((x) => (x.id === tempBot.id ? { ...x, content: d.text as string } : x)));
        } else if (event === 'done') {
          const reply = d.assistantMessage as Msg;
          setMessages((m) => m.map((x) => (x.id === tempBot.id ? reply : x)));
          const mm = meta!;
          const crisis = mm.riskLevel === 'crisis';
          if (crisis || d.fallback || mm.safeboxSuggestion) {
            setNotices((n) => [...n, {
              afterId: reply.id,
              crisis,
              fallback: !!d.fallback,
              safeboxKind: mm.safeboxSuggestion ? mm.safeboxSuggestion.kind : undefined,
              support: (d.support as Support | null) ?? mm.support,
              eventId: mm.supportEvent?.id ?? null,
            }]);
          }
          if (mm.supportEvent) void qc.invalidateQueries({ queryKey: ['support'] });
        }
      });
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
      <header className="flex flex-wrap items-start justify-between gap-3">
        <div>
          <h1 className="text-3xl font-semibold text-sage-800 dark:text-sage-100">{t('chat.title')}</h1>
          <p className="text-ink-500">{t('chat.subtitle')}</p>
        </div>
        <Button variant="secondary" onClick={() => void newConversation()} disabled={busy}>{t('chat.newChat')}</Button>
      </header>

      <div role="log" aria-live="polite" aria-label={t('chat.title')} className="flex-1 space-y-3 overflow-y-auto rounded-3xl bg-white p-4 ring-1 ring-sand-200 dark:bg-ink-900 dark:ring-ink-700">
        {messages.length === 0 && <Bubble role="assistant" content={t('chat.empty')} label={t('chat.companion')} />}
        {messages.map((m) => (
          <div key={m.id}>
            <Bubble role={m.role} content={m.content || (m.pending ? t('chat.thinking') : '')} label={m.role === 'user' ? t('chat.you') : t('chat.companion')} muted={m.pending && !m.content} />
            {notices.filter((n) => n.afterId === m.id).map((n, i) => <NoticeCard key={i} n={n} />)}
          </div>
        ))}
        <div ref={bottom} />
      </div>

      <ErrorText error={error} />
      <form onSubmit={send} className="flex gap-2">
        <label htmlFor="chat-input" className="sr-only">{t('chat.placeholder')}</label>
        <textarea
          id="chat-input"
          rows={2}
          value={text}
          maxLength={4000}
          onChange={(e) => setText(e.target.value)}
          onKeyDown={(e) => { if (e.key === 'Enter' && !e.shiftKey) { e.preventDefault(); void send(e); } }}
          placeholder={t('chat.placeholder')}
          className="min-h-12 flex-1 resize-none rounded-2xl border border-sand-300 bg-white px-4 py-3 text-base focus:border-sage-500 focus:outline-none focus:ring-4 focus:ring-sage-100 dark:border-ink-700 dark:bg-ink-900"
        />
        <Button type="submit" disabled={busy || !text.trim()}>{t('chat.send')}</Button>
      </form>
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

function NoticeCard({ n }: { n: Notice }) {
  const { t } = useTranslation();
  return (
    <div className="my-3 space-y-3">
      {n.fallback && <p className="text-sm text-ink-500">{t('chat.fallbackNote')}</p>}
      {n.safeboxKind !== undefined && !n.crisis && (
        <Card className="bg-sage-50 dark:bg-sage-900">
          <h3 className="font-semibold">🔒 {t('chat.safeboxTitle')}</h3>
          <p className="mt-1">{n.safeboxKind ? t('chat.safeboxBody', { kind: t(`chat.kinds.${n.safeboxKind}`) }) : t('chat.safeboxEmpty')}</p>
        </Card>
      )}
      {(n.crisis || n.fallback) && n.support && (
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
