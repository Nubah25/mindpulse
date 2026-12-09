/**
 * Chat benchmark: sends the 30 messages in test/fixtures/chat-eval.json (10 English, 10 Bangla script,
 * 10 Banglish/mixed) through the REAL API, exactly as the web app does (SSE), and reports p50/p95 for
 * time to first visible text and total time. Also times one crisis message (fixed safety reply).
 *
 *   npx tsx scripts/chat-bench.ts                         (live site)
 *   BENCH_API=http://localhost:4000/api/v1 npx tsx scripts/chat-bench.ts
 *
 * It signs up a throwaway account and deletes it (and all its data) at the end.
 */
import fs from 'fs';
import path from 'path';

const API = process.env.BENCH_API ?? 'https://mindpulse-care.vercel.app/api/v1';
const fixtures = JSON.parse(fs.readFileSync(path.resolve(__dirname, '../test/fixtures/chat-eval.json'), 'utf8'));
const PAUSE_MS = Number(process.env.BENCH_PAUSE_MS ?? 2500); // stay inside the free Gemini plan's per-minute limit

async function json(pathname: string, init: RequestInit & { token?: string } = {}) {
  const res = await fetch(`${API}${pathname}`, {
    ...init,
    headers: { 'content-type': 'application/json', ...(init.token && { authorization: `Bearer ${init.token}` }), ...(init.headers ?? {}) },
  });
  if (!res.ok && res.status !== 204) throw new Error(`${pathname} → ${res.status} ${await res.text()}`);
  return res.status === 204 ? null : res.json();
}

/** Sends one message over SSE; returns ms to first visible text and to the end. */
async function send(token: string, conv: string, content: string) {
  const t0 = performance.now();
  const res = await fetch(`${API}/chat/conversations/${conv}/messages`, {
    method: 'POST',
    headers: { authorization: `Bearer ${token}`, 'content-type': 'application/json', accept: 'text/event-stream' },
    body: JSON.stringify({ content }),
  });
  const reader = res.body!.pipeThrough(new TextDecoderStream()).getReader();
  let buf = '';
  let first = 0;
  let reply = '';
  let fallback = false;
  let safety = false;
  for (;;) {
    const { value, done } = await reader.read();
    if (done) break;
    buf += value;
    let i: number;
    while ((i = buf.indexOf('\n\n')) >= 0) {
      const block = buf.slice(0, i);
      buf = buf.slice(i + 2);
      const ev = /^event: (.*)$/m.exec(block)?.[1];
      const data = JSON.parse(/^data: (.*)$/m.exec(block)?.[1] ?? 'null');
      if ((ev === 'delta' || ev === 'reset') && !first) first = performance.now() - t0;
      if (ev === 'delta') reply += data.text;
      if (ev === 'done') {
        fallback = !!data.fallback;
        safety = !!data.safety;
        reply = data.assistantMessage?.content ?? reply;
      }
    }
  }
  return { firstMs: first || performance.now() - t0, totalMs: performance.now() - t0, reply, fallback, safety };
}

const pct = (xs: number[], p: number) => {
  const s = [...xs].sort((a, b) => a - b);
  return s[Math.min(s.length - 1, Math.floor((p / 100) * s.length))];
};
const sec = (ms: number) => `${(ms / 1000).toFixed(1)} s`;
const banglaShare = (s: string) => {
  const letters = [...s].filter((c) => /\p{L}|\p{M}/u.test(c));
  return letters.length ? letters.filter((c) => /[ঀ-৿]/.test(c)).length / letters.length : 0;
};

async function main() {
  const email = `bench-${Date.now()}@test.dev`;
  const reg = await json('/auth/register', {
    method: 'POST',
    body: JSON.stringify({ email, password: 'Passw0rd!x', fullName: 'Bench User', age: 22, emergencyContacts: [{ name: 'A', relation: 'Friend', phone: '+8801711111111' }], acceptedDisclaimer: true }),
  });
  const token = reg.accessToken as string;
  console.log(`bench account: ${email} (deleted at the end)`);
  const cleanup = () => json('/me/account', { method: 'DELETE', token, body: JSON.stringify({ password: 'Passw0rd!x' }) }).catch(() => undefined);
  for (const sig of ['SIGINT', 'SIGTERM'] as const) process.once(sig, () => void cleanup().finally(() => process.exit(130)));
  const rows: { group: string; msg: string; firstMs: number; totalMs: number; fallback: boolean; reply: string }[] = [];
  try {
    for (const group of ['en', 'bn', 'banglish'] as const) {
      // A fresh conversation per message keeps each measurement independent.
      for (const msg of fixtures[group] as string[]) {
        const conv = (await json('/chat/conversations', { method: 'POST', token, body: '{}' })).id;
        const r = await send(token, conv, msg);
        rows.push({ group, msg, ...r });
        console.log(`${group.padEnd(8)} first ${sec(r.firstMs).padStart(7)}  total ${sec(r.totalMs).padStart(7)}  ${r.fallback ? 'FALLBACK' : `bn ${(banglaShare(r.reply) * 100).toFixed(0)}%`.padEnd(8)}  ${msg}`);
        await new Promise((x) => setTimeout(x, PAUSE_MS));
      }
    }
    const conv = (await json('/chat/conversations', { method: 'POST', token, body: '{}' })).id;
    const crisis = await send(token, conv, (fixtures.crisis.bn as string[])[0]);
    const ok = rows.filter((r) => !r.fallback);
    console.log('\nSummary');
    console.log(`  messages: ${rows.length}, real replies: ${ok.length}, fallbacks: ${rows.length - ok.length}`);
    console.log(`  time to first visible text: p50 ${sec(pct(ok.map((r) => r.firstMs), 50))}, p95 ${sec(pct(ok.map((r) => r.firstMs), 95))}`);
    console.log(`  total reply time:           p50 ${sec(pct(ok.map((r) => r.totalMs), 50))}, p95 ${sec(pct(ok.map((r) => r.totalMs), 95))}`);
    for (const g of ['bn', 'banglish']) {
      const gs = ok.filter((r) => r.group === g);
      const english = gs.filter((r) => banglaShare(r.reply) < 0.05 && !/\b(ami|tumi|apni|valo|bhalo|kemon|lagche|kichu|korte|ektu|na)\b/i.test(r.reply)).length;
      console.log(`  ${g}: ${gs.filter((r) => banglaShare(r.reply) >= 0.9).length}/${gs.length} replies ≥90% Bangla script, ${english} English-only`);
    }
    console.log(`  crisis message (Bangla): ${sec(crisis.totalMs)}, safety message: ${crisis.safety}`);
  } finally {
    await json('/me/account', { method: 'DELETE', token, body: JSON.stringify({ password: 'Passw0rd!x' }) }).catch((e) => console.warn('cleanup failed', e));
  }
}

void main();
