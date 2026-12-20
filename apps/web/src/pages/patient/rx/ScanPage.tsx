/**
 * Scan a prescription: consent (once), choose or drop up to 3 pages, turn / crop them, then send. The reading
 * happens on the server; the patient lands on the prescription page, which shows "Reading…" and then the review.
 */
import { useEffect, useRef, useState, type DragEvent, type PointerEvent as RPointerEvent } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';
import { ApiError, api, authFetch, call, type Schemas } from '../../../api/client';
import { Button, Card, ErrorText, cx } from '../../../components/ui';
import { FULL, MAX_PAGES, PrepError, prepareUpload, readPage, render, type Crop, type Page } from './imagePrep';

/** Set at sign-up ("Scan my prescription after signing up"); the dashboard opens the scan once and clears it. */
export const SCAN_AFTER_SIGNUP = 'mp.scanAfterSignup';

export const scanKeys = { all: ['medicine'] as const, settings: ['medicine', 'settings'] as const, scans: ['medicine', 'scans'] as const };

export async function uploadScan(files: File[], clientScanId: string): Promise<Schemas['PrescriptionScan']> {
  const fd = new FormData();
  fd.append('clientScanId', clientScanId);
  for (const f of files) fd.append('images', f, f.name);
  const res = await authFetch('/medicine/prescription-scans', { method: 'POST', body: fd });
  const b = await res.json().catch(() => ({}));
  if (!res.ok) throw new ApiError(res.status, b?.error?.code ?? 'error', b?.error?.message ?? '');
  return b;
}

/** A server or device error in the patient's language (codes we know), else the server's own words. */
export function useRxError() {
  const { t, i18n } = useTranslation();
  return (e: unknown): string | null => {
    if (!e) return null;
    const code = e instanceof PrepError || e instanceof ApiError ? e.code : '';
    if (code && i18n.exists(`rx.err.${code}`)) return t(`rx.err.${code}`);
    return e instanceof Error && e.message ? e.message : t('common.error');
  };
}

export function ScanPage() {
  const { t } = useTranslation();
  const settings = useQuery({ queryKey: scanKeys.settings, queryFn: () => call(api.GET('/me/medicine-settings')) });
  if (!settings.data) return <div className="mx-auto max-w-2xl"><ErrorText error={settings.error} />{!settings.error && <p role="status" className="text-ink-500">{t('common.loading')}</p>}</div>;
  return settings.data.scanConsentAt ? <Capture /> : <Consent />;
}

/** Shown once, before the first scan (English and Bangla from the i18n files). */
function Consent() {
  const { t } = useTranslation();
  const qc = useQueryClient();
  const agree = useMutation({
    mutationFn: () => call(api.PUT('/me/medicine-settings', { body: { scanConsent: true } })),
    onSuccess: (s) => qc.setQueryData(scanKeys.settings, s),
  });
  return (
    <div className="mx-auto max-w-xl space-y-5">
      <h1 className="text-2xl font-semibold text-sage-800 dark:text-sage-100">{t('rx.consentTitle')}</h1>
      <Card className="space-y-4">
        <p className="text-lg leading-relaxed">{t('rx.consentBody')}</p>
        <ErrorText error={agree.error} />
        <div className="grid gap-2 sm:grid-cols-2">
          <Button onClick={() => agree.mutate()} disabled={agree.isPending}>{t('rx.agree')}</Button>
          <Link to="/app/medicine?add=manual" className="inline-flex min-h-12 items-center justify-center rounded-2xl bg-sage-100 px-5 font-medium text-sage-900 hover:bg-sage-200 dark:bg-sage-900 dark:text-sage-100">
            {t('rx.enterManually')}
          </Link>
        </div>
      </Card>
    </div>
  );
}

