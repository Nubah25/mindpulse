/**
 * Voice-note audio: what kind of file it really is (from its bytes, not its name), and a playback copy when the
 * original can't seek or report its length (browser recordings often can't).
 *
 * The original is never changed. A playback copy is repackaged without re-encoding (`ffmpeg -c copy`), so the voice is
 * exactly the same; it is a separate file, and Download always gives the original. If ffmpeg isn't available or the
 * copy fails, the entry is still saved and plays wherever its original format is supported.
 */
import { execFile } from 'child_process';
import { randomUUID } from 'crypto';
import fs from 'fs/promises';
import os from 'os';
import path from 'path';
import ffmpegPath from 'ffmpeg-static';

export interface AudioKind {
  mime: 'audio/mp4' | 'audio/webm' | 'audio/ogg';
  ext: 'm4a' | 'webm' | 'ogg';
}

/** Recognises MP4/M4A (`ftyp`), WebM/Matroska (EBML) and Ogg by their first bytes. */
export function sniffAudio(b: Buffer): AudioKind | null {
  if (b.length < 16) return null;
  if (b.subarray(4, 8).toString('latin1') === 'ftyp') {
    const brand = b.subarray(8, 12).toString('latin1');
    // Video-only or image brands aren't recordings.
    if (/^(heic|heix|avif|mif1|qt {2})/.test(brand)) return null;
    return { mime: 'audio/mp4', ext: 'm4a' };
  }
  if (b[0] === 0x1a && b[1] === 0x45 && b[2] === 0xdf && b[3] === 0xa3) return { mime: 'audio/webm', ext: 'webm' };
  if (b.subarray(0, 4).toString('latin1') === 'OggS') return { mime: 'audio/ogg', ext: 'ogg' };
  return null;
}

/** Top-level MP4 boxes; a `moof` means a fragmented file (Chrome's audio/mp4), which can lack an index. */
function isFragmentedMp4(b: Buffer) {
  let i = 0;
  while (i + 8 <= b.length) {
    const size = b.readUInt32BE(i);
    const type = b.subarray(i + 4, i + 8).toString('latin1');
    if (type === 'moof') return true;
    if (size < 8) return false;
    i += size;
  }
  return false;
}

/** Whether this original needs a playback copy: browser WebM/Ogg (no duration or cues) and fragmented MP4. */
export const needsPlaybackCopy = (b: Buffer, kind: AudioKind) => kind.mime !== 'audio/mp4' || isFragmentedMp4(b);

const run = (args: string[]) =>
  new Promise<void>((resolve, reject) => {
    execFile(ffmpegPath as unknown as string, args, { timeout: 20_000, windowsHide: true }, (err) => (err ? reject(err) : resolve()));
  });

/**
 * Repackages the recording (no re-encoding) so it has a duration and a seek index. Returns the copy and its kind, or
 * null if it couldn't be made. Temporary files are removed either way.
 */
export async function makePlaybackCopy(b: Buffer, kind: AudioKind): Promise<{ bytes: Buffer; kind: AudioKind } | null> {
  if (!ffmpegPath) return null;
  const dir = await fs.mkdtemp(path.join(os.tmpdir(), 'mp-audio-'));
  const input = path.join(dir, `${randomUUID()}.${kind.ext}`);
  const out: AudioKind = kind.mime === 'audio/mp4' ? kind : { mime: 'audio/webm', ext: 'webm' };
  const output = path.join(dir, `${randomUUID()}.${out.ext}`);
  try {
    await fs.writeFile(input, b);
    const container = out.mime === 'audio/mp4' ? ['-f', 'mp4', '-movflags', '+faststart'] : ['-f', 'webm'];
    await run(['-hide_banner', '-loglevel', 'error', '-y', '-i', input, '-map', '0:a:0', '-c', 'copy', ...container, output]);
    const bytes = await fs.readFile(output);
    return bytes.length > 0 ? { bytes, kind: out } : null;
  } catch {
    return null;
  } finally {
    await fs.rm(dir, { recursive: true, force: true }).catch(() => undefined);
  }
}

/** ~60 peaks between 0 and 1, for drawing. Anything else is dropped. */
export function cleanWaveform(raw: unknown): number[] | null {
  let v = raw;
  if (typeof v === 'string') {
    try {
      v = JSON.parse(v);
    } catch {
      return null;
    }
  }
  if (!Array.isArray(v) || v.length === 0 || v.length > 200) return null;
  if (!v.every((x) => typeof x === 'number' && Number.isFinite(x))) return null;
  return v.map((x: number) => Math.round(Math.min(1, Math.max(0, x)) * 1000) / 1000);
}
