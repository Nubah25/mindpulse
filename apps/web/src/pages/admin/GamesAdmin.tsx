import { useEffect, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';
import { api, call } from '../../api/client';
import { Button, Card, ErrorText } from '../../components/ui';
import { GameLogo } from '../../games/GameLogo';
import { CandyLevelEditor, type CandyLevel } from './CandyLevelEditor';
import { MoodCanvasDesigns } from './MoodCanvasDesigns';

/** Edits each Games-section game's content (Echoes of Joy cards; the new games' words, levels and designs) as JSON. */
export function GamesAdmin() {
  const { t } = useTranslation();
  const qc = useQueryClient();
  const games = useQuery({ queryKey: ['admin', 'games'], queryFn: () => call(api.GET('/admin/games')) });
  const [selected, setSelected] = useState<string | null>(null);
  const [text, setText] = useState('');
  const [jsonError, setJsonError] = useState<string | null>(null);
  const [saved, setSaved] = useState(false);
  const game = games.data?.find((g) => g.id === selected) ?? games.data?.[0];

  useEffect(() => {
    if (game) {
      setText(JSON.stringify(game.config, null, 2));
      setJsonError(null);
    }
  }, [game]);
  // "Saved" stays after the list reloads with the saved content; it clears when another game is picked.
  useEffect(() => setSaved(false), [game?.id]);

  const save = useMutation({
    mutationFn: (config: Record<string, unknown>) => call(api.PUT('/admin/games/{id}/config', { params: { path: { id: game!.id } }, body: { config } })),
    onSuccess: () => { setSaved(true); void qc.invalidateQueries({ queryKey: ['admin', 'games'] }); },
  });

  const submit = () => {
    setSaved(false);
    save.reset(); // only ever show the error from this attempt
    try {
      const parsed = JSON.parse(text);
      if (typeof parsed !== 'object' || Array.isArray(parsed) || parsed === null) throw new Error();
      setJsonError(null);
      save.mutate(parsed);
    } catch {
      setJsonError(t('adminGames.invalidJson'));
    }
  };

  return (
    <div className="space-y-6">
      <h1 className="text-3xl font-semibold text-sage-800 dark:text-sage-100">{t('admin.sections.games')}</h1>
      <p className="max-w-3xl text-ink-500">{t('adminGames.help')}</p>
      <div className="grid gap-6 lg:grid-cols-[16rem_1fr]">
        <nav aria-label="Games" className="flex flex-col gap-1">
          {(games.data ?? []).map((g) => (
            <button
              key={g.id}
              onClick={() => setSelected(g.id)}
              aria-current={g.id === game?.id ? 'true' : undefined}
              className={`flex min-h-11 items-center gap-2 rounded-xl px-3 text-left ${g.id === game?.id ? 'bg-sage-100 font-medium text-sage-900 dark:bg-sage-900 dark:text-sage-50' : 'hover:bg-sand-100 dark:hover:bg-ink-900'}`}
            >
              <GameLogo id={g.id} size={32} />
              {g.title}
            </button>
          ))}
        </nav>
        {game && (
          <Card className="space-y-3">
            <h2 className="text-xl font-semibold">{game.title} <span className="font-mono text-sm text-ink-500">{game.id}</span></h2>
            {game.id === 'mood_canvas' ? (
              <MoodCanvasDesigns />
            ) : game.id === 'candy_bloom' && Array.isArray((game.config as { levels?: unknown }).levels) ? (
              <CandyLevelEditor
                levels={(game.config as { levels: CandyLevel[] }).levels}
                onSave={(levels) => { setSaved(false); save.reset(); save.mutate({ levels }); }}
                saving={save.isPending}
                error={save.error}
                saved={saved}
              />
            ) : (<>
            {game.id === 'mindword' && <p id="cfg-help" className="max-w-3xl text-sm text-ink-600 dark:text-ink-300">{t('adminGames.mindwordHelp')}</p>}
            <label htmlFor="cfg" className="sr-only">{game.title} config</label>
            <textarea
              id="cfg"
              aria-describedby={game.id === 'mindword' ? 'cfg-help' : undefined}
              spellCheck={false}
              value={text}
              onChange={(e) => { setText(e.target.value); setSaved(false); }}
              className="h-[28rem] w-full rounded-2xl border border-sand-300 bg-sand-50 p-4 font-mono text-sm focus:border-sage-500 focus:outline-none focus:ring-4 focus:ring-sage-100 dark:border-ink-700 dark:bg-ink-950"
            />
            {jsonError && <p role="alert" className="text-sm text-rose-600">{jsonError}</p>}
            <ErrorText error={save.error} />
            <div className="flex items-center gap-3">
              <Button onClick={submit} disabled={save.isPending}>{t('adminGames.save')}</Button>
              {saved && <span role="status" className="text-sage-700 dark:text-sage-200">✓ {t('adminGames.saved')}</span>}
            </div>
            </>)}
          </Card>
        )}
      </div>
    </div>
  );
}