function Capture() {
  const { t } = useTranslation();
  const nav = useNavigate();
  const qc = useQueryClient();
  const errText = useRxError();
  const [pages, setPages] = useState<Page[]>([]);
  const [prepError, setPrepError] = useState<unknown>(null);
  const [cropping, setCropping] = useState<Page | null>(null);
  const [over, setOver] = useState(false);
  const clientScanId = useRef(crypto.randomUUID()); // the same id on a retry: never two scans for one upload
  const input = useRef<HTMLInputElement>(null);

  const add = async (files: FileList | File[]) => {
    setPrepError(null);
    const list = [...files].slice(0, MAX_PAGES - pages.length);
    if (files.length > list.length) setPrepError(new PrepError('too_many'));
    for (const f of list) {
      try {
        const p = await readPage(f);
        setPages((x) => (x.length < MAX_PAGES ? [...x, p] : x));
      } catch (e) {
        setPrepError(e);
      }
    }
  };
  const update = (id: string, p: Partial<Page>) => setPages((x) => x.map((q) => (q.id === id ? { ...q, ...p } : q)));

  const send = useMutation({
    mutationFn: async () => uploadScan(await prepareUpload(pages), clientScanId.current),
    onSuccess: (scan) => {
      void qc.invalidateQueries({ queryKey: scanKeys.scans });
      nav(`/app/medicine/prescriptions/${scan.id}`, { replace: true });
    },
  });

  const drop = (e: DragEvent) => { e.preventDefault(); setOver(false); void add(e.dataTransfer.files); };

  return (
    <div className="mx-auto max-w-2xl space-y-5">
      <header>
        <Link to="/app/medicine" className="text-sm text-sage-700 hover:underline dark:text-sage-200">← {t('medicine.title')}</Link>
        <h1 className="mt-1 text-2xl font-semibold text-sage-800 dark:text-sage-100">{t('rx.scanTitle')}</h1>
      </header>

      <ul className="grid gap-1 rounded-2xl bg-sand-100 px-4 py-3 text-sm dark:bg-ink-900" aria-label={t('rx.tipsLabel')}>
        <li>📄 {t('rx.tipFlat')}</li>
        <li>💡 {t('rx.tipLight')}</li>
        <li>🔲 {t('rx.tipWhole')}</li>
      </ul>

      {pages.length < MAX_PAGES && (
        <div
          onDragOver={(e) => { e.preventDefault(); setOver(true); }} onDragLeave={() => setOver(false)} onDrop={drop}
          className={cx('grid place-items-center gap-3 rounded-3xl border-2 border-dashed p-8 text-center', over ? 'border-sage-500 bg-sage-50 dark:bg-sage-900' : 'border-sand-300 dark:border-ink-700')}
        >
          <p className="text-ink-500 dark:text-sand-200">{pages.length ? t('rx.addPage', { n: pages.length + 1, max: MAX_PAGES }) : t('rx.dropHere')}</p>
          <Button onClick={() => input.current?.click()}>{t('rx.choose')}</Button>
          <input
            ref={input} type="file" hidden multiple accept="image/jpeg,image/png,image/heic,image/heif,application/pdf" capture={undefined}
            onChange={(e) => { if (e.target.files) void add(e.target.files); e.target.value = ''; }}
          />
          <p className="text-xs text-ink-500">{t('rx.fileRules')}</p>
        </div>
      )}
      {prepError ? <p role="alert" className="rounded-xl bg-rose-50 px-4 py-3 text-sm text-rose-700 dark:bg-rose-700/20 dark:text-rose-100">{errText(prepError)}</p> : null}

      <ol className="space-y-3">
        {pages.map((p, i) => (
          <li key={p.id}>
            <Card className="space-y-3 !p-4">
              <div className="flex items-start gap-3">
                <Thumb page={p} />
                <div className="flex-1 space-y-1">
                  <p className="font-semibold">{t('rx.page', { n: i + 1 })}{p.kind === 'pdf' && ' · PDF'}</p>
                  {p.issues.map((iss) => (
                    <p key={iss} role="note" className="text-sm"><span aria-hidden>⚠️ </span>{t(`rx.issue.${iss}`)}</p>
                  ))}
                </div>
              </div>
              <div className="flex flex-wrap gap-2">
                {p.kind === 'image' && (
                  <>
                    <Button variant="secondary" onClick={() => update(p.id, { rotation: (((p.rotation + 270) % 360) as Page['rotation']), crop: FULL })} aria-label={t('rx.rotateLeft', { n: i + 1 })}>↺</Button>
                    <Button variant="secondary" onClick={() => update(p.id, { rotation: (((p.rotation + 90) % 360) as Page['rotation']), crop: FULL })} aria-label={t('rx.rotateRight', { n: i + 1 })}>↻</Button>
                    <Button variant="secondary" onClick={() => setCropping(p)}>{t('rx.crop')}</Button>
                  </>
                )}
                {p.issues.length > 0 && <Button variant="ghost" onClick={() => { setPages((x) => x.filter((q) => q.id !== p.id)); input.current?.click(); }}>{t('rx.retake')}</Button>}
                <Button variant="ghost" className="!text-rose-600 dark:!text-rose-100" onClick={() => setPages((x) => x.filter((q) => q.id !== p.id))}>{t('rx.removePage')}</Button>
              </div>
            </Card>
          </li>
        ))}
      </ol>

      {send.error ? <p role="alert" className="rounded-xl bg-rose-50 px-4 py-3 text-sm text-rose-700 dark:bg-rose-700/20 dark:text-rose-100">{errText(send.error)}</p> : null}
      {pages.length > 0 && (
        <Button block onClick={() => send.mutate()} disabled={send.isPending}>{send.isPending ? t('rx.sending') : t('rx.send')}</Button>
      )}
      <p className="text-center text-sm"><Link to="/app/medicine?add=manual" className="text-sage-700 underline dark:text-sage-200">{t('rx.enterManually')}</Link></p>

      {cropping && <CropDialog page={cropping} onClose={() => setCropping(null)} onDone={(crop) => { update(cropping.id, { crop }); setCropping(null); }} />}
    </div>
  );
}

