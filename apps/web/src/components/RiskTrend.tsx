import { useEffect, useState } from 'react';
import { Line, LineChart, ReferenceLine, ResponsiveContainer, Tooltip, XAxis, YAxis } from 'recharts';
import { useTranslation } from 'react-i18next';
import type { Schemas } from '../api/client';

type Day = Schemas['RiskDay'];

// Validated with the dataviz palette script (chroma ≥ 0.1, contrast ≥ 3:1 on the card surface).
const LINE = { light: '#00897b', dark: '#3fbfa8' };
const INK = { light: '#5b6670', dark: '#b8c0c8' }; // text tokens for axes/labels, never the series colour
const GRID = { light: '#ece6da', dark: '#2a323a' };

function useDark() {
  const [dark, setDark] = useState(() => document.documentElement.classList.contains('dark'));
  useEffect(() => {
    const obs = new MutationObserver(() => setDark(document.documentElement.classList.contains('dark')));
    obs.observe(document.documentElement, { attributes: true, attributeFilter: ['class'] });
    return () => obs.disconnect();
  }, []);
  return dark;
}

/**
 * 30-day trend of the daily index. Patients never see the number: the y-axis
 * shows band names and the tooltip shows the date and soft label only.
 */
export function RiskTrend({ days }: { days: Day[] }) {
  const { t, i18n } = useTranslation();
  const mode = useDark() ? 'dark' : 'light';
  const fmt = (d: string) => new Date(`${d}T00:00:00`).toLocaleDateString(i18n.language === 'bn' ? 'bn-BD' : 'en-GB', { day: 'numeric', month: 'short' });
  const label = (band: string) => t(`risk.labels.${band}`);

  const TooltipBody = ({ active, payload }: { active?: boolean; payload?: ReadonlyArray<{ payload: Day }> }) => {
    if (!active || !payload?.length) return null;
    const d = payload[0].payload;
    return (
      <div className="rounded-xl bg-white px-3 py-2 text-sm shadow-md ring-1 ring-sand-200 dark:bg-ink-950 dark:ring-ink-700">
        <div className="text-ink-500">{fmt(d.date)}</div>
        <div className="font-medium text-ink-900 dark:text-sand-100">{label(d.band)}</div>
      </div>
    );
  };

  return (
    <figure>
      <figcaption className="mb-2 text-sm text-ink-500">{t('risk.chartLabel')}</figcaption>
      <div aria-hidden className="h-56">
        <ResponsiveContainer width="100%" height="100%">
          <LineChart data={days} margin={{ top: 8, right: 12, bottom: 0, left: 0 }} accessibilityLayer={false}>
            {/* Band boundaries are the only horizontal guides: low | moderate at 40, moderate | high at 70. */}
            <ReferenceLine y={40} stroke={GRID[mode]} strokeDasharray="4 4" />
            <ReferenceLine y={70} stroke={GRID[mode]} strokeDasharray="4 4" />
            <XAxis dataKey="date" tickFormatter={fmt} tick={{ fill: INK[mode], fontSize: 12 }} axisLine={false} tickLine={false} minTickGap={28} />
            <YAxis
              domain={[0, 100]}
              ticks={[20, 55, 85]}
              tickFormatter={(v: number) => label(v < 40 ? 'low' : v < 70 ? 'moderate' : 'high')}
              tick={{ fill: INK[mode], fontSize: 12 }}
              axisLine={false}
              tickLine={false}
              width={104}
            />
            <Tooltip content={<TooltipBody />} cursor={{ stroke: INK[mode], strokeWidth: 1 }} />
            <Line
              type="monotone"
              dataKey="score"
              stroke={LINE[mode]}
              strokeWidth={2}
              dot={false}
              activeDot={{ r: 5, strokeWidth: 2, stroke: mode === 'dark' ? '#1d2329' : '#ffffff', fill: LINE[mode] }}
              isAnimationActive={false}
            />
          </LineChart>
        </ResponsiveContainer>
      </div>
      {/* Table view for screen readers (and anyone who prefers text). */}
      <table className="sr-only">
        <caption>{t('risk.chartLabel')}</caption>
        <tbody>
          {days.map((d) => (
            <tr key={d.date}><th scope="row">{fmt(d.date)}</th><td>{label(d.band)}</td></tr>
          ))}
        </tbody>
      </table>
    </figure>
  );
}
