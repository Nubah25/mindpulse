/**
 * The prescription photo, zoomable and pannable (buttons, drag, keyboard: + − 0 and the arrow keys). When the
 * patient picks a field, it moves to the part of the photo that line was read from. Links are short-lived and
 * never stored; the server sends the photo with Cache-Control: private, no-store.
 */
import { useEffect, useRef, useState, type KeyboardEvent, type PointerEvent as RPointerEvent } from 'react';
import { useQuery } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';
import { api, call } from '../../../api/client';
import { Button, cx } from '../../../components/ui';

export interface Region { page: number; x: number; y: number; w: number; h: number }

export function PhotoViewer({ scanId, pages, focus, className }: { scanId: string; pages: number; focus?: Region | null; className?: string }) {
  const { t } = useTranslation();
  const [page, setPage] = useState(1);
  const [view, setView] = useState({ s: 1, x: 0, y: 0 }); // scale; shift in % of the picture
  const drag = useRef<{ px: number; py: number; x: number; y: number } | null>(null);
  const box = useRef<HTMLDivElement>(null);
  const link = useQuery({
    queryKey: ['medicine', 'scan-photo', scanId, page],
    queryFn: () => call(api.GET('/medicine/prescription-scans/{id}/image-url', { params: { path: { id: scanId }, query: { page } } })),
    staleTime: 8 * 60_000, // the link lasts 10 minutes
    gcTime: 9 * 60_000,
    retry: false,
  });

  useEffect(() => {
    if (!focus) return;
    setPage(focus.page);
    const s = Math.min(3, Math.max(1, 0.7 / Math.max(focus.w, focus.h)));
    setView({ s, x: -s * (focus.x + focus.w / 2 - 0.5) * 100, y: -s * (focus.y + focus.h / 2 - 0.5) * 100 });
  }, [focus]);

  const zoom = (f: number) => setView((v) => ({ ...v, s: Math.min(5, Math.max(1, v.s * f)) }));
  const key = (e: KeyboardEvent) => {
    const step = 8;
    const moves: Record<string, () => void> = {
      '+': () => zoom(1.25), '=': () => zoom(1.25), '-': () => zoom(0.8), '0': () => setView({ s: 1, x: 0, y: 0 }),
      ArrowLeft: () => setView((v) => ({ ...v, x: v.x + step })), ArrowRight: () => setView((v) => ({ ...v, x: v.x - step })),
      ArrowUp: () => setView((v) => ({ ...v, y: v.y + step })), ArrowDown: () => setView((v) => ({ ...v, y: v.y - step })),
    };
    if (moves[e.key]) { e.preventDefault(); moves[e.key](); }
  };
  const down = (e: RPointerEvent) => { (e.target as Element).setPointerCapture?.(e.pointerId); drag.current = { px: e.clientX, py: e.clientY, x: view.x, y: view.y }; };
  const move = (e: RPointerEvent) => {
    const d = drag.current;
    if (!d || !box.current) return;
    const r = box.current.getBoundingClientRect();
    setView((v) => ({ ...v, x: d.x + ((e.clientX - d.px) / r.width) * 100, y: d.y + ((e.clientY - d.py) / r.height) * 100 }));
  };

  const isPdf = link.data?.mimeType === 'application/pdf';
  const shown = focus && focus.page === page ? focus : null;
  return (
    <div className={cx('space-y-2', className)}>
      <div
        ref={box} tabIndex={0} role="group" aria-roledescription={t('rx.photoViewer')} aria-label={t('rx.photoLabel', { n: page, total: pages })}
        onKeyDown={key} onPointerDown={isPdf ? undefined : down} onPointerMove={move} onPointerUp={() => (drag.current = null)}
        className="relative h-[50vh] touch-none overflow-hidden rounded-2xl bg-ink-900/5 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-300 dark:bg-black/30"
      >
        {link.error ? (
          <p className="grid h-full place-items-center p-4 text-center text-sm text-ink-500">{t('rx.photoGone')}</p>
        ) : !link.data ? (
          <p role="status" className="grid h-full place-items-center text-sm text-ink-500">{t('common.loading')}</p>
        ) : isPdf ? (
          <iframe title={t('rx.photoLabel', { n: page, total: pages })} src={link.data.url} className="h-full w-full" />
        ) : (
          <div className="absolute inset-0 grid place-items-center">
            <div className="relative max-h-full max-w-full transition-transform duration-200" style={{ transform: `translate(${view.x}%, ${view.y}%) scale(${view.s})` }}>
              <img src={link.data.url} alt={t('rx.photoAlt')} draggable={false} referrerPolicy="no-referrer" className="block max-h-[50vh] max-w-full select-none" />
              {shown && (
                <span
                  aria-hidden className="pointer-events-none absolute rounded border-2 border-amber-400 bg-amber-300/20"
                  style={{ left: `${shown.x * 100}%`, top: `${shown.y * 100}%`, width: `${shown.w * 100}%`, height: `${shown.h * 100}%` }}
                />
              )}
            </div>
          </div>
        )}
      </div>
      <div className="flex flex-wrap items-center gap-2">
        {!isPdf && (
          <>
            <Button type="button" variant="secondary" className="!min-h-11 !px-4" onClick={() => zoom(1.25)} aria-label={t('rx.zoomIn')}>＋</Button>
            <Button type="button" variant="secondary" className="!min-h-11 !px-4" onClick={() => zoom(0.8)} aria-label={t('rx.zoomOut')}>−</Button>
            <Button type="button" variant="ghost" className="!min-h-11" onClick={() => setView({ s: 1, x: 0, y: 0 })}>{t('rx.zoomReset')}</Button>
          </>
        )}
        {pages > 1 && (
          <div role="tablist" aria-label={t('rx.pages')} className="ml-auto flex gap-1">
            {Array.from({ length: pages }, (_, i) => (
              <button
                key={i} type="button" role="tab" aria-selected={page === i + 1} onClick={() => { setPage(i + 1); setView({ s: 1, x: 0, y: 0 }); }}
                className={cx('min-h-11 min-w-11 rounded-xl px-3 text-sm font-medium', page === i + 1 ? 'bg-sage-600 text-white' : 'bg-sage-50 dark:bg-ink-900')}
              >
                {t('rx.pageShort', { n: i + 1 })}
              </button>
            ))}
          </div>
        )}
      </div>
      <p className="text-xs text-ink-500">{t('rx.photoKeys')}</p>
    </div>
  );
}
