import { afterAll, describe, expect, it } from 'vitest';
import fs from 'fs';
import os from 'os';
import path from 'path';
import { localDiskStorage } from '../../src/lib/storage';
import { cleanWaveform, needsPlaybackCopy, sniffAudio } from '../../src/lib/audio';

const root = fs.mkdtempSync(path.join(os.tmpdir(), 'mp-storage-'));
afterAll(() => fs.rmSync(root, { recursive: true, force: true }));
const fixture = (name: string) => fs.readFileSync(path.join(__dirname, '../fixtures/audio', name));

describe('local disk storage (docker / dev)', () => {
  const store = localDiskStorage(root);

  it('gives back exactly the bytes it was given, encrypted on disk', async () => {
    const audio = fixture('note.m4a');
    await store.put('journal/u1/a.m4a', audio, { mimeType: 'audio/mp4', userId: 'u1' });
    const got = await store.get('journal/u1/a.m4a');
    expect(Buffer.compare(got!, audio)).toBe(0);
    const onDisk = fs.readFileSync(path.join(root, 'journal/u1/a.m4a'));
    expect(onDisk.includes(audio.subarray(0, 64))).toBe(false);
    expect(fs.readdirSync(path.join(root, 'journal/u1'))).toEqual(['a.m4a']); // no temp file left behind
  });

  it('a missing file is null, and deleting twice is fine', async () => {
    expect(await store.get('journal/u1/none.m4a')).toBeNull();
    await store.put('journal/u1/b.m4a', Buffer.from('x'), { mimeType: 'audio/mp4', userId: 'u1' });
    await store.delete('journal/u1/b.m4a');
    await store.delete('journal/u1/b.m4a');
    expect(await store.get('journal/u1/b.m4a')).toBeNull();
  });

  it('refuses keys that point outside its folder', async () => {
    await expect(store.put('../escape.m4a', Buffer.from('x'), { mimeType: 'audio/mp4', userId: null })).rejects.toThrow(/Invalid storage key/);
    await expect(store.get('journal/../../escape.m4a')).rejects.toThrow(/Invalid storage key/);
  });
});

describe('audio checks', () => {
  it('knows recordings by their bytes, not their name', () => {
    expect(sniffAudio(fixture('note.m4a'))).toMatchObject({ mime: 'audio/mp4', ext: 'm4a' });
    expect(sniffAudio(fixture('note.webm'))).toMatchObject({ mime: 'audio/webm', ext: 'webm' });
    expect(sniffAudio(Buffer.from('%PDF-1.7 not audio'))).toBeNull();
  });

  it('only browser recordings need a playback copy; a phone m4a plays as it is', () => {
    expect(needsPlaybackCopy(fixture('note.m4a'), sniffAudio(fixture('note.m4a'))!)).toBe(false);
    expect(needsPlaybackCopy(fixture('note-fragmented.mp4'), sniffAudio(fixture('note-fragmented.mp4'))!)).toBe(true);
    expect(needsPlaybackCopy(fixture('note.webm'), sniffAudio(fixture('note.webm'))!)).toBe(true);
  });

  it('keeps a clean waveform and drops anything odd', () => {
    expect(cleanWaveform('[0.2, 1.5, -1]')).toEqual([0.2, 1, 0]);
    expect(cleanWaveform('not json')).toBeNull();
    expect(cleanWaveform(['a'])).toBeNull();
    expect(cleanWaveform(new Array(500).fill(0.1))).toBeNull();
  });
});
