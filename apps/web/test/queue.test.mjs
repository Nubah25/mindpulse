// The music player's queue: next / previous / shuffle / repeat / skip a track that won't load.
// Run: npm run test:unit -w apps/web
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { appendTracks, createQueue, current, cycleRepeat, jumpTo, next, playable, prev, skipFailed, toggleShuffle, upNext } from '../src/music/queue.ts';

const t = (id, source = 'bundled') => ({ id, source, streamUrl: source === 'youtube' ? null : `/music/${id}.mp3` });
const list = [t('a'), t('yt', 'youtube'), t('b'), t('c')];
let seed = 3;
const rnd = () => ((seed = (seed * 16807) % 2147483647) / 2147483647);

test('only playable tracks are queued (YouTube plays in its own player)', () => {
  assert.equal(playable(t('yt', 'youtube')), false);
  const q = createQueue(list, 'b');
  assert.deepEqual(q.tracks.map((x) => x.id), ['a', 'b', 'c']);
  assert.equal(current(q).id, 'b');
  assert.equal(createQueue([t('yt', 'youtube')]), null);
});

test('next and previous; the end of the queue stops unless repeat is on', () => {
  let q = createQueue(list);
  q = next(q); assert.equal(current(q).id, 'b');
  q = next(q); assert.equal(current(q).id, 'c');
  assert.equal(next(q), null);
  assert.equal(current(next({ ...q, repeat: 'all' })).id, 'a');
  assert.equal(current(prev(q)).id, 'b');
  assert.equal(current(prev(createQueue(list))).id, 'a');
  assert.equal(current(prev({ ...createQueue(list), repeat: 'all' })).id, 'c');
});

test('repeat one replays when a track ends, but a skip still moves on', () => {
  const q = { ...createQueue(list), repeat: 'one' };
  assert.equal(current(next(q, true)).id, 'a');
  assert.equal(current(next(q, false)).id, 'b');
  assert.deepEqual(['off', 'all', 'one'].map(cycleRepeat), ['all', 'one', 'off']);
});

test('shuffle keeps the current track and plays every track once; off restores the order', () => {
  let q = createQueue(list, 'b');
  q = toggleShuffle(q, rnd);
  assert.equal(current(q).id, 'b');
  assert.deepEqual([...q.order].sort(), [0, 1, 2]);
  q = toggleShuffle(next(q) ?? q, rnd);
  assert.equal(q.shuffle, false);
  assert.deepEqual(q.order, [0, 1, 2]);
  const s = createQueue(list, undefined, { shuffle: true, random: rnd });
  assert.equal(new Set(s.order).size, 3);
});

test('a track that fails to load is skipped; if all fail, playback stops', () => {
  const q = createQueue(list);
  assert.equal(current(skipFailed(q, new Set(['b']))).id, 'c');
  assert.equal(skipFailed({ ...q, repeat: 'all' }, new Set(['a', 'b', 'c'])), null);
  assert.equal(skipFailed({ ...q, pos: 2 }, new Set()), null); // last track, repeat off
});

test('provider songs queue without a stored link (it is fetched when they start); bundled ones need their file', () => {
  assert.equal(playable({ id: 'a1', source: 'audius', streamUrl: null }), true);
  assert.equal(playable({ id: 'b0', source: 'bundled', streamUrl: null }), false);
});

test('more songs join the end without repeats; the current song and order stay', () => {
  let q = createQueue([t('a'), t('b')], 'b');
  q = appendTracks(q, [t('b'), t('c'), t('yt', 'youtube'), t('d'), t('c')]);
  assert.deepEqual(q.tracks.map((x) => x.id), ['a', 'b', 'c', 'd']);
  assert.equal(current(q).id, 'b');
  assert.equal(current(next(q)).id, 'c');
  assert.equal(appendTracks(q, [t('a')]), q);
});

test('Up next lists what comes after, and a tap jumps there', () => {
  const q = createQueue([t('a'), t('b'), t('c'), t('d')], 'b');
  assert.deepEqual(upNext(q).map((x) => x.track.id), ['c', 'd']);
  assert.equal(current(jumpTo(q, upNext(q)[1].pos)).id, 'd');
  assert.equal(current(jumpTo(q, 99)).id, 'd');
});
