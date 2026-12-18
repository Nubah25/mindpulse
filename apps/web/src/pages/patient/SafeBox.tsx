import { useEffect, useRef, useState, type FormEvent } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';
import { api, call } from '../../api/client';
import { useAuth } from '../../auth/AuthContext';
import { Button, Card, ErrorText, Field, Input, cx } from '../../components/ui';
import { deleteItem, isSafeboxLink, listItems, putItem, safeboxLink, safeboxSupported, type SafeboxItem, type SafeboxKind } from '../../lib/safebox';
import { mmss } from '../../lib/speech';

const KINDS: SafeboxKind[] = ['photo', 'voice', 'playlist', 'note'];
const MAX_FILE = 15 * 1024 * 1024;
/** Calm gradients for photo tiles while the image loads, and for tiles without one. */
const TILE_BG = ['from-sage-200 to-sage-600', 'from-sand-200 to-sage-400', 'from-rose-100 to-rose-500'];

export function SafeBox() {
  const { t } = useTranslation();
  const { me } = useAuth();
  const qc = useQueryClient();
  const userId = me?.id ?? 'anon';
  const [tab, setTab] = useState<SafeboxKind>('photo');
  const [adding, setAdding] = useState(false);

  const items = useQuery({ queryKey: ['safebox', 'local', userId], queryFn: () => listItems(userId), enabled: safeboxSupported(), networkMode: 'always' });
  const meta = useQuery({ queryKey: ['safebox', 'meta'], queryFn: () => call(api.GET('/safebox/meta')) });

  const remove = useMutation({
    networkMode: 'always',
    mutationFn: async (item: SafeboxItem) => {
      await deleteItem(userId, item.id);
      const m = meta.data?.find((x) => x.localItemId === item.id);
      if (m) await call(api.DELETE('/safebox/meta/{id}', { params: { path: { id: m.id } } })).catch(() => undefined);
    },
    onSuccess: () => void qc.invalidateQueries({ queryKey: ['safebox'] }),
  });

  if (!safeboxSupported()) return <p className="rounded-2xl bg-sand-100 p-4 dark:bg-ink-900">{t('safebox.unavailable')}</p>;
  const shown = (items.data ?? []).filter((i) => i.kind === tab);

  return (
    <div className="mx-auto max-w-2xl space-y-5">
      <header>
        <h1 className="flex items-center gap-2 text-3xl font-semibold text-sage-800 dark:text-sage-100">{t('safebox.title')} <span aria-hidden className="text-xl">🔒</span></h1>
        <p className="mt-1 text-ink-500 dark:text-sand-200">{t('safebox.subtitle')}</p>
      </header>

      <div role="tablist" aria-label={t('safebox.title')} className="flex gap-2 overflow-x-auto pb-1">
        {KINDS.map((k) => (
          <button
            key={k} role="tab" aria-selected={tab === k} onClick={() => setTab(k)}
            className={cx(
              'min-h-10 whitespace-nowrap rounded-full px-4 text-sm font-medium transition focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200',
              tab === k ? 'bg-sage-600 text-white' : 'bg-white text-ink-700 ring-1 ring-sand-200 hover:ring-sage-300 dark:bg-ink-900 dark:text-sand-200 dark:ring-ink-700',
            )}
          >
            {t(`safebox.tabs.${k}`)}
          </button>
        ))}
      </div>

      <ErrorText error={items.error ?? remove.error} />

      {tab === 'photo' ? (
        <div className="grid grid-cols-2 gap-3 sm:grid-cols-3">
          {shown.map((it, i) => <PhotoTile key={it.id} item={it} bg={TILE_BG[i % TILE_BG.length]} onRemove={() => remove.mutate(it)} />)}
          <button
            onClick={() => setAdding(true)} aria-label={t('safebox.addTitle')}
            className="grid aspect-square place-items-center rounded-3xl border-2 border-dashed border-sage-200 bg-sage-50/50 text-4xl font-light text-sage-600 hover:bg-sage-50 dark:border-ink-700 dark:bg-ink-900"
          >+</button>
        </div>
      ) : (
        <div className="space-y-3">
          {shown.length === 0 && <p className="text-ink-500">{t('safebox.empty')}</p>}
          {shown.map((it) => <ItemRow key={it.id} item={it} onRemove={() => remove.mutate(it)} />)}
        </div>
      )}

      <Button block onClick={() => setAdding(true)}>{t('safebox.add')}</Button>
      {adding && <AddDialog userId={userId} initialKind={tab} onClose={() => setAdding(false)} onSaved={(k) => { setTab(k); setAdding(false); }} />}
    </div>
  );
}

