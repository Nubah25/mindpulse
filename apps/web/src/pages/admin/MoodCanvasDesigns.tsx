import { useMemo, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';
import { api, call, type Schemas } from '../../api/client';
import { Button, ErrorText, Field, Input } from '../../components/ui';

type Category = Schemas['MoodCanvasCategory'];
type Difficulty = Schemas['MoodCanvasDifficulty'];
type Check = Schemas['MoodCanvasSvgCheck'];

const CATEGORIES: Category[] = ['flowers', 'landscapes', 'animals', 'space', 'butterflies', 'cozy', 'ocean', 'happy', 'mandala', 'inspirational'];
const DIFFICULTIES: Difficulty[] = ['simple', 'medium', 'detailed'];
const FILLS = ['#9CD2F2', '#C0A6EE', '#F7C6D9', '#FFE07A', '#B5E36B', '#FF9F68', '#5FD4C4', '#E9D5B7'];

interface Parsed {
  viewBox: string;
  regions: { id: string; d: string }[];
  lines: string[];
  texts: { x: string; y: string; size: string; anchor: string; text: string }[];
}

/**
 * Reads a design's shapes for the preview. DOMParser never runs anything in the SVG; only path data and plain
 * text are copied out, and React draws them, so even an SVG that fails the check is safe to look at.
 */
function parseForPreview(svg: string): Parsed | null {
  const doc = new DOMParser().parseFromString(svg, 'image/svg+xml');
  const root = doc.documentElement;
  if (!root || root.nodeName.toLowerCase() !== 'svg' || doc.getElementsByTagName('parsererror').length) return null;
  const w = root.getAttribute('width'), h = root.getAttribute('height');
  const viewBox = root.getAttribute('viewBox') ?? (w && h ? `0 0 ${parseFloat(w)} ${parseFloat(h)}` : '0 0 400 400');
  const hasRegions = !!doc.querySelector('g#regions');
  const regions: Parsed['regions'] = [];
  const lines: string[] = [];
  doc.querySelectorAll('path').forEach((p, i) => {
    const d = p.getAttribute('d') ?? '';
    const inLines = !!p.closest('g#lines');
    const isRegion = !inLines && (hasRegions ? !!p.closest('g#regions') : p.hasAttribute('id'));
    if (isRegion) regions.push({ id: p.getAttribute('id') || `#${i}`, d });
    else lines.push(d);
  });
  const texts = [...doc.querySelectorAll('text')].map((t) => ({
    x: t.getAttribute('x') ?? '0', y: t.getAttribute('y') ?? '0', size: t.getAttribute('font-size') ?? '16', anchor: t.getAttribute('text-anchor') ?? 'start', text: t.textContent ?? '',
  }));
  return { viewBox, regions, lines, texts };
}

/** The design as the game draws it: tap an area to fill it (tap again for the next colour). */
function Preview({ svg, label }: { svg: string; label: string }) {
  const { t } = useTranslation();
  const parsed = useMemo(() => parseForPreview(svg), [svg]);
  const [fills, setFills] = useState<Record<string, number>>({});
  if (!parsed) return <p className="text-sm text-rose-600">{t('adminCanvas.unreadable')}</p>;
  const filled = Object.keys(fills).length;
  return (
    <figure className="space-y-2">
      <svg viewBox={parsed.viewBox} role="img" aria-label={label} className="aspect-square w-full max-w-sm rounded-2xl bg-white ring-1 ring-sand-300">
        <g stroke="#3B3A4A" strokeWidth={2.5} strokeLinejoin="round">
          {parsed.regions.map((r) => (
            <path
              key={r.id}
              d={r.d}
              fill={fills[r.id] === undefined ? '#FFFFFF' : FILLS[fills[r.id] % FILLS.length]}
              onClick={() => setFills((f) => ({ ...f, [r.id]: (f[r.id] ?? -1) + 1 }))}
              className="cursor-pointer"
            />
          ))}
        </g>
        <g fill="none" stroke="#3B3A4A" strokeWidth={2.5} strokeLinecap="round" pointerEvents="none">
          {parsed.lines.map((d, i) => <path key={i} d={d} />)}
        </g>
        <g fill="#3B3A4A" pointerEvents="none">
          {parsed.texts.map((x, i) => <text key={i} x={x.x} y={x.y} fontSize={x.size} textAnchor={x.anchor as 'start'} fontWeight={600}>{x.text}</text>)}
        </g>
      </svg>
      <figcaption className="flex items-center gap-3 text-sm text-ink-600 dark:text-ink-300">
        {t('adminCanvas.previewHelp', { filled, total: parsed.regions.length })}
        {filled > 0 && <button className="underline" onClick={() => setFills({})}>{t('adminCanvas.clearPreview')}</button>}
      </figcaption>
    </figure>
  );
}

const select = 'min-h-11 w-full rounded-xl border border-sand-300 bg-white px-3 dark:border-ink-700 dark:bg-ink-950';

function Upload({ onDone }: { onDone(): void }) {
  const { t } = useTranslation();
  const [svg, setSvg] = useState('');
  const [check, setCheck] = useState<Check | null>(null);
  const [title, setTitle] = useState('');
  // No category until one is chosen (or read from the SVG): a design is never filed under a default by mistake.
  const [category, setCategory] = useState<Category | ''>('');
  const [difficulty, setDifficulty] = useState<Difficulty>('simple');
  const [source, setSource] = useState('');
  const [licence, setLicence] = useState('CC0-1.0');

  const run = useMutation({
    mutationFn: (text: string) => call(api.POST('/admin/mood-canvas/designs/check', { body: { svg: text } })),
    onSuccess: (c) => {
      setCheck(c);
      if (c.title && !title) setTitle(c.title);
      if (c.category && (CATEGORIES as string[]).includes(c.category)) setCategory(c.category as Category);
      if (c.difficulty && (DIFFICULTIES as string[]).includes(c.difficulty)) setDifficulty(c.difficulty as Difficulty);
    },
  });
  const save = useMutation({
    mutationFn: () => call(api.POST('/admin/mood-canvas/designs', { body: { svg, title: title.trim(), category: category as Category, difficulty, source: source.trim(), licence: licence.trim() } })),
    onSuccess: () => {
      setSvg('');
      setCheck(null);
      setTitle('');
      setCategory('');
      setSource('');
      onDone();
    },
  });

  const load = async (f?: File) => {
    if (!f) return;
    const text = await f.text();
    setSvg(text);
    setCheck(null);
    run.mutate(text);
  };

  return (
    <section aria-labelledby="mc-upload" className="space-y-3 rounded-2xl bg-sand-50 p-4 ring-1 ring-sand-200 dark:bg-ink-950 dark:ring-ink-800">
      <h3 id="mc-upload" className="text-lg font-semibold">{t('adminCanvas.upload')}</h3>
      <p className="text-sm text-ink-600 dark:text-ink-300">{t('adminCanvas.uploadHelp')}</p>
      <Field label={t('adminCanvas.file')} htmlFor="mc-file">
        <input id="mc-file" type="file" accept=".svg,image/svg+xml" onChange={(e) => void load(e.target.files?.[0])} className="block text-sm" />
      </Field>
      {run.isPending && <p role="status">{t('adminCanvas.checking')}</p>}
      <ErrorText error={run.error} />
      {check && (
        check.ok ? (
          <p role="status" className="font-medium text-sage-700 dark:text-sage-200">✓ {t('adminCanvas.checkOk', { count: check.regions })}</p>
        ) : (
          <div role="alert" className="rounded-xl bg-rose-50 p-3 text-sm text-rose-800 dark:bg-rose-950 dark:text-rose-100">
            <p className="font-semibold">{t('adminCanvas.checkFailed')}</p>
            <ul className="ml-5 list-disc">{check.problems.map((p) => <li key={p}>{p}</li>)}</ul>
          </div>
        )
      )}
      {svg && <Preview svg={svg} label={t('adminCanvas.previewOf', { title: title || t('adminCanvas.newDesign') })} />}
      {check?.ok && (
        <form
          className="grid gap-3 sm:grid-cols-2"
          onSubmit={(e) => {
            e.preventDefault();
            save.mutate();
          }}
        >
          <Field label={t('adminCanvas.title')} htmlFor="mc-title"><Input id="mc-title" value={title} onChange={(e) => setTitle(e.target.value)} required maxLength={80} /></Field>
          <Field label={t('adminCanvas.category')} htmlFor="mc-cat">
            <select id="mc-cat" className={select} value={category} required onChange={(e) => setCategory(e.target.value as Category)}>
              <option value="" disabled>{t('adminCanvas.chooseCategory')}</option>
              {CATEGORIES.map((c) => <option key={c} value={c}>{t(`adminCanvas.categories.${c}`)}</option>)}
            </select>
          </Field>
          <Field label={t('adminCanvas.difficulty')} htmlFor="mc-diff">
            <select id="mc-diff" className={select} value={difficulty} onChange={(e) => setDifficulty(e.target.value as Difficulty)}>
              {DIFFICULTIES.map((d) => <option key={d} value={d}>{t(`adminCanvas.difficulties.${d}`)}</option>)}
            </select>
          </Field>
          <Field label={t('adminCanvas.licence')} htmlFor="mc-licence" hint={t('adminCanvas.licenceHint')}><Input id="mc-licence" value={licence} onChange={(e) => setLicence(e.target.value)} required maxLength={80} /></Field>
          <div className="sm:col-span-2">
            <Field label={t('adminCanvas.source')} htmlFor="mc-source" hint={t('adminCanvas.sourceHint')}><Input id="mc-source" value={source} onChange={(e) => setSource(e.target.value)} required maxLength={200} /></Field>
          </div>
          <div className="flex items-center gap-3 sm:col-span-2">
            <Button type="submit" disabled={save.isPending || !category || !title.trim() || !source.trim() || !licence.trim()}>{t('adminCanvas.save')}</Button>
            <ErrorText error={save.error} />
          </div>
        </form>
      )}
    </section>
  );
}

/**
 * MoodCanvas's coloring designs: the built-in ones and any uploaded; switch each on or off, and move one that is in
 * the wrong category (filter by category to spot it, with each category's count).
 */
export function MoodCanvasDesigns() {
  const { t } = useTranslation();
  const qc = useQueryClient();
  const [category, setCategory] = useState<Category | 'all'>('all');
  const [open, setOpen] = useState<string | null>(null);
  const designs = useQuery({ queryKey: ['admin', 'mood-canvas'], queryFn: () => call(api.GET('/admin/mood-canvas/designs')) });
  const one = useQuery({
    queryKey: ['admin', 'mood-canvas', open],
    queryFn: () => call(api.GET('/admin/mood-canvas/designs/{id}', { params: { path: { id: open! } } })),
    enabled: !!open,
  });
  const refresh = () => void qc.invalidateQueries({ queryKey: ['admin', 'mood-canvas'] });
  const toggle = useMutation({
    mutationFn: (d: { id: string; isActive: boolean }) => call(api.PATCH('/admin/mood-canvas/designs/{id}', { params: { path: { id: d.id } }, body: { isActive: d.isActive } })),
    onSuccess: refresh,
  });
  const move = useMutation({
    mutationFn: (d: { id: string; category: Category }) => call(api.PATCH('/admin/mood-canvas/designs/{id}', { params: { path: { id: d.id } }, body: { category: d.category } })),
    onSuccess: refresh,
  });
  const remove = useMutation({
    mutationFn: (id: string) => call(api.DELETE('/admin/mood-canvas/designs/{id}', { params: { path: { id } } })),
    onSuccess: () => {
      setOpen(null);
      refresh();
    },
  });

  const list = (designs.data ?? []).filter((d) => category === 'all' || d.category === category);
  const on = (designs.data ?? []).filter((d) => d.isActive).length;

  return (
    <div className="space-y-4">
      <p className="text-sm text-ink-600 dark:text-ink-300">{t('adminCanvas.help', { on, total: designs.data?.length ?? 0 })}</p>
      <Upload onDone={refresh} />
      <div className="flex flex-wrap items-end gap-3">
        <Field label={t('adminCanvas.show')} htmlFor="mc-filter">
          <select id="mc-filter" className={select} value={category} onChange={(e) => setCategory(e.target.value as Category | 'all')}>
            <option value="all">{t('adminCanvas.allCategories')}</option>
            {CATEGORIES.map((c) => (
              <option key={c} value={c}>
                {t(`adminCanvas.categories.${c}`)} ({(designs.data ?? []).filter((d) => d.category === c).length})
              </option>
            ))}
          </select>
        </Field>
      </div>
      <ErrorText error={designs.error ?? toggle.error ?? move.error ?? remove.error} />
      <div className="overflow-x-auto">
        <table className="w-full text-left text-sm">
          <thead className="text-ink-500">
            <tr>
              <th className="py-2 pr-3">{t('adminCanvas.title')}</th>
              <th className="py-2 pr-3">{t('adminCanvas.category')}</th>
              <th className="py-2 pr-3">{t('adminCanvas.difficulty')}</th>
              <th className="py-2 pr-3">{t('adminCanvas.areas')}</th>
              <th className="py-2 pr-3">{t('adminCanvas.licence')}</th>
              <th className="py-2 pr-3">{t('adminCanvas.on')}</th>
              <th className="py-2" />
            </tr>
          </thead>
          <tbody>
            {list.map((d) => (
              <tr key={d.id} className="border-t border-sand-200 dark:border-ink-800">
                <td className="py-2 pr-3">
                  <span className="font-medium">{d.title}</span>
                  <span className="block text-xs text-ink-500">{d.builtIn ? t('adminCanvas.builtIn') : t('adminCanvas.uploaded')} · {d.source}</span>
                </td>
                <td className="py-2 pr-3">
                  <select
                    className={select}
                    value={d.category}
                    aria-label={t('adminCanvas.categoryOf', { title: d.title })}
                    onChange={(e) => move.mutate({ id: d.id, category: e.target.value as Category })}
                  >
                    {CATEGORIES.map((c) => <option key={c} value={c}>{t(`adminCanvas.categories.${c}`)}</option>)}
                  </select>
                </td>
                <td className="py-2 pr-3">{t(`adminCanvas.difficulties.${d.difficulty}`)}</td>
                <td className="py-2 pr-3">{d.regions}</td>
                <td className="py-2 pr-3">{d.licence}</td>
                <td className="py-2 pr-3">
                  <input
                    type="checkbox"
                    className="h-5 w-5 accent-sage-600"
                    checked={d.isActive}
                    aria-label={t(d.isActive ? 'adminCanvas.switchOff' : 'adminCanvas.switchOn', { title: d.title })}
                    onChange={() => toggle.mutate({ id: d.id, isActive: !d.isActive })}
                  />
                </td>
                <td className="py-2 text-right">
                  <Button variant="ghost" onClick={() => setOpen(open === d.id ? null : d.id)} aria-expanded={open === d.id}>{t('adminCanvas.preview')}</Button>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      {open && one.data && (
        <section aria-label={t('adminCanvas.previewOf', { title: one.data.title })} className="space-y-3 rounded-2xl p-4 ring-1 ring-sand-200 dark:ring-ink-800">
          <h3 className="text-lg font-semibold">{one.data.title}</h3>
          <Preview key={one.data.id} svg={one.data.svg} label={t('adminCanvas.previewOf', { title: one.data.title })} />
          <div className="flex gap-3">
            {!one.data.builtIn && (
              <Button variant="danger" onClick={() => window.confirm(t('adminCanvas.confirmDelete', { title: one.data!.title })) && remove.mutate(one.data!.id)}>{t('adminCanvas.delete')}</Button>
            )}
            <Button variant="ghost" onClick={() => setOpen(null)}>{t('common.close')}</Button>
          </div>
        </section>
      )}
    </div>
  );
}
