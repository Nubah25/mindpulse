// UTF-8 stream decoding: a Bangla reply split at EVERY byte offset must reassemble exactly (no "�").
// Run: npm run test:unit -w apps/web   (Node's built-in runner; strips the TypeScript types)
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readSse } from '../src/api/sse.ts';

const reply = 'পরীক্ষার আগে এমন stress লাগাটা খুব স্বাভাবিক। র‍্যাংকিং নিয়ে চিন্তা করবেন না — একটা একটা করে দেখি।';
const sse = `: ping\n\nevent: delta\ndata: ${JSON.stringify({ text: reply.slice(0, 20) })}\n\nevent: delta\ndata: ${JSON.stringify({ text: reply.slice(20) })}\n\nevent: done\ndata: {"ok":true}\n\n`;
const bytes = new TextEncoder().encode(sse);

/** A stream that delivers `bytes` in two chunks split at `at`. */
const split = (at) => new ReadableStream({ start(c) { c.enqueue(bytes.slice(0, at)); c.enqueue(bytes.slice(at)); c.close(); } });

test('a Bangla reply split at every byte offset reassembles exactly', async () => {
  for (let at = 1; at < bytes.length; at++) {
    let text = '';
    const events = [];
    await readSse(split(at), (ev, data) => { events.push(ev); if (ev === 'delta') text += data.text; });
    assert.equal(text, reply, `split at byte ${at}`);
    assert.ok(!text.includes('�'));
    assert.deepEqual(events, ['delta', 'delta', 'done']); // the heartbeat comment is ignored
  }
});