/** A blob: URL for an item that is created and revoked by the same effect (safe under StrictMode). */
function useObjectUrl(blob?: Blob) {
  const [url, setUrl] = useState<string | null>(null);
  useEffect(() => {
    if (!blob) return setUrl(null);
    const u = URL.createObjectURL(blob);
    setUrl(u);
    return () => URL.revokeObjectURL(u);
  }, [blob]);
  return url;
}

function RemoveButton({ onRemove, className }: { onRemove(): void; className?: string }) {
  const { t } = useTranslation();
  return (
    <button
      type="button" aria-label={t('safebox.remove')}
      onClick={() => { if (window.confirm(`${t('safebox.remove')}?`)) onRemove(); }}
      className={cx('grid h-9 w-9 place-items-center rounded-full text-sm', className)}
    >✕</button>
  );
}

function PhotoTile({ item, bg, onRemove }: { item: SafeboxItem; bg: string; onRemove(): void }) {
  const url = useObjectUrl(item.blob);
  return (
    <figure className={cx('group relative aspect-square overflow-hidden rounded-3xl bg-gradient-to-br', bg)}>
      {url && <img src={url} alt={item.title} className="absolute inset-0 h-full w-full object-cover" />}
      <figcaption className="absolute inset-x-0 bottom-0 bg-gradient-to-t from-black/55 to-transparent p-3 pt-8 text-sm font-semibold text-white">{item.title}</figcaption>
      <RemoveButton onRemove={onRemove} className="absolute right-2 top-2 bg-black/35 text-white opacity-0 transition focus:opacity-100 group-hover:opacity-100" />
    </figure>
  );
}

function ItemRow({ item, onRemove }: { item: SafeboxItem; onRemove(): void }) {
  const { t } = useTranslation();
  const url = useObjectUrl(item.blob);
  const audio = useRef<HTMLAudioElement>(null);
  const [playing, setPlaying] = useState(false);
  const icon = { voice: '🎧', playlist: '🎵', note: '📝', photo: '🖼️' }[item.kind];
  const sub = item.kind === 'voice'
    ? [item.caption && `“${item.caption}”`, item.durationSec ? mmss(Math.round(item.durationSec)) : null].filter(Boolean).join(' · ')
    : item.kind === 'note' ? item.text : item.caption || item.text;

  return (
    <Card className="flex items-center gap-3 !p-4">
      <span aria-hidden className="grid h-11 w-11 shrink-0 place-items-center rounded-full bg-sage-50 text-lg dark:bg-sage-900">{icon}</span>
      <div className="min-w-0 flex-1">
        <p className="font-semibold">{item.title}</p>
        {sub && <p className={cx('text-sm text-ink-500 dark:text-sand-200', item.kind === 'note' ? 'whitespace-pre-wrap' : 'truncate')}>{sub}</p>}
      </div>
      {item.kind === 'voice' && url && (
        <>
          <audio ref={audio} src={url} onEnded={() => setPlaying(false)} onPause={() => setPlaying(false)} onPlay={() => setPlaying(true)} />
          <button
            type="button" aria-label={playing ? t('safebox.pause') : t('safebox.play')}
            onClick={() => (playing ? audio.current?.pause() : void audio.current?.play())}
            className="grid h-11 w-11 place-items-center rounded-full text-lg text-sage-700 hover:bg-sage-50 dark:text-sage-200 dark:hover:bg-ink-950"
          >{playing ? '❚❚' : '▶'}</button>
        </>
      )}
      {item.kind === 'playlist' && item.text && /^https?:\/\//.test(item.text) && (
        <a href={item.text} target="_blank" rel="noreferrer noopener" className="rounded-full px-3 py-2 text-sm font-medium text-sage-700 hover:bg-sage-50 dark:text-sage-200">{t('safebox.open')} ↗</a>
      )}
      <RemoveButton onRemove={onRemove} className="text-ink-500 hover:bg-sand-100 dark:hover:bg-ink-950" />
    </Card>
  );
}

