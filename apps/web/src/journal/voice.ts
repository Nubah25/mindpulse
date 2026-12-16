/**
 * Voice journal helpers with no browser state, so node --test can cover them.
 * A voice note is the patient's own recording: it is kept exactly as recorded and never turned into text.
 */

/** Recording formats in the order we prefer them (spec: audio/mp4, then WebM/Opus, then the browser default). */
export const PREFERRED_MIMES = ['audio/mp4', 'audio/webm;codecs=opus'] as const;

/** The first preferred format the browser can record, or undefined for the browser's own default. */
export function pickMime(isTypeSupported: (type: string) => boolean): string | undefined {
  return PREFERRED_MIMES.find((m) => {
    try {
      return isTypeSupported(m);
    } catch {
      return false;
    }
  });
}

/** The file extension that matches what was really recorded (never a WebM file called .m4a). */
export function extForMime(mime: string): 'm4a' | 'webm' | 'ogg' {
  const m = mime.toLowerCase();
  if (m.startsWith('audio/mp4') || m.startsWith('audio/aac') || m.startsWith('audio/x-m4a')) return 'm4a';
  if (m.includes('ogg')) return 'ogg';
  return 'webm';
}

/** ~60 peaks between 0 and 1 from the levels sampled while recording, for drawing only. */
export function downsamplePeaks(levels: readonly number[], n = 60): number[] {
  if (!levels.length) return [];
  const out: number[] = [];
  const size = levels.length / Math.min(n, levels.length);
  for (let i = 0; i < Math.min(n, levels.length); i++) {
    const slice = levels.slice(Math.floor(i * size), Math.max(Math.floor((i + 1) * size), Math.floor(i * size) + 1));
    const peak = Math.max(...slice);
    out.push(Math.round(Math.min(1, Math.max(0, peak)) * 1000) / 1000);
  }
  return out;
}

/** "16 Dec, 4:55 PM" in the patient's language and time zone, for "Voice note · …". */
export function noteWhen(d: Date, lang: string, timeZone?: string): string {
  const locale = lang === 'bn' ? 'bn-BD' : 'en-GB';
  const opts = timeZone ? { timeZone } : {};
  const day = d.toLocaleDateString(locale, { day: 'numeric', month: 'short', ...opts });
  const time = d.toLocaleTimeString(lang === 'bn' ? 'bn-BD' : 'en-US', { hour: 'numeric', minute: '2-digit', ...opts });
  return `${day}, ${time}`;
}

/** m:ss for a number of milliseconds. */
export function clock(ms: number): string {
  const s = Math.max(0, Math.floor(ms / 1000));
  return `${Math.floor(s / 60)}:${String(s % 60).padStart(2, '0')}`;
}

/** Wait before the next upload try: 5 s, 15 s, 45 s … up to 10 minutes. */
export function backoffMs(attempts: number): number {
  return Math.min(10 * 60_000, 5000 * 3 ** Math.max(0, attempts - 1));
}

/**
 * Whether an upload that failed with this status is worth trying again later.
 * 0 is "no answer" (offline). 422 is a recording that didn't arrive intact.
 */
export function isRetryable(status: number): boolean {
  return status === 0 || status === 401 || status === 408 || status === 422 || status === 429 || status >= 500;
}

/** Hex SHA-256 of the recorded file, so the server can prove it kept exactly these bytes. */
export async function sha256Hex(data: ArrayBuffer): Promise<string> {
  const digest = await crypto.subtle.digest('SHA-256', data);
  return [...new Uint8Array(digest)].map((b) => b.toString(16).padStart(2, '0')).join('');
}

/** A recording kept on this device until the server confirms it is saved. */
export interface PendingVoiceNote {
  clientEntryId: string;
  /** Who recorded it: it is never shown to or uploaded for another account. */
  userId: string;
  blob: Blob;
  mime: string;
  durationMs: number;
  recordedAt: string;
  sha256: string;
  title?: string;
  mood?: number;
  waveform: number[];
  attempts: number;
  /** When the next automatic try may happen (ms since epoch). */
  nextAt: number;
  /** Set when the server refused it for good (wrong type, too long…); the patient can only discard it. */
  failed?: string;
}

/** This account's waiting notes, oldest first. */
export function pendingFor<T extends Pick<PendingVoiceNote, 'userId' | 'recordedAt'>>(list: readonly T[], userId: string | undefined): T[] {
  if (!userId) return [];
  return list.filter((p) => p.userId === userId).sort((a, b) => a.recordedAt.localeCompare(b.recordedAt));
}

/** The notes due for an automatic upload try now. */
export function dueNow<T extends Pick<PendingVoiceNote, 'nextAt' | 'failed'>>(list: readonly T[], now: number): T[] {
  return list.filter((p) => !p.failed && p.nextAt <= now);
}
