import { useCallback, useEffect, useId, useRef, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Button, ErrorText } from '../../components/ui';

/** One Candy Bloom garden, as the game reads it (packages/games/.../candy_bloom/engine.dart, Level.fromJson). */
export interface CandyGoal { type: 'collect' | 'score' | 'dew' | 'pods'; piece?: string; count?: number }
export interface CandyLevel {
  id: number; w: number; h: number; moves: number; types: number; seed: number;
  blocked?: number[]; dew?: number[]; pods?: number; goals: CandyGoal[]; stars: number[];
}
interface CheckSide { plays: number; finished: number; finishRate: number; ok: boolean; medianMoves: number }
interface CheckResult { large: CheckSide | null; small: CheckSide | null }

export const PIECES = ['rose', 'lemon', 'mint', 'berry', 'sky', 'peach'] as const;
const CHANNEL = 'mindpulse-game';
type Brush = 'open' | 'blocked' | 'dew';

const inputCls = 'min-h-11 w-full rounded-xl border border-sand-300 bg-white px-3 dark:border-ink-700 dark:bg-ink-950';

/**
 * Candy Bloom's level editor: pick a garden, paint its tiles (open, blocked, dew), set its moves, flowers, seed
 * pods, goals and stars, "Check" it with the game's own checker (run in the web embed, on 8 × 8 and on the 7 × 7
 * board small phones get), "Play test" it in the real game, then save every garden at once. The server checks
 * each level's shape again on save.
 */