function AddDialog({ userId, initialKind, onClose, onSaved }: { userId: string; initialKind: SafeboxKind; onClose(): void; onSaved(k: SafeboxKind): void }) {
  const { t } = useTranslation();
  const qc = useQueryClient();
  const dialog = useRef<HTMLDialogElement>(null);
  const [kind, setKind] = useState<SafeboxKind>(initialKind);
  const [title, setTitle] = useState('');
  const [caption, setCaption] = useState('');
  const [text, setText] = useState('');
  const [file, setFile] = useState<Blob | null>(null);
  const [duration, setDuration] = useState<number | undefined>();
  const [error, setError] = useState<string | null>(null);
  /** Save was pressed: from now on, say next to each field what is still missing. */
  const [tried, setTried] = useState(false);
  /** Save was pressed while recording: save as soon as the recording is ready. */
  const [saveWhenRecorded, setSaveWhenRecorded] = useState(false);
  const rec = useVoiceRecorder();

  useEffect(() => { dialog.current?.showModal(); }, []);
  useEffect(() => { if (rec.blob) { setFile(rec.blob); setDuration(rec.seconds); } }, [rec.blob, rec.seconds]);

  const link = safeboxLink(text);
  const titleProblem = title.trim() ? null : t('safebox.needTitle');
  const contentProblem =
    kind === 'photo' ? (file ? null : t('safebox.needPhoto'))
    : kind === 'voice' ? (file || rec.recording ? null : t('safebox.needVoice'))
    : kind === 'playlist' ? (isSafeboxLink(link) ? null : t('safebox.needLink'))
    : text.trim() ? null : t('safebox.needNote');

  const save = useMutation({
    networkMode: 'always',
    mutationFn: async () => {
      const id = crypto.randomUUID();
      const body = kind === 'playlist' ? link : text.trim() || undefined;
      await putItem(userId, { id, kind, title: title.trim(), caption: caption.trim() || undefined, text: body, blob: file ?? undefined, durationSec: duration, createdAt: new Date().toISOString() });
      // Only the title and kind go to the server — never the item itself. Offline is fine.
      await call(api.POST('/safebox/meta', { body: { localItemId: id, kind, title: title.trim() } })).catch(() => undefined);
    },
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: ['safebox'] });
      onSaved(kind);
    },
  });

  // Like the phone: Save can always be pressed; if something is missing, it says what next to that field.
  const submit = (e: FormEvent) => {
    e.preventDefault();
    if (save.isPending) return;
    setTried(true);
    if (titleProblem || contentProblem) return;
    if (rec.recording) {
      setSaveWhenRecorded(true);
      rec.stop();
      return;
    }
    save.mutate();
  };
  useEffect(() => {
    if (saveWhenRecorded && file && !rec.recording) {
      setSaveWhenRecorded(false);
      save.mutate();
    }
  }, [saveWhenRecorded, file, rec.recording, save]);
  const pick = (f?: File) => {
    setError(null);
    if (!f) return;
    if (f.size > MAX_FILE) return setError(t('safebox.tooBig'));
    setFile(f);
    if (kind === 'voice') {
      const a = new Audio(URL.createObjectURL(f));
      a.onloadedmetadata = () => setDuration(Number.isFinite(a.duration) ? a.duration : undefined);
    }
  };
  const show = (problem: string | null) => (tried ? problem ?? undefined : undefined);

  return (
    <dialog ref={dialog} onClose={onClose} aria-labelledby="sb-add" className="w-[min(32rem,calc(100vw-2rem))] rounded-3xl bg-white p-0 text-ink-900 backdrop:bg-ink-900/40 dark:bg-ink-900 dark:text-sand-50">
      <form onSubmit={submit} noValidate className="space-y-4 p-6">
        <h2 id="sb-add" className="text-xl font-semibold">{t('safebox.addTitle')}</h2>
        <fieldset>
          <legend className="mb-2 text-sm font-medium">{t('safebox.kind')}</legend>
          <div className="flex flex-wrap gap-2">
            {KINDS.map((k) => (
              <button
                key={k} type="button" aria-pressed={kind === k} onClick={() => { setKind(k); setFile(null); setText(''); setDuration(undefined); setError(null); }}
                className={cx('min-h-10 rounded-full border-2 px-4 text-sm font-medium', kind === k ? 'border-sage-600 bg-sage-50 text-sage-900 dark:bg-sage-900 dark:text-sage-50' : 'border-sand-200 dark:border-ink-700')}
              >{t(`safebox.kinds.${k}`)}</button>
            ))}
          </div>
        </fieldset>
        <Field label={t('safebox.itemTitle')} htmlFor="sb-title" error={show(titleProblem)}>
          <Input id="sb-title" required aria-invalid={!!show(titleProblem)} maxLength={120} value={title} onChange={(e) => setTitle(e.target.value)} placeholder={t('safebox.titlePlaceholder')} />
        </Field>

        {kind === 'photo' && (
          <Field label={t('safebox.photo')} htmlFor="sb-photo" error={show(contentProblem)}>
            <input id="sb-photo" type="file" accept="image/*" onChange={(e) => pick(e.target.files?.[0])} className="block w-full text-sm file:mr-3 file:min-h-11 file:rounded-xl file:border-0 file:bg-sage-100 file:px-4 file:font-medium file:text-sage-900" />
          </Field>
        )}
        {kind === 'voice' && (
          <div className="space-y-2">
            <p className="text-sm font-medium">{t('safebox.audio')}</p>
            <div className="flex items-center gap-3">
              <Button type="button" variant={rec.recording ? 'danger' : 'secondary'} onClick={() => (rec.recording ? rec.stop() : void rec.start())}>
                {rec.recording ? `■ ${t('safebox.stop')}` : `● ${t('safebox.record')}`}
              </Button>
              <span className="tabular-nums text-ink-500">{rec.recording || file ? mmss(Math.round(rec.recording ? rec.seconds : duration ?? 0)) : ''}</span>
            </div>
            {show(contentProblem) && <p role="alert" className="text-sm text-rose-600">{show(contentProblem)}</p>}
            <label className="block text-sm text-ink-500">
              {t('safebox.orUpload')}
              <input type="file" accept="audio/*" onChange={(e) => pick(e.target.files?.[0])} className="mt-1 block w-full text-sm file:mr-3 file:min-h-10 file:rounded-xl file:border-0 file:bg-sand-100 file:px-3" />
            </label>
            <Field label={t('safebox.caption')} htmlFor="sb-cap">
              <Input id="sb-cap" maxLength={140} value={caption} onChange={(e) => setCaption(e.target.value)} placeholder={t('safebox.captionPlaceholder')} />
            </Field>
          </div>
        )}
        {kind === 'playlist' && (
          <Field label={t('safebox.link')} htmlFor="sb-link" error={show(contentProblem)}>
            <Input id="sb-link" type="text" inputMode="url" autoComplete="off" aria-invalid={!!show(contentProblem)} value={text} onChange={(e) => setText(e.target.value)} placeholder={t('safebox.linkPlaceholder')} />
          </Field>
        )}
        {kind === 'note' && (
          <Field label={t('safebox.note')} htmlFor="sb-note" error={show(contentProblem)}>
            <textarea id="sb-note" rows={4} maxLength={2000} value={text} onChange={(e) => setText(e.target.value)} placeholder={t('safebox.notePlaceholder')}
              className="w-full rounded-xl border border-sand-300 bg-white p-3 text-base focus:border-sage-500 focus:outline-none focus:ring-4 focus:ring-sage-100 dark:border-ink-700 dark:bg-ink-950" />
          </Field>
        )}

        {(error || rec.error) && <p role="alert" className="text-sm text-rose-600">{error ?? t('journal.micBlocked')}</p>}
        <ErrorText error={save.error} />
        <div className="flex justify-end gap-2 pt-2">
          <Button type="button" variant="ghost" onClick={() => dialog.current?.close()}>{t('common.cancel')}</Button>
          <Button type="submit" disabled={save.isPending}>{save.isPending || saveWhenRecorded ? t('common.saving') : t('safebox.save')}</Button>
        </div>
      </form>
    </dialog>
  );
}

