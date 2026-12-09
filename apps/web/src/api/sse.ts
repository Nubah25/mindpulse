/**
 * Server-sent events reader (no dependencies, so it is unit-tested on its own). Decodes UTF-8 with a
 * STATEFUL decoder: a Bangla character is 3 bytes and a network chunk can end in the middle of one —
 * decoding each chunk separately would produce "�".
 */
export async function readSse(body: ReadableStream<BufferSource>, onEvent: (event: string, data: unknown) => void) {
  const reader = body.pipeThrough(new TextDecoderStream('utf-8')).getReader();
  let buf = '';
  for (;;) {
    const { value, done } = await reader.read();
    if (done) break;
    buf += value;
    let i: number;
    while ((i = buf.indexOf('\n\n')) >= 0) {
      const block = buf.slice(0, i);
      buf = buf.slice(i + 2);
      if (block.startsWith(':')) continue; // heartbeat comment
      const ev = /^event: (.*)$/m.exec(block)?.[1] ?? 'message';
      const data = /^data: (.*)$/m.exec(block)?.[1];
      if (data) onEvent(ev, JSON.parse(data));
    }
  }
}
