import { useEffect, useRef, useState, type FormEvent } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';
import { ApiError } from '../../api/client';
import { useAuth } from '../../auth/AuthContext';
import { Button, Card, ErrorText, Field, Input, cx } from '../../components/ui';
import { isSafeboxLink, safeboxLink, type SafeboxItem, type SafeboxKind } from '../../lib/safebox';
import {
  MAX_FILE_BYTES, browserItems, deleteSafebox, listSafebox, moveBrowserItems, safeboxFile, saveSafebox, type SafeboxEntry,
} from '../../lib/safeboxApi';
import { mmss } from '../../lib/speech';

const KINDS: SafeboxKind[] = ['photo', 'voice', 'playlist', 'note'];
/** A photo is made smaller before it is sent, so a bigger one can be chosen. */
const MAX_PHOTO_PICK = 15 * 1024 * 1024;
/** Calm gradients for photo tiles while the image loads, and for tiles without one. */
const TILE_BG = ['from-sage-200 to-sage-600', 'from-sand-200 to-sage-400', 'from-rose-100 to-rose-500'];

/** One thing to show: from the server, or still only in this browser (saved before the Safe Box moved to the account). */
type Shown =
  | { where: 'server'; item: SafeboxEntry }
  | { where: 'browser'; item: SafeboxItem };

const kindOf = (s: Shown) => s.item.kind as SafeboxKind;

export function SafeBox() {
  const { t } = useTranslation();
  const { me } = useAuth();
  const qc = useQueryClient();
  const userId = me?.id ?? 'anon';
  const [tab, setTab] = useState<SafeboxKind>('photo');
  const [adding, setAdding] = useState(false);
  const [editing, setEditing] = useState<SafeboxEntry | null>(null);
  const [viewing, setViewing] = useState<SafeboxEntry | null>(null);

  // Fresh whenever the page opens, the tab comes back into view, and every 15 s while it is open: a change made on
  // the phone shows here soon after.
  const items = useQuery({ queryKey: ['safebox', 'items', userId], queryFn: listSafebox, refetchInterval: 15_000 });
  const local = useQuery({ queryKey: ['safebox', 'browser', userId], queryFn: () => browserItems(userId) });

  const move = useMutation({
    mutationFn: () => moveBrowserItems(userId, new Set((items.data ?? []).map((i) => i.id))),
    onSettled: () => void qc.invalidateQueries({ queryKey: ['safebox'] }),
  });
  const triedMove = useRef(false);
  useEffect(() => {
    if (triedMove.current || !items.data || !local.data?.length) return;
    triedMove.current = true;
    move.mutate();
  }, [items.data, local.data, move]);

  const remove = useMutation({
    mutationFn: (id: string) => deleteSafebox(id),
    onSuccess: () => void qc.invalidateQueries({ queryKey: ['safebox'] }),
  });

  const onServer = new Set((items.data ?? []).map((i) => i.id));
  const all: Shown[] = [
    ...(items.data ?? []).map((item) => ({ where: 'server' as const, item })),
    ...(local.data ?? []).filter((i) => !onServer.has(i.id)).map((item) => ({ where: 'browser' as const, item })),
  ];
  const shown = all.filter((s) => kindOf(s) === tab).sort((a, b) => b.item.createdAt.localeCompare(a.item.createdAt));
  const waiting = all.filter((s) => s.where === 'browser').length;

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

      {move.isPending && <p role="status" className="text-sm text-ink-500">{t('safebox.moving', { count: waiting })}</p>}
      {items.isError && <p role="alert" className="rounded-2xl bg-sand-100 p-4 dark:bg-ink-900">{t('safebox.loadFailed')}</p>}
      <ErrorText error={remove.error ? new Error(t('safebox.removeFailed')) : null} />

      {items.isPending ? (
        <p className="text-ink-500">{t('common.loading')}</p>
      ) : tab === 'photo' ? (
        <div className="grid grid-cols-2 gap-3 sm:grid-cols-3">
          {shown.map((s, i) => (
            <PhotoTile
              key={s.item.id} shown={s} bg={TILE_BG[i % TILE_BG.length]}
              onOpen={s.where === 'server' ? () => setViewing(s.item) : undefined}
              onEdit={s.where === 'server' ? () => setEditing(s.item) : undefined}
              onRemove={s.where === 'server' ? () => remove.mutate(s.item.id) : undefined}
              onRetry={() => move.mutate()}
            />
          ))}
          <button
            onClick={() => setAdding(true)} aria-label={t('safebox.addTitle')}
            className="grid aspect-square place-items-center rounded-3xl border-2 border-dashed border-sage-200 bg-sage-50/50 text-4xl font-light text-sage-600 hover:bg-sage-50 dark:border-ink-700 dark:bg-ink-900"
          >+</button>
        </div>
      ) : (
        <div className="space-y-3">
          {shown.length === 0 && <p className="text-ink-500">{t('safebox.empty')}</p>}
          {shown.map((s) => (
            <ItemRow
              key={s.item.id} shown={s}
              onEdit={s.where === 'server' ? () => setEditing(s.item) : undefined}
              onRemove={s.where === 'server' ? () => remove.mutate(s.item.id) : undefined}
              onRetry={() => move.mutate()}
            />
          ))}
        </div>
      )}

      <Button block onClick={() => setAdding(true)}>{t('safebox.add')}</Button>
      {adding && <ItemDialog initialKind={tab} onClose={() => setAdding(false)} onSaved={(k) => { setTab(k); setAdding(false); }} />}
      {editing && <ItemDialog editing={editing} initialKind={editing.kind} onClose={() => setEditing(null)} onSaved={() => setEditing(null)} />}
      {viewing && <PhotoViewer item={viewing} onClose={() => setViewing(null)} />}
    </div>
  );
}