function Thumb({ page }: { page: Page }) {
  const { t } = useTranslation();
  const ref = useRef<HTMLDivElement>(null);
  useEffect(() => {
    if (page.kind !== 'image' || !ref.current) return;
    const c = render(page, 240);
    c.className = 'max-h-28 max-w-28 rounded-xl object-contain';
    c.setAttribute('role', 'img');
    c.setAttribute('aria-label', t('rx.preview'));
    ref.current.replaceChildren(c);
  }, [page, t]);
  return page.kind === 'pdf'
    ? <span aria-hidden className="grid h-24 w-20 place-items-center rounded-xl bg-sand-100 text-3xl dark:bg-ink-900">📄</span>
    : <div ref={ref} className="grid h-28 w-28 place-items-center" />;
}

/** Drag a box over the picture to keep just that part. Reset keeps the whole picture. */
function CropDialog({ page, onClose, onDone }: { page: Page; onClose(): void; onDone(c: Crop): void }) {
  const { t } = useTranslation();
  const dlg = useRef<HTMLDialogElement>(null);
  const box = useRef<HTMLDivElement>(null);
  const [crop, setCrop] = useState<Crop>(page.crop);
  const [drag, setDrag] = useState<{ x: number; y: number } | null>(null);
  useEffect(() => { dlg.current?.showModal(); }, []);
  useEffect(() => {
    if (!box.current) return;
    const c = render({ ...page, crop: FULL }, 900);
    c.className = 'block max-h-[60vh] max-w-full select-none';
    c.setAttribute('aria-hidden', 'true');
    box.current.querySelector('canvas')?.remove();
    box.current.prepend(c);
  }, [page]);
  const at = (e: RPointerEvent) => {
    const r = box.current!.getBoundingClientRect();
    return { x: Math.min(1, Math.max(0, (e.clientX - r.left) / r.width)), y: Math.min(1, Math.max(0, (e.clientY - r.top) / r.height)) };
  };
  return (
    <dialog ref={dlg} onClose={onClose} aria-labelledby="crop-title" className="w-[min(48rem,calc(100vw-2rem))] rounded-3xl bg-white p-0 text-ink-900 backdrop:bg-ink-900/40 dark:bg-ink-900 dark:text-sand-50">
      <div className="space-y-4 p-6">
        <h2 id="crop-title" className="text-xl font-semibold">{t('rx.crop')}</h2>
        <p className="text-sm text-ink-500 dark:text-sand-200">{t('rx.cropHint')}</p>
        <div
          ref={box} className="relative mx-auto w-fit touch-none"
          onPointerDown={(e) => { (e.target as Element).setPointerCapture?.(e.pointerId); const p = at(e); setDrag(p); setCrop({ x: p.x, y: p.y, w: 0, h: 0 }); }}
          onPointerMove={(e) => { if (!drag) return; const p = at(e); setCrop({ x: Math.min(drag.x, p.x), y: Math.min(drag.y, p.y), w: Math.abs(p.x - drag.x), h: Math.abs(p.y - drag.y) }); }}
          onPointerUp={() => { setDrag(null); setCrop((c) => (c.w < 0.05 || c.h < 0.05 ? FULL : c)); }}
        >
          <div
            aria-hidden className="pointer-events-none absolute border-2 border-white shadow-[0_0_0_9999px_rgba(0,0,0,0.45)]"
            style={{ left: `${crop.x * 100}%`, top: `${crop.y * 100}%`, width: `${crop.w * 100}%`, height: `${crop.h * 100}%` }}
          />
        </div>
        <div className="flex flex-wrap justify-end gap-2">
          <Button variant="ghost" onClick={() => setCrop(FULL)}>{t('rx.cropReset')}</Button>
          <Button variant="ghost" onClick={() => dlg.current?.close()}>{t('common.cancel')}</Button>
          <Button onClick={() => onDone(crop.w && crop.h ? crop : FULL)}>{t('rx.cropDone')}</Button>
        </div>
      </div>
    </dialog>
  );
}
