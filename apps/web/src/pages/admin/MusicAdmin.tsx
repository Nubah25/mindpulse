import { useEffect, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';
import { api, call, type Schemas } from '../../api/client';
import { Button, Card, ErrorText, Field, Input } from '../../components/ui';

type CategoryId = Schemas['MusicCategoryId'];
interface Pick {
  ref: string;
  title: string | null;
  artist: string | null;
  providerName: string | null;
  available: boolean;
}
const MAX_PICKS = 50;

/**
 * Music categories: the songs the team handpicks for a category (shown first, in this order). Mainly for
 * Bangla & South Asian, where Audius and Jamendo have little to find by searching.
 */
export function MusicAdmin() {
  const { t } = useTranslation();
  const qc = useQueryClient();
  const list = useQuery({ queryKey: ['admin', 'music', 'categories'], queryFn: () => call(api.GET('/admin/music/categories')) });
  const [selected, setSelected] = useState<CategoryId>('bangla');
  const category = list.data?.categories.find((c) => c.id === selected);
  const [picks, setPicks] = useState<Pick[]>([]);
  const [saved, setSaved] = useState(false);
  const [q, setQ] = useState('');
  const [asked, setAsked] = useState('');

  useEffect(() => {
    if (category) setPicks(category.pinnedTracks ?? []);
  }, [category]);
  useEffect(() => setSaved(false), [selected]);

  const found = useQuery({
    queryKey: ['admin', 'music', 'search', asked],
    queryFn: () => call(api.GET('/admin/music/search', { params: { query: { q: asked } } })),
    enabled: asked.length > 0,
    retry: false,
  });

  const save = useMutation({
    mutationFn: () => call(api.PUT('/admin/music/categories/{id}', { params: { path: { id: selected } }, body: { ...category!.config, pinned: picks.map((p) => p.ref) } })),
    onSuccess: () => {
      setSaved(true);
      void qc.invalidateQueries({ queryKey: ['admin', 'music', 'categories'] });
    },
  });

  const change = (next: Pick[]) => {
    setPicks(next);
    setSaved(false);
    save.reset();
  };
  const move = (i: number, by: number) => {
    const next = [...picks];
    [next[i], next[i + by]] = [next[i + by], next[i]];
    change(next);
  };
  const name = (p: { title: string | null; artist: string | null; providerName: string | null; ref: string }) =>
    p.title ? `${p.title} — ${p.artist ?? ''}${p.providerName ? ` (${p.providerName})` : ''}` : p.ref;
  const picked = new Set(picks.map((p) => p.ref));

  return (
    <div className="space-y-6">
      <h1 className="text-3xl font-semibold text-sage-800 dark:text-sage-100">{t('admin.sections.music')}</h1>
      <p className="max-w-3xl text-ink-500">{t('adminMusic.help')}</p>
      <ErrorText error={list.error} />
      <div className="grid gap-6 lg:grid-cols-[16rem_1fr]">
        <nav aria-label={t('adminMusic.categories')} className="flex flex-col gap-1">
          {(list.data?.categories ?? []).map((c) => (
            <button
              key={c.id}
              onClick={() => setSelected(c.id)}
              aria-current={c.id === selected ? 'true' : undefined}
              className={`flex min-h-11 items-center justify-between gap-2 rounded-xl px-3 text-left ${c.id === selected ? 'bg-sage-100 font-medium text-sage-900 dark:bg-sage-900 dark:text-sage-50' : 'hover:bg-sand-100 dark:hover:bg-ink-900'}`}
            >
              {t(`music.home.row.${c.id}`)}
              {(c.config.pinned?.length ?? 0) > 0 && <span className="text-sm text-ink-500">{c.config.pinned?.length}</span>}
            </button>
          ))}
        </nav>
        {category && (
          <div className="space-y-6">
            <Card className="space-y-3">
              <h2 className="text-xl font-semibold">{t('adminMusic.picked', { name: t(`music.home.row.${selected}`) })}</h2>
              {picks.length === 0 ? (
                <p className="text-ink-500">{t('adminMusic.none')}</p>
              ) : (
                <ol className="space-y-2">
                  {picks.map((p, i) => (
                    <li key={p.ref} className="flex flex-wrap items-center gap-2 rounded-xl border border-sand-200 px-3 py-2 dark:border-ink-700">
                      <span className="w-6 text-right text-sm text-ink-500">{i + 1}.</span>
                      <span className="min-w-0 flex-1 break-words">
                        {name(p)}
                        {!p.available && <span className="ml-2 rounded-full bg-sand-100 px-2 py-0.5 text-sm text-ink-700 dark:bg-ink-900 dark:text-sand-200">{t('adminMusic.unavailable')}</span>}
                      </span>
                      <Button variant="ghost" onClick={() => move(i, -1)} disabled={i === 0} aria-label={t('adminMusic.up', { name: name(p) })}>↑</Button>
                      <Button variant="ghost" onClick={() => move(i, 1)} disabled={i === picks.length - 1} aria-label={t('adminMusic.down', { name: name(p) })}>↓</Button>
                      <Button variant="ghost" onClick={() => change(picks.filter((x) => x.ref !== p.ref))} aria-label={t('adminMusic.remove', { name: name(p) })}>{t('adminMusic.removeShort')}</Button>
                    </li>
                  ))}
                </ol>
              )}
              <ErrorText error={save.error} />
              <div className="flex items-center gap-3">
                <Button onClick={() => { setSaved(false); save.reset(); save.mutate(); }} disabled={save.isPending}>{t('adminMusic.save')}</Button>
                {saved && <span role="status" className="text-sage-700 dark:text-sage-200">✓ {t('adminMusic.saved')}</span>}
              </div>
            </Card>

            <Card className="space-y-3">
              <h2 className="text-xl font-semibold">{t('adminMusic.find')}</h2>
              <form
                className="flex flex-wrap items-end gap-3"
                onSubmit={(e) => {
                  e.preventDefault();
                  setAsked(q.trim());
                }}
              >
                <div className="min-w-64 flex-1">
                  <Field label={t('adminMusic.searchLabel')} htmlFor="music-admin-q" hint={t('adminMusic.searchHint')}>
                    <Input id="music-admin-q" value={q} maxLength={100} onChange={(e) => setQ(e.target.value)} />
                  </Field>
                </div>
                <Button type="submit" disabled={!q.trim() || found.isFetching}>{t('adminMusic.search')}</Button>
              </form>
              <ErrorText error={found.error} />
              {found.data && (found.data.items.length === 0 ? (
                <p role="status" className="text-ink-500">{t('adminMusic.noResults')}</p>
              ) : (
                <ul className="space-y-2" aria-label={t('adminMusic.results')}>
                  {found.data.items.map((s) => (
                    <li key={s.ref} className="flex flex-wrap items-center gap-2 rounded-xl border border-sand-200 px-3 py-2 dark:border-ink-700">
                      <span className="min-w-0 flex-1 break-words">{name(s)}</span>
                      {picked.has(s.ref) ? (
                        <span className="text-sm text-ink-500">✓ {t('adminMusic.added')}</span>
                      ) : (
                        <Button
                          variant="ghost"
                          disabled={picks.length >= MAX_PICKS}
                          onClick={() => change([...picks, { ref: s.ref, title: s.title, artist: s.artist, providerName: s.providerName, available: true }])}
                          aria-label={t('adminMusic.add', { name: name(s) })}
                        >
                          {t('adminMusic.addShort')}
                        </Button>
                      )}
                    </li>
                  ))}
                </ul>
              ))}
              {picks.length >= MAX_PICKS && <p className="text-sm text-ink-500">{t('adminMusic.full', { max: MAX_PICKS })}</p>}
            </Card>
          </div>
        )}
      </div>
    </div>
  );
}
