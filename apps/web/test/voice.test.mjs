// Voice journal helpers: the format we record in, the waveform, retry timing and the checksum.
// Run: npm run test:unit -w apps/web
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { backoffMs, clock, downsamplePeaks, dueNow, extForMime, isRetryable, noteWhen, pendingFor, pickMime, sha256Hex } from '../src/journal/voice.ts';

test('records in audio/mp4 when the browser can, then WebM/Opus, then the browser default', () => {
  assert.equal(pickMime((t) => t === 'audio/mp4' || t.startsWith('audio/webm')), 'audio/mp4');
  assert.equal(pickMime((t) => t.startsWith('audio/webm')), 'audio/webm;codecs=opus');
  assert.equal(pickMime(() => false), undefined);
  assert.equal(pickMime(() => { throw new Error('old browser'); }), undefined);
});

test('the file extension follows what was really recorded', () => {
  assert.equal(extForMime('audio/mp4'), 'm4a');
  assert.equal(extForMime('audio/webm;codecs=opus'), 'webm');
  assert.equal(extForMime('audio/ogg;codecs=opus'), 'ogg');
});

test('about 60 peaks between 0 and 1, never more than the samples there are', () => {
  const p = downsamplePeaks(Array.from({ length: 600 }, (_, i) => (i % 10) / 9));
  assert.equal(p.length, 60);
  assert.ok(p.every((x) => x >= 0 && x <= 1));
  assert.deepEqual(downsamplePeaks([0.2, 1.4]), [0.2, 1]);
  assert.deepEqual(downsamplePeaks([]), []);
});

test('times and default titles', () => {
  assert.equal(clock(65_400), '1:05');
  assert.equal(clock(-5), '0:00');
  const when = noteWhen(new Date('2026-12-16T10:55:00Z'), 'en', 'Asia/Dhaka');
  assert.match(when, /16 Dec, 4:55\s?PM/);
});

test('uploads are retried with growing waits, only for errors that can pass', () => {
  assert.deepEqual([1, 2, 3].map(backoffMs), [5000, 15000, 45000]);
  assert.equal(backoffMs(20), 10 * 60_000);
  for (const s of [0, 401, 408, 422, 429, 500, 503]) assert.equal(isRetryable(s), true, String(s));
  for (const s of [400, 410, 413, 415]) assert.equal(isRetryable(s), false, String(s));
});

test('waiting notes belong to the account that recorded them', () => {
  const list = [
    { userId: 'a', recordedAt: '2026-12-16T10:00:00Z', nextAt: 0 },
    { userId: 'b', recordedAt: '2026-12-16T09:00:00Z', nextAt: 0 },
    { userId: 'a', recordedAt: '2026-12-16T08:00:00Z', nextAt: 5000, failed: undefined },
  ];
  assert.deepEqual(pendingFor(list, 'a').map((p) => p.recordedAt), ['2026-12-16T08:00:00Z', '2026-12-16T10:00:00Z']);
  assert.deepEqual(pendingFor(list, undefined), []);
  assert.equal(dueNow(list, 1000).length, 2);
  assert.equal(dueNow([{ nextAt: 0, failed: 'too long' }], 1000).length, 0);
});

test('the checksum is a plain SHA-256 of the file, the same one the server computes', async () => {
  const bytes = new TextEncoder().encode('my voice');
  assert.equal(await sha256Hex(bytes.buffer), createHash('sha256').update(bytes).digest('hex'));
});