export function CandyLevelEditor({ levels: initial, onSave, saving, error, saved }: {
  levels: CandyLevel[]; onSave(levels: CandyLevel[]): void; saving: boolean; error: unknown; saved: boolean;
}) {
  const { t, i18n } = useTranslation();
  const [levels, setLevels] = useState<CandyLevel[]>(initial);
  const [at, setAt] = useState(0);
  const [brush, setBrush] = useState<Brush>('blocked');
  const [check, setCheck] = useState<CheckResult | 'running' | null>(null);
  const [playing, setPlaying] = useState(false);
  const checker = useRef<HTMLIFrameElement>(null);
  const [checkerOn, setCheckerOn] = useState(false);
  const checkerReady = useRef(false);
  const pending = useRef<{ id: string; level: CandyLevel } | null>(null);

  useEffect(() => { setLevels(initial); setAt(0); }, [initial]);
  const level = levels[Math.min(at, levels.length - 1)];

  const update = (patch: Partial<CandyLevel>) => {
    setCheck(null);
    setLevels((ls) => ls.map((l, i) => (i === at ? { ...l, ...patch } : l)));
  };

  // ── Tiles ──
  const paint = (c: number) => {
    const blocked = new Set(level.blocked ?? []);
    const dew = new Set(level.dew ?? []);
    blocked.delete(c);
    dew.delete(c);
    if (brush === 'blocked') blocked.add(c);
    if (brush === 'dew') dew.add(c);
    const sorted = (s: Set<number>) => [...s].sort((a, b) => a - b);
    const hasDewGoal = level.goals.some((g) => g.type === 'dew');
    let goals = level.goals;
    // A dew goal comes and goes with the dew.
    if (dew.size > 0 && !hasDewGoal) goals = [...goals, { type: 'dew' }];
    if (dew.size === 0 && hasDewGoal) goals = goals.filter((g) => g.type !== 'dew');
    update({ blocked: sorted(blocked), dew: sorted(dew), goals });
  };
  const tile = (c: number): Brush => ((level.blocked ?? []).includes(c) ? 'blocked' : (level.dew ?? []).includes(c) ? 'dew' : 'open');

  // ── Pods: the goal follows the count ──
  const setPods = (n: number) => {
    const goals = level.goals.filter((g) => g.type !== 'pods');
    update({ pods: n, goals: n > 0 ? [...goals, { type: 'pods', count: n }] : goals });
  };

  // ── Goals ──
  const setGoal = (i: number, g: CandyGoal) => update({ goals: level.goals.map((x, k) => (k === i ? g : x)) });

  // ── Levels ──
  const addLevel = () => {
    const id = Math.max(0, ...levels.map((l) => l.id)) + 1;
    setLevels((ls) => [...ls, { ...level, id, seed: Math.floor(Math.random() * 2 ** 31) }]);
    setAt(levels.length);
    setCheck(null);
  };
  const removeLevel = () => {
    if (levels.length <= 1) return;
    setLevels((ls) => ls.filter((_, i) => i !== at));
    setAt((a) => Math.max(0, a - 1));
    setCheck(null);
  };

  // ── Check, in the web embed ──
  const send = useCallback(() => {
    const p = pending.current;
    if (!p || !checkerReady.current) return;
    checker.current?.contentWindow?.postMessage(JSON.stringify({ type: CHANNEL, event: 'check', requestId: p.id, level: p.level }), window.location.origin);
  }, []);
  useEffect(() => {
    const onMessage = (e: MessageEvent) => {
      if (e.origin !== window.location.origin || e.source !== checker.current?.contentWindow || typeof e.data !== 'string') return;
      let msg: { type?: string; event?: string; requestId?: string } & Partial<CheckResult>;
      try { msg = JSON.parse(e.data); } catch { return; }
      if (msg.type !== CHANNEL) return;
      if (msg.event === 'ready') {
        checkerReady.current = true;
        send();
      } else if (msg.event === 'checked' && msg.requestId === pending.current?.id) {
        pending.current = null;
        setCheck({ large: msg.large ?? null, small: msg.small ?? null });
      }
    };
    window.addEventListener('message', onMessage);
    return () => window.removeEventListener('message', onMessage);
  }, [send]);
  const runCheck = () => {
    pending.current = { id: `${Date.now()}`, level };
    setCheck('running');
    if (!checkerOn) setCheckerOn(true); // loads the embed; it says "ready" and the check goes out then
    else send();
  };

  const cell = 36;
  const pct = (s: CheckSide | null) => (s ? `${Math.round(s.finishRate * 100)}%` : '—');

  return (
    <div className="space-y-5">
      <p id="cfg-help" className="max-w-3xl text-sm text-ink-600 dark:text-ink-300">{t('adminGames.candyHelp')}</p>

      <div className="flex flex-wrap items-end gap-3">
        <div className="space-y-1">
          <label htmlFor="candy-level" className="block text-sm font-medium">{t('adminGames.candy.level')}</label>
          <select id="candy-level" value={at} onChange={(e) => { setAt(Number(e.target.value)); setCheck(null); }} className={inputCls}>
            {levels.map((l, i) => <option key={l.id} value={i}>{t('adminGames.candy.levelN', { n: i + 1, id: l.id })}</option>)}
          </select>
        </div>
        <Button variant="secondary" onClick={addLevel}>{t('adminGames.candy.add')}</Button>
        <Button variant="ghost" onClick={removeLevel} disabled={levels.length <= 1}>{t('adminGames.candy.remove')}</Button>
      </div>

      <div className="flex flex-wrap items-start gap-8">
        <div className="space-y-3">
          <fieldset className="flex flex-wrap gap-2">
            <legend className="mb-1 text-sm font-medium">{t('adminGames.candy.brush')}</legend>
            {(['open', 'blocked', 'dew'] as Brush[]).map((b) => (
              <label key={b} className={`flex min-h-11 cursor-pointer items-center gap-2 rounded-xl border px-3 ${brush === b ? 'border-sage-600 bg-sage-50 dark:bg-sage-900' : 'border-sand-300 dark:border-ink-700'}`}>
                <input type="radio" name="brush" checked={brush === b} onChange={() => setBrush(b)} />
                {t(`adminGames.candy.tile.${b}`)}
              </label>
            ))}
          </fieldset>
          <div role="grid" aria-label={t('adminGames.candy.board')} className="inline-grid gap-0.5 rounded-xl bg-sand-200 p-1 dark:bg-ink-800" style={{ gridTemplateColumns: `repeat(${level.w}, ${cell}px)` }}>
            {Array.from({ length: level.h }, (_, y) => (
              <div role="row" key={y} className="contents">
                {Array.from({ length: level.w }, (_, x) => {
                  const c = y * level.w + x;
                  const kind = tile(c);
                  return (
                    <button
                      key={c}
                      role="gridcell"
                      type="button"
                      onClick={() => paint(c)}
                      aria-label={t('adminGames.candy.cell', { row: y + 1, col: x + 1, kind: t(`adminGames.candy.tile.${kind}`) })}
                      style={{ width: cell, height: cell }}
                      className={`rounded-md text-sm ${kind === 'blocked' ? 'bg-ink-500 text-white' : kind === 'dew' ? 'bg-sky-100 text-sky-800' : 'bg-white dark:bg-ink-950'}`}
                    >
                      {kind === 'blocked' ? '■' : kind === 'dew' ? '💧' : ''}
                    </button>
                  );
                })}
              </div>
            ))}
          </div>
          <p className="text-sm text-ink-500">{t('adminGames.candy.boardHelp')}</p>
        </div>

        <div className="grid min-w-[18rem] max-w-2xl flex-1 gap-4 sm:grid-cols-2">
          <NumberField label={t('adminGames.candy.moves')} value={level.moves} min={5} max={60} onChange={(moves) => update({ moves })} />
          <NumberField label={t('adminGames.candy.types')} value={level.types} min={4} max={6} onChange={(types) => update({ types })} />
          <div className="flex items-end gap-2">
            <NumberField label={t('adminGames.candy.seed')} value={level.seed} min={0} max={2 ** 32 - 1} onChange={(seed) => update({ seed })} />
            <Button variant="ghost" onClick={() => update({ seed: Math.floor(Math.random() * 2 ** 31) })}>{t('adminGames.candy.newSeed')}</Button>
          </div>
          <NumberField label={t('adminGames.candy.pods')} value={level.pods ?? 0} min={0} max={3} onChange={setPods} />
          <fieldset className="sm:col-span-2">
            <legend className="mb-1 text-sm font-medium">{t('adminGames.candy.stars')}</legend>
            <div className="grid grid-cols-3 gap-2">
              {[0, 1, 2].map((i) => (
                <NumberField key={i} label={'★'.repeat(i + 1)} value={level.stars[i] ?? 0} min={1} max={1_000_000}
                  onChange={(v) => update({ stars: level.stars.map((s, k) => (k === i ? v : s)) })} />
              ))}
            </div>
          </fieldset>
          <fieldset className="space-y-2 sm:col-span-2">
            <legend className="mb-1 text-sm font-medium">{t('adminGames.candy.goals')}</legend>
            {level.goals.map((g, i) => (
              <div key={i} className="flex flex-wrap items-end gap-2">
                {g.type === 'collect' && (
                  <div className="space-y-1">
                    <label htmlFor={`candy-goal-${i}`} className="block text-sm">{t('adminGames.candy.goal.collect')}</label>
                    <select id={`candy-goal-${i}`} value={g.piece} onChange={(e) => setGoal(i, { ...g, piece: e.target.value })} className={inputCls}>
                      {PIECES.slice(0, level.types).map((p) => <option key={p} value={p}>{t(`adminGames.candy.piece.${p}`)}</option>)}
                    </select>
                  </div>
                )}
                {g.type === 'score' && <span className="min-h-11 py-2 text-sm">{t('adminGames.candy.goal.score')}</span>}
                {g.type === 'dew' && <span className="min-h-11 py-2 text-sm">{t('adminGames.candy.goal.dew')}</span>}
                {g.type === 'pods' && <span className="min-h-11 py-2 text-sm">{t('adminGames.candy.goal.pods', { n: g.count })}</span>}
                {(g.type === 'collect' || g.type === 'score') && (
                  <div className="w-32">
                    <NumberField label={t('adminGames.candy.count')} value={g.count ?? 1} min={1} max={100_000} onChange={(count) => setGoal(i, { ...g, count })} />
                  </div>
                )}
                {(g.type === 'collect' || g.type === 'score') && (
                  <Button variant="ghost" onClick={() => update({ goals: level.goals.filter((_, k) => k !== i) })}>{t('adminGames.candy.removeGoal')}</Button>
                )}
              </div>
            ))}
            <div className="flex flex-wrap gap-2">
              <Button variant="secondary" disabled={level.goals.length >= 3}
                onClick={() => update({ goals: [...level.goals, { type: 'collect', piece: PIECES.find((p, k) => k < level.types && !level.goals.some((g) => g.piece === p)) ?? 'rose', count: 12 }] })}>
                {t('adminGames.candy.addCollect')}
              </Button>
              <Button variant="secondary" disabled={level.goals.length >= 3 || level.goals.some((g) => g.type === 'score')}
                onClick={() => update({ goals: [...level.goals, { type: 'score', count: 1000 }] })}>
                {t('adminGames.candy.addScore')}
              </Button>
            </div>
          </fieldset>
        </div>
      </div>

      <div className="flex flex-wrap items-center gap-3">
        <Button variant="secondary" onClick={runCheck} disabled={check === 'running'}>{t('adminGames.candy.check')}</Button>
        <Button variant="secondary" onClick={() => setPlaying(true)}>{t('adminGames.candy.playTest')}</Button>
        <p role="status" className="text-sm">
          {check === 'running' && t('adminGames.candy.checking')}
          {check && check !== 'running' && (check.large && check.small
            ? `${check.large.ok && check.small.ok ? '✓' : '⚠'} ${t('adminGames.candy.checkResult', { large: pct(check.large), small: pct(check.small) })} ${check.large.ok && check.small.ok ? '' : t('adminGames.candy.tooHard')}`
            : t('adminGames.candy.unreadable'))}
        </p>
      </div>

      <ErrorText error={error} />
      <div className="flex items-center gap-3">
        <Button onClick={() => onSave(levels)} disabled={saving}>{t('adminGames.save')}</Button>
        {saved && <span role="status" className="text-sage-700 dark:text-sage-200">✓ {t('adminGames.saved')}</span>}
      </div>

      {checkerOn && <iframe ref={checker} title={t('adminGames.candy.checker')} src="/games/index.html?tool=check" className="h-0 w-0" aria-hidden="true" tabIndex={-1} />}
      {playing && <PlayTest level={level} lang={i18n.language === 'bn' ? 'bn' : 'en'} onClose={() => setPlaying(false)} />}
    </div>
  );
}

