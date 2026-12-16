// Drafts of game sessions still being played: a session isn't lost if the tab is closed or crashes.
// Run: npm run test:unit -w apps/web
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { ORPHAN_AFTER_MS, addToQueue, dropDraft, isOrphan, putDraft, takeDrafts } from '../src/games/drafts.ts';

const item = (clientId, completed = false) => ({ clientId, gameId: 'mindword', completed, metrics: {} });

test('the latest checkpoint replaces the earlier one; the finished session drops its draft', () => {
  let d = putDraft({}, item('a'), 'tab1', 1000);
  d = putDraft(d, { ...item('a'), metrics: { words: 2 } }, 'tab1', 16_000);
  assert.equal(Object.keys(d).length, 1);
  assert.deepEqual(d.a.item.metrics, { words: 2 });
  assert.equal(d.a.savedAt, 16_000);
  assert.deepEqual(dropDraft(d, 'a'), {});
});

test('only another page’s draft that has gone quiet is an orphan (a background tab is slow, not gone)', () => {
  const now = 10 * 60_000;
  assert.equal(isOrphan({ item: item('a'), page: 'tab1', savedAt: 0 }, 'tab1', now), false); // this page is alive
  assert.equal(isOrphan({ item: item('a'), page: 'tab2', savedAt: now - 60_000 }, 'tab1', now), false); // still checking in
  assert.equal(isOrphan({ item: item('a'), page: 'tab2', savedAt: now - ORPHAN_AFTER_MS - 1 }, 'tab1', now), true);
});

test('orphans go to the queue; a finished session already queued under the same id is kept, not the draft', () => {
  const now = 10 * 60_000;
  let d = putDraft({}, item('old'), 'closed-tab', 0);
  d = putDraft(d, item('done'), 'closed-tab', 0);
  d = putDraft(d, item('live'), 'this-tab', now);
  const [orphans, kept] = takeDrafts(d, (x) => isOrphan(x, 'this-tab', now));
  assert.deepEqual(orphans.map((i) => i.clientId).sort(), ['done', 'old']);
  assert.deepEqual(Object.keys(kept), ['live']);
  const queue = addToQueue([item('done', true)], orphans);
  assert.deepEqual(queue.map((i) => [i.clientId, i.completed]), [['done', true], ['old', false]]);
});
