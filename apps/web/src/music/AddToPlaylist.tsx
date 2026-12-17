import { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';
import { api, call, type Schemas } from '../api/client';
import { Button, ErrorText, Input } from '../components/ui';

type Track = Schemas['MusicTrack'];

/** Add a song to one of the person's playlists, or to a new one. */
export function AddToPlaylist({ track, onDone }: { track: Track; onDone(): void }) {
  const { t } = useTranslation();
  const qc = useQueryClient();
  const lists = useQuery({ queryKey: ['music', 'playlists'], queryFn: () => call(api.GET('/music/playlists')) });
  const [msg, setMsg] = useState<string | null>(null);
  const [name, setName] = useState('');
  const add = useMutation({
    mutationFn: async (pl: { id: string; name: string }) => {
      const r = await call(api.POST('/music/playlists/{id}/items', { params: { path: { id: pl.id } }, body: { trackId: track.id } }));
      return { ...r, name: pl.name };
    },
    onSuccess: (r) => { setMsg(r.added ? t('music.added', { name: r.name }) : t('music.alreadyThere', { name: r.name })); void qc.invalidateQueries({ queryKey: ['music'] }); },
  });
  const create = useMutation({
    mutationFn: () => call(api.POST('/music/playlists', { body: { name: name.trim(), trackIds: [track.id] } })),
    onSuccess: (pl) => { setMsg(t('music.added', { name: pl.name })); setName(''); void qc.invalidateQueries({ queryKey: ['music'] }); },
  });
  return (
    <div className="space-y-2 border-t border-sand-200 p-3 dark:border-ink-700">
      <p className="text-sm font-medium">{t('music.addToPlaylist')}</p>
      {msg && <p role="status" className="text-sm text-sage-800 dark:text-sage-100">{msg}</p>}
      <ErrorText error={add.error ?? create.error} />
      <div className="flex flex-wrap gap-2">
        {lists.data?.playlists.map((pl) => (
          <button key={pl.id} onClick={() => add.mutate(pl)} className="min-h-11 rounded-full px-4 text-sm ring-1 ring-sand-300 hover:bg-sage-50 dark:ring-ink-700 dark:hover:bg-ink-950">
            {pl.coverEmoji ?? '🎵'} {pl.name}
          </button>
        ))}
      </div>
      <form className="flex gap-2" onSubmit={(e) => { e.preventDefault(); if (name.trim()) create.mutate(); }}>
        <label className="sr-only" htmlFor={`np-${track.id}`}>{t('music.newPlaylist')}</label>
        <Input id={`np-${track.id}`} value={name} maxLength={60} onChange={(e) => setName(e.target.value)} placeholder={t('music.newPlaylist')} />
        <Button type="submit" variant="secondary" disabled={!name.trim() || create.isPending}>{t('common.add')}</Button>
        <Button type="button" variant="ghost" onClick={onDone}>{t('common.close')}</Button>
      </form>
    </div>
  );
}