function NumberField({ label, value, min, max, onChange }: { label: string; value: number; min: number; max: number; onChange(v: number): void }) {
  const id = useId();
  return (
    <div className="space-y-1">
      <label htmlFor={id} className="block text-sm font-medium">{label}</label>
      <input id={id} type="number" inputMode="numeric" min={min} max={max} value={value}
        onChange={(e) => { const v = Math.round(Number(e.target.value)); if (Number.isFinite(v)) onChange(Math.min(max, Math.max(min, v))); }}
        className={inputCls} />
    </div>
  );
}

/** The garden in the real game (web embed). Nothing is logged: sessions and progress from a play test are dropped. */
function PlayTest({ level, lang, onClose }: { level: CandyLevel; lang: string; onClose(): void }) {
  const { t } = useTranslation();
  const frame = useRef<HTMLIFrameElement>(null);
  useEffect(() => {
    const onMessage = (e: MessageEvent) => {
      if (e.origin !== window.location.origin || e.source !== frame.current?.contentWindow || typeof e.data !== 'string') return;
      let msg: { type?: string; event?: string };
      try { msg = JSON.parse(e.data); } catch { return; }
      if (msg.type !== CHANNEL) return;
      if (msg.event === 'ready') {
        frame.current?.contentWindow?.postMessage(JSON.stringify({
          type: CHANNEL, event: 'init', config: { levels: [level] }, settings: null, feelingPromptsLeft: 0, progress: null, firstLaunch: false,
        }), window.location.origin);
      } else if (msg.event === 'exit') {
        onClose();
      }
    };
    window.addEventListener('message', onMessage);
    const onKey = (e: KeyboardEvent) => { if (e.key === 'Escape') onClose(); };
    window.addEventListener('keydown', onKey);
    return () => { window.removeEventListener('message', onMessage); window.removeEventListener('keydown', onKey); };
  }, [level, onClose]);
  return (
    <div role="dialog" aria-modal="true" aria-label={t('adminGames.candy.playTest')} className="fixed inset-0 z-50 flex items-center justify-center bg-ink-950/60 p-4">
      <div className="flex h-full max-h-[52rem] w-full max-w-md flex-col overflow-hidden rounded-3xl bg-white dark:bg-ink-900">
        <div className="flex items-center justify-between px-4 py-2">
          <span className="font-medium">{t('adminGames.candy.playTest')}</span>
          <Button variant="ghost" onClick={onClose}>{t('adminGames.candy.close')}</Button>
        </div>
        <iframe ref={frame} title={t('adminGames.candy.playTest')} src={`/games/index.html?game=candy_bloom&lang=${lang}&mode=levels`} className="w-full flex-1 border-0" />
      </div>
    </div>
  );
}
