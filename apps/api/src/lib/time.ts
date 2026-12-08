/** Local hour (0–23) and date (YYYY-MM-DD) in an IANA time zone. */
export function localParts(tz: string, at: Date = new Date()) {
  let parts: Intl.DateTimeFormatPart[];
  try {
    parts = new Intl.DateTimeFormat('en-CA', {
      timeZone: tz, year: 'numeric', month: '2-digit', day: '2-digit', hour: '2-digit', minute: '2-digit', hourCycle: 'h23',
    }).formatToParts(at);
  } catch {
    return localParts('Asia/Dhaka', at);
  }
  const get = (t: string) => parts.find((p) => p.type === t)!.value;
  return { hour: Number(get('hour')), minute: Number(get('minute')), date: `${get('year')}-${get('month')}-${get('day')}` };
}

/** A YYYY-MM-DD string as a UTC-midnight Date (how @db.Date columns are stored). */
export const dateOnly = (ymd: string) => new Date(`${ymd}T00:00:00.000Z`);

export const addDays = (d: Date, n: number) => new Date(d.getTime() + n * 86_400_000);

export const ymd = (d: Date) => d.toISOString().slice(0, 10);

/** Hours from bedtime to wake-up (both "HH:mm", local), crossing midnight: 23:30 → 07:00 = 7.5. */
export function sleepHoursBetween(bedtime: string, wakeTime: string) {
  const mins = (t: string) => Number(t.slice(0, 2)) * 60 + Number(t.slice(3, 5));
  const diff = (mins(wakeTime) - mins(bedtime) + 24 * 60) % (24 * 60);
  return Math.round((diff / 60) * 2) / 2; // nearest half hour
}