/** Record a short voice note with MediaRecorder; stays on the device. */
function useVoiceRecorder() {
  const [recording, setRecording] = useState(false);
  const [seconds, setSeconds] = useState(0);
  const [blob, setBlob] = useState<Blob | null>(null);
  const [error, setError] = useState(false);
  const mr = useRef<MediaRecorder | null>(null);
  const timer = useRef(0);

  const start = async () => {
    setError(false);
    setBlob(null);
    try {
      const stream = await navigator.mediaDevices.getUserMedia({ audio: true });
      const chunks: Blob[] = [];
      const r = new MediaRecorder(stream);
      r.ondataavailable = (e) => chunks.push(e.data);
      r.onstop = () => {
        stream.getTracks().forEach((tr) => tr.stop());
        clearInterval(timer.current);
        setBlob(new Blob(chunks, { type: r.mimeType || 'audio/webm' }));
        setRecording(false);
      };
      const began = Date.now();
      setSeconds(0);
      timer.current = window.setInterval(() => {
        const s = (Date.now() - began) / 1000;
        setSeconds(s);
        if (s >= 120) r.stop();
      }, 250);
      r.start();
      mr.current = r;
      setRecording(true);
    } catch {
      setError(true);
    }
  };
  useEffect(() => () => { if (mr.current?.state === 'recording') mr.current.stop(); clearInterval(timer.current); }, []);
  return { recording, seconds, blob, error, start, stop: () => mr.current?.stop() };
}
