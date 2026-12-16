import { useState, type ReactNode } from 'react';
import { useQuery } from '@tanstack/react-query';
import { api, call } from '../../api/client';
import { Card, ErrorText, PageTitle, Segmented, Spinner, cx } from '../../components/ui';
import { GameLogo } from '../../games/GameLogo';

type Days = '7' | '30' | '90';
const HIDDEN = 'Fewer than 10 people';

const num = (n: number | null | undefined) => (n == null ? null : n.toLocaleString());
const pct = (n: number | null | undefined) => (n == null ? null : `${Math.round(n * 100)}%`);

/** Anonymised analytics (spec §8): aggregates only; anything resting on < 10 people is hidden. */
export function Analytics() {
  const [days, setDays] = useState<Days>('30');
  const q = useQuery({ queryKey: ['admin', 'analytics', days], queryFn: () => call(api.GET('/admin/analytics', { params: { query: { days: Number(days) as 7 | 30 | 90 } } })) });
  const a = q.data;
  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-end justify-between gap-4">
        <PageTitle subtitle="Aggregates across all patients. Any number that rests on fewer than 10 people is hidden, and nothing here can be traced to one person.">Analytics</PageTitle>
        <div className="w-72">
          <Segmented<Days> label="Period" value={days} onChange={setDays} options={[{ value: '7', label: '7 days' }, { value: '30', label: '30 days' }, { value: '90', label: '90 days' }]} />
        </div>
      </div>
      <ErrorText error={q.error} />
      {q.isPending ? <Spinner /> : a && (
        <>
          <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
            <Stat label="Active patients" value={num(a.activeUsers)} hint={a.patients != null ? `of ${a.patients} onboarded` : undefined} />
            <Stat label="Weekly Progress completion" value={pct(a.weeklyCompletion)} hint="of weeks people were due" />
            <Stat label="Chatbot messages" value={num(a.chatbot?.messages)} hint={a.chatbot ? `${a.chatbot.users} people · ${a.chatbot.flagged} flagged` : undefined} />
            <Stat label="Game sessions" value={num(sumKnown(a.games.map((g) => g.sessions)))} hint="games with 10+ players" />
          </div>

          <div className="grid gap-4 xl:grid-cols-2">
            <Card className="space-y-4">
              <h2 className="font-semibold">Risk bands <span className="font-normal text-ink-500">· each person’s latest day</span></h2>
              {a.riskBands ? <Bands b={a.riskBands} /> : <p className="text-ink-500">{HIDDEN}.</p>}
            </Card>
            <Card className="space-y-4">
              <h2 className="font-semibold">Weekly Progress answers per week</h2>
              <WeekBars weeks={a.weeks} />
            </Card>
            <Card className="space-y-4">
              <h2 className="font-semibold">Weekly Progress bands <span className="font-normal text-ink-500">· each person’s latest week (patterns, not a diagnosis)</span></h2>
              {a.weeklyBands ? <Bands b={a.weeklyBands} /> : <p className="text-ink-500">{HIDDEN}.</p>}
            </Card>
          </div>

          <Card className="space-y-3">
            <h2 className="font-semibold">Music <span className="font-normal text-ink-500">· listening sessions by mood</span></h2>
            {a.music ? (
              <>
                <div className="grid gap-3 sm:grid-cols-3">
                  <p><span className="block text-2xl font-semibold">{num(a.music.sessions)}</span><span className="text-sm text-ink-500">sessions</span></p>
                  <p><span className="block text-2xl font-semibold">{pct(a.music.improvedRate) ?? '—'}</span><span className="text-sm text-ink-500">felt better after (of answered)</span></p>
                  <p><span className="block text-2xl font-semibold">{pct(a.music.fallbackRate)}</span><span className="text-sm text-ink-500">served from bundled tracks</span></p>
                </div>
                <table className="w-full text-left text-sm">
                  <thead className="text-ink-500"><tr><th className="py-2 font-medium">Mood</th><th className="py-2 text-right font-medium">Sessions</th></tr></thead>
                  <tbody>
                    {a.music.moods.map((m) => (
                      <tr key={m.mood} className="border-t border-sand-200 dark:border-ink-700"><td className="py-2 capitalize">{m.mood}</td><Cell v={num(m.sessions)} /></tr>
                    ))}
                  </tbody>
                </table>
              </>
            ) : <p className="text-ink-500">{HIDDEN}.</p>}
          </Card>

          <Card className="space-y-3">
            <h2 className="font-semibold">Game usage</h2>
            <table className="w-full text-left text-sm">
              <thead className="text-ink-500">
                <tr><th className="py-2 font-medium">Game</th><th className="py-2 text-right font-medium">Players</th><th className="py-2 text-right font-medium">Sessions</th><th className="py-2 text-right font-medium">Finished</th></tr>
              </thead>
              <tbody>
                {a.games.map((g) => (
                  <tr key={g.gameId} className="border-t border-sand-200 dark:border-ink-700">
                    <td className="py-2"><span className="flex items-center gap-2"><GameLogo id={g.gameId} size={32} />{g.title}</span></td>
                    <Cell v={num(g.players)} /><Cell v={num(g.sessions)} /><Cell v={pct(g.completionRate)} />
                  </tr>
                ))}
              </tbody>
            </table>
            {(() => {
              const fs = a.games.find((g) => g.gameId === 'fresh_slash');
              if (!fs || fs.avgFrustrationDelta === undefined) return null;
              const d = fs.avgFrustrationDelta;
              return (
                <p className="text-sm" data-testid="fresh-slash-delta">
                  Fresh Slash, Release: average change in “how frustrated or tense” after a round:{' '}
                  <strong>{d == null ? '—' : `${d > 0 ? '+' : d < 0 ? '−' : ''}${Math.abs(d).toFixed(1)}`}</strong>
                  <span className="text-ink-500"> (1–5 scale; below zero is calmer)</span>
                </p>
              );
            })()}
            <p className="text-xs text-ink-500">“—” = fewer than 10 players in this period.</p>
          </Card>
        </>
      )}
    </div>
  );
}

