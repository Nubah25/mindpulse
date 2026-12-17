import { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';
import { api, call, type Schemas } from '../api/client';
import { Button, ErrorText, Input, cx } from '../components/ui';

type Track = Schemas['MusicTrack'];

/** Names offered when making a playlist (nothing is created until the person picks or types one). */
export const PLAYLIST_SUGGESTIONS = ['favorites', 'relaxing', 'sleep', 'happy', 'focus'] as const;

const refOf = (tr: Track) => tr.ref ?? `${tr.source === 'bundled' ? 'local' : tr.source}:${tr.externalId}`;

/** Add a song to a new playlist (first) or one of the person's playlists; ✓ where it already is. */
export function AddToPlaylist({ track, onDone }: { track: Track; onDone(): void }) {
  const { t } = useTranslation();
  const qc = useQueryClient();
  const ref = refOf(track);
  const lists = useQuery({ queryKey: ['music', 'playlists', 'for', ref], queryFn: () => call(api.GET('/music/playlists', { params: { query: { ref } } })) });
  const [msg, setMsg] = useState<string | null>(null);
  const [name, setName] = useState('');
  const refresh = () => qc.invalidateQueries({ queryKey: ['music'] });
  const add = useMutation({
    mutationFn: async (pl: { id: string; name: string }) => {
      const r = await call(api.POST('/music/playlists/{id}/items', { params: { path: { id: pl.id } }, body: { trackId: track.id } }));
      return { ...r, name: pl.name };
    },
    onSuccess: (r) => { setMsg(r.added ? t('music.added', { name: r.name }) : t('music.alreadyThere', { name: r.name })); void refresh(); },
  });
  const create = useMutation({
    mutationFn: (n: string) => call(api.POST('/music/playlists', { body: { name: n, trackIds: [track.id] } })),
    onSuccess: (pl) => { setMsg(t('music.added', { name: pl.name })); setName(''); void refresh(); },
  });
  const mine = lists.data?.playlists ?? [];
  const taken = new Set(mine.map((p) => p.name.toLowerCase()));
  const suggestions = PLAYLIST_SUGGESTIONS.map((k) => t(`music.playlist.suggest.${k}`)).filter((n) => !taken.has(n.toLowerCase()));
  return (
    <div className="space-y-3 border-t border-sand-200 p-3 dark:border-ink-700">
      <p className="text-sm font-medium">{t('music.addToPlaylist')}</p>
      {msg && <p role="status" className="text-sm text-sage-800 dark:text-sage-100">{msg}</p>}
      <ErrorText error={add.error ?? create.error} />
      <form className="flex gap-2" onSubmit={(e) => { e.preventDefault(); if (name.trim()) create.mutate(name.trim()); }}>
        <label className="sr-only" htmlFor={`np-${track.id}`}>{t('music.newPlaylist')}</label>
        <Input id={`np-${track.id}`} value={name} maxLength={60} onChange={(e) => setName(e.target.value)} placeholder={t('music.newPlaylist')} />
        <Button type="submit" variant="secondary" disabled={!name.trim() || create.isPending}>{t('common.add')}</Button>
      </form>
      {suggestions.length > 0 && (
        <div className="flex flex-wrap items-center gap-2" role="group" aria-label={t('music.playlist.suggestions')}>
          {suggestions.map((n) => (
            <button key={n} type="button" onClick={() => setName(n)} className="min-h-11 rounded-full bg-sand-50 px-3 text-sm ring-1 ring-sand-200 hover:bg-sage-50 dark:bg-ink-950 dark:ring-ink-700">{n}</button>
          ))}
        </div>
      )}
      {mine.length > 0 && (
        <ul className="flex flex-wrap gap-2">
          {mine.map((pl) => (
            <li key={pl.id}>
              <button onClick={() => add.mutate(pl)} aria-label={pl.hasSong ? `${pl.name}, ${t('music.playlist.hasSong')}` : pl.name}
                className={cx('min-h-11 rounded-full px-4 text-sm ring-1 hover:bg-sage-50 dark:hover:bg-ink-950', pl.hasSong ? 'bg-sage-50 ring-sage-300 dark:bg-sage-900 dark:ring-sage-700' : 'ring-sand-300 dark:ring-ink-700')}>
                {pl.hasSong ? '✓' : (pl.coverEmoji ?? '🎵')} {pl.name}
              </button>
            </li>
          ))}
        </ul>
      )}
      <div className="flex justify-end">
        <Button type="button" variant="ghost" onClick={onDone}>{t('common.close')}</Button>
      </div>
    </div>
  );
}