/** The photo or voice note as a blob: URL, created and revoked by the same effect (safe under StrictMode). */
function useObjectUrl(blob?: Blob | null) {
  const [url, setUrl] = useState<string | null>(null);
  useEffect(() => {
    if (!blob) return setUrl(null);
    const u = URL.createObjectURL(blob);
    setUrl(u);
    return () => URL.revokeObjectURL(u);
  }, [blob]);
  return url;
}

/** The file of an item, from the server (cached) or from this browser. */
function useItemFile(s: Shown) {
  const server = s.where === 'server' && s.item.hasFile;
  const file = useQuery({
    queryKey: ['safebox', 'file', s.item.id, s.where === 'server' ? s.item.fileSize : 0],
    queryFn: () => safeboxFile(s.item.id),
    enabled: server,
    staleTime: Infinity,
  });
  return useObjectUrl(s.where === 'browser' ? s.item.blob : file.data);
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

function NotSynced({ onRetry, dark }: { onRetry(): void; dark?: boolean }) {
  const { t } = useTranslation();
  return (
    <span className={cx('flex items-center gap-2 text-xs', dark ? 'text-white' : 'text-ink-500 dark:text-sand-200')}>
      {t('safebox.notSynced')}
      <button type="button" onClick={onRetry} className="rounded-full px-2 py-1 font-semibold underline">{t('safebox.tryAgain')}</button>
    </span>
  );
}

function PhotoTile({ shown, bg, onOpen, onEdit, onRemove, onRetry }: { shown: Shown; bg: string; onOpen?(): void; onEdit?(): void; onRemove?(): void; onRetry(): void }) {
  const { t } = useTranslation();
  const url = useItemFile(shown);
  return (
    <figure className={cx('group relative aspect-square overflow-hidden rounded-3xl bg-gradient-to-br', bg)}>
      {url && <img src={url} alt={shown.item.title} className="absolute inset-0 h-full w-full object-cover" />}
      {onOpen && <button type="button" onClick={onOpen} aria-label={`${t('safebox.open')}: ${shown.item.title}`} className="absolute inset-0 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200" />}
      <figcaption className="pointer-events-none absolute inset-x-0 bottom-0 bg-gradient-to-t from-black/55 to-transparent p-3 pt-8 text-sm font-semibold text-white">
        {shown.item.title}
        {shown.where === 'browser' && <span className="pointer-events-auto mt-1 block"><NotSynced onRetry={onRetry} dark /></span>}
      </figcaption>
      <div className="absolute right-2 top-2 flex gap-1 opacity-0 transition focus-within:opacity-100 group-hover:opacity-100">
        {onEdit && <button type="button" aria-label={`${t('safebox.edit')}: ${shown.item.title}`} onClick={onEdit} className="grid h-9 w-9 place-items-center rounded-full bg-black/35 text-sm text-white">✎</button>}
        {onRemove && <RemoveButton onRemove={onRemove} className="bg-black/35 text-white" />}
      </div>
    </figure>
  );
}

function PhotoViewer({ item, onClose }: { item: SafeboxEntry; onClose(): void }) {
  const { t } = useTranslation();
  const dialog = useRef<HTMLDialogElement>(null);
  const url = useItemFile({ where: 'server', item });
  useEffect(() => { dialog.current?.showModal(); }, []);
  return (
    <dialog ref={dialog} onClose={onClose} aria-label={item.title} className="w-[min(48rem,calc(100vw-2rem))] rounded-3xl bg-white p-0 text-ink-900 backdrop:bg-ink-900/60 dark:bg-ink-900 dark:text-sand-50">
      <div className="space-y-3 p-4">
        {url ? <img src={url} alt={item.title} className="max-h-[70vh] w-full rounded-2xl object-contain" /> : <p className="p-8 text-center text-ink-500">{t('common.loading')}</p>}
        <div className="flex items-center justify-between gap-3">
          <p className="font-semibold">{item.title}</p>
          <Button variant="ghost" onClick={() => dialog.current?.close()}>{t('common.close')}</Button>
        </div>
      </div>
    </dialog>
  );
}

function ItemRow({ shown, onEdit, onRemove, onRetry }: { shown: Shown; onEdit?(): void; onRemove?(): void; onRetry(): void }) {
  const { t } = useTranslation();
  const item = shown.item;
  const url = useItemFile(shown);
  const audio = useRef<HTMLAudioElement>(null);
  const [playing, setPlaying] = useState(false);
  const icon = { voice: '🎧', playlist: '🎵', note: '📝', photo: '🖼️' }[item.kind as SafeboxKind];
  const text = item.text ?? undefined;
  const caption = item.caption ?? undefined;
  const sub = item.kind === 'voice'
    ? [caption && `“${caption}”`, item.durationSec ? mmss(Math.round(item.durationSec)) : null].filter(Boolean).join(' · ')
    : item.kind === 'note' ? text : caption || text;

  return (
    <Card className="flex items-center gap-3 !p-4">
      <span aria-hidden className="grid h-11 w-11 shrink-0 place-items-center rounded-full bg-sage-50 text-lg dark:bg-sage-900">{icon}</span>
      <div className="min-w-0 flex-1">
        <p className="font-semibold">{item.title}</p>
        {sub && <p className={cx('text-sm text-ink-500 dark:text-sand-200', item.kind === 'note' ? 'whitespace-pre-wrap' : 'truncate')}>{sub}</p>}
        {shown.where === 'browser' && <NotSynced onRetry={onRetry} />}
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
      {item.kind === 'playlist' && text && isSafeboxLink(text) && (
        <a href={text} target="_blank" rel="noreferrer noopener" className="rounded-full px-3 py-2 text-sm font-medium text-sage-700 hover:bg-sage-50 dark:text-sage-200">{t('safebox.open')} ↗</a>
      )}
      {onEdit && (
        <button type="button" aria-label={`${t('safebox.edit')}: ${item.title}`} onClick={onEdit} className="grid h-9 w-9 place-items-center rounded-full text-sm text-ink-500 hover:bg-sand-100 dark:hover:bg-ink-950">✎</button>
      )}
      {onRemove && <RemoveButton onRemove={onRemove} className="text-ink-500 hover:bg-sand-100 dark:hover:bg-ink-950" />}
    </Card>
  );
}

function saveError(t: (k: string) => string, e: unknown) {
  if (e instanceof ApiError && e.status === 413) return t('safebox.tooBig');
  if (e instanceof ApiError && e.status === 415) return t('safebox.wrongType');
  return t('safebox.couldntSave');
}

function ItemDialog({ editing, initialKind, onClose, onSaved }: { editing?: SafeboxEntry; initialKind: SafeboxKind; onClose(): void; onSaved(k: SafeboxKind): void }) {
  const { t } = useTranslation();
  const qc = useQueryClient();
  const dialog = useRef<HTMLDialogElement>(null);
  const [kind, setKind] = useState<SafeboxKind>(initialKind);
  const [title, setTitle] = useState(editing?.title ?? '');
  const [caption, setCaption] = useState(editing?.caption ?? '');
  const [text, setText] = useState(editing?.text ?? '');
  const [file, setFile] = useState<Blob | null>(null);
  const [duration, setDuration] = useState<number | undefined>(editing?.durationSec ?? undefined);
  const [error, setError] = useState<string | null>(null);
  /** Save was pressed: from now on, say next to each field what is still missing. */
  const [tried, setTried] = useState(false);
  /** Save was pressed while recording: save as soon as the recording is ready. */
  const [saveWhenRecorded, setSaveWhenRecorded] = useState(false);
  const rec = useVoiceRecorder();
  const id = useRef(editing?.id ?? crypto.randomUUID()).current;

  useEffect(() => { dialog.current?.showModal(); }, []);
  useEffect(() => { if (rec.blob) { setFile(rec.blob); setDuration(rec.seconds); } }, [rec.blob, rec.seconds]);

  const link = safeboxLink(text);
  const hasFile = !!file || !!editing?.hasFile;
  const titleProblem = title.trim() ? null : t('safebox.needTitle');
  const contentProblem =
    kind === 'photo' ? (hasFile ? null : t('safebox.needPhoto'))
    : kind === 'voice' ? (hasFile || rec.recording ? null : t('safebox.needVoice'))
    : kind === 'playlist' ? (isSafeboxLink(link) ? null : t('safebox.needLink'))
    : text.trim() ? null : t('safebox.needNote');

  // "Saved" only once the server has it; on failure everything typed stays in the form.
  const save = useMutation({
    mutationFn: () => saveSafebox(
      { id, kind, title: title.trim(), caption: caption.trim() || undefined, text: kind === 'playlist' ? link : text.trim() || undefined, durationSec: duration, ...(!editing && { createdAt: new Date().toISOString() }) },
      file,
    ),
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
    if (f.size > (kind === 'photo' ? MAX_PHOTO_PICK : MAX_FILE_BYTES)) return setError(t('safebox.tooBig'));
    setFile(f);
    if (kind === 'voice') {
      const a = new Audio(URL.createObjectURL(f));
      a.onloadedmetadata = () => setDuration(Number.isFinite(a.duration) ? a.duration : undefined);
    }
  };
  const show = (problem: string | null) => (tried ? problem ?? undefined : undefined);
  const heading = editing ? t('safebox.editTitle') : t('safebox.addTitle');

  return (
    <dialog ref={dialog} onClose={onClose} aria-labelledby="sb-add" className="w-[min(32rem,calc(100vw-2rem))] rounded-3xl bg-white p-0 text-ink-900 backdrop:bg-ink-900/40 dark:bg-ink-900 dark:text-sand-50">
      <form onSubmit={submit} noValidate className="space-y-4 p-6">
        <h2 id="sb-add" className="text-xl font-semibold">{heading}</h2>
        {!editing && (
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
        )}
        <Field label={t('safebox.itemTitle')} htmlFor="sb-title" error={show(titleProblem)}>
          <Input id="sb-title" required aria-invalid={!!show(titleProblem)} maxLength={120} value={title} onChange={(e) => setTitle(e.target.value)} placeholder={t('safebox.titlePlaceholder')} />
        </Field>

        {kind === 'photo' && !editing && (
          <Field label={t('safebox.photo')} htmlFor="sb-photo" error={show(contentProblem)}>
            <input id="sb-photo" type="file" accept="image/*" onChange={(e) => pick(e.target.files?.[0])} className="block w-full text-sm file:mr-3 file:min-h-11 file:rounded-xl file:border-0 file:bg-sage-100 file:px-4 file:font-medium file:text-sage-900" />
          </Field>
        )}
        {kind === 'voice' && (
          <div className="space-y-2">
            {!editing && (
              <>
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
              </>
            )}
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
        {save.isError && <p role="alert" className="text-sm text-rose-600">{saveError(t, save.error)}</p>}
        <div className="flex justify-end gap-2 pt-2">
          <Button type="button" variant="ghost" onClick={() => dialog.current?.close()}>{t('common.cancel')}</Button>
          <Button type="submit" disabled={save.isPending}>
            {save.isPending || saveWhenRecorded ? t('common.saving') : editing ? t('safebox.saveChanges') : t('safebox.save')}
          </Button>
        </div>
      </form>
    </dialog>
  );
}

/** Record a short voice note with MediaRecorder. */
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
        setBlob(new Blob(chunks, { type: (r.mimeType || 'audio/webm').split(';')[0] }));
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