const sumKnown = (xs: (number | null)[]) => {
  const known = xs.filter((x): x is number => x != null);
  return known.length ? known.reduce((s, x) => s + x, 0) : null;
};

function Stat({ label, value, hint }: { label: string; value: string | null; hint?: string }) {
  return (
    <Card>
      <p className="text-sm text-ink-500">{label}</p>
      {value == null ? <p className="mt-2 text-lg text-ink-500">{HIDDEN}</p> : <p className="mt-1 text-3xl font-semibold tabular-nums text-sage-800 dark:text-sage-100">{value}</p>}
      {value != null && hint && <p className="mt-1 text-xs text-ink-500">{hint}</p>}
    </Card>
  );
}

function Cell({ v }: { v: string | null }) {
  return <td className={cx('py-2 text-right tabular-nums', v == null && 'text-ink-500')}>{v ?? '—'}</td>;
}

const BAND_STYLE = { low: ['A good stretch', 'bg-sage-300'], moderate: ['Steady', 'bg-sand-300'], high: ['A tougher day', 'bg-rose-200'] } as const;

function Bands({ b }: { b: { low: number | null; moderate: number | null; high: number | null; total: number } }) {
  const keys = ['low', 'moderate', 'high'] as const;
  return (
    <div className="space-y-3">
      <div className="flex h-4 gap-[2px] overflow-hidden rounded-full bg-sand-100 dark:bg-ink-900" role="img" aria-label="Risk band distribution">
        {keys.map((k) => b[k] != null && <div key={k} className={BAND_STYLE[k][1]} style={{ width: `${(b[k]! / b.total) * 100}%` }} title={`${BAND_STYLE[k][0]}: ${b[k]}`} />)}
      </div>
      <ul className="grid grid-cols-3 gap-2 text-sm">
        {keys.map((k) => (
          <li key={k}>
            <span className="flex items-center gap-2"><span aria-hidden className={cx('h-3 w-3 rounded-full', BAND_STYLE[k][1])} />{BAND_STYLE[k][0]}</span>
            <span className="font-semibold tabular-nums">{b[k] ?? '< 10'}</span>
          </li>
        ))}
      </ul>
      <p className="text-xs text-ink-500">{b.total} people with a score in this period. Bands under 10 people are not drawn.</p>
    </div>
  );
}

function WeekBars({ weeks }: { weeks: { weekStart: string; activeUsers: number | null; weeklyProgress: number | null }[] }): ReactNode {
  if (!weeks.length) return <p className="text-ink-500">No Weekly Progress answers in this period.</p>;
  const max = Math.max(1, ...weeks.map((w) => w.weeklyProgress ?? 0));
  const label = (d: string) => new Date(d).toLocaleDateString(undefined, { day: 'numeric', month: 'short' });
  return (
    <>
      <div className="flex h-40 items-end gap-2" role="img" aria-label="Weekly Progress answers per week">
        {weeks.map((w) => (
          <div key={w.weekStart} className="group relative flex h-full flex-1 flex-col justify-end">
            {w.weeklyProgress == null ? (
              <div className="h-1 rounded-t bg-sand-200 dark:bg-ink-700" />
            ) : (
              <div className="rounded-t-[4px] bg-sage-500 transition group-hover:bg-sage-700" style={{ height: `${Math.max(3, (w.weeklyProgress / max) * 100)}%` }} />
            )}
            <div className="pointer-events-none absolute bottom-full left-1/2 z-10 mb-1 hidden -translate-x-1/2 whitespace-nowrap rounded-lg bg-ink-900 px-2 py-1 text-xs text-white group-hover:block">
              Week of {label(w.weekStart)}: {w.weeklyProgress == null ? HIDDEN : `${w.weeklyProgress} answers · ${w.activeUsers} people`}
            </div>
          </div>
        ))}
      </div>
      <div className="flex gap-2 text-xs text-ink-500">{weeks.map((w) => <span key={w.weekStart} className="flex-1 text-center">{label(w.weekStart)}</span>)}</div>
      <table className="sr-only">
        <caption>Weekly Progress answers per week</caption>
        <tbody>{weeks.map((w) => <tr key={w.weekStart}><th scope="row">{w.weekStart}</th><td>{w.weeklyProgress ?? HIDDEN}</td></tr>)}</tbody>
      </table>
    </>
  );
}
