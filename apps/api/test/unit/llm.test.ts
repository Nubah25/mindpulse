import { describe, expect, it } from 'vitest';
import { GeminiLlm, normaliseAnalysis, prepareHistory } from '../../src/lib/llm';

/** A GeminiLlm whose SDK client is replaced by a scripted fake. */
function scripted(responses: (string | Error)[], fallbackModel?: string) {
  const llm = new GeminiLlm('test-key', 'main-model', fallbackModel);
  const calls: { model: string; config: Record<string, unknown> }[] = [];
  const next = (model: string, config: Record<string, unknown>) => {
    calls.push({ model, config });
    const r = responses.shift();
    if (r instanceof Error) throw r;
    return r ?? '';
  };
  (llm as unknown as { ai: unknown }).ai = {
    models: {
      generateContent: async (req: { model: string; config: Record<string, unknown> }) => ({ text: next(req.model, req.config) }),
      generateContentStream: async (req: { model: string; config: Record<string, unknown> }) => {
        const text = next(req.model, req.config);
        return (async function* () {
          for (const word of text.split(' ')) yield { text: `${word} ` };
        })();
      },
    },
  };
  return { llm, calls };
}

const collect = async (it: AsyncIterable<string>) => {
  let s = '';
  for await (const c of it) s += c;
  return s.trim();
};

describe('Gemini integration', () => {
  it('retries a temporary failure (503) and then succeeds', async () => {
    const { llm, calls } = scripted([new Error('503 UNAVAILABLE: model overloaded'), 'That sounds hard.']);
    expect(await collect(llm.streamReply('sys', [], 'hi'))).toBe('That sounds hard.');
    expect(calls).toHaveLength(2);
  });

  it('does not retry a permanent error (e.g. a bad key)', async () => {
    const { llm, calls } = scripted([new Error('400 API key not valid')]);
    await expect(collect(llm.streamReply('sys', [], 'hi'))).rejects.toThrow('API key not valid');
    expect(calls).toHaveLength(1);
  });

  it('falls back to GEMINI_FALLBACK_MODEL when the main model keeps failing', async () => {
    const busy = () => new Error('429 RESOURCE_EXHAUSTED');
    const { llm, calls } = scripted([busy(), busy(), busy(), 'Fallback model reply'], 'backup-model');
    expect(await collect(llm.streamReply('sys', [], 'hi'))).toBe('Fallback model reply');
    expect(calls.map((c) => c.model)).toEqual(['main-model', 'main-model', 'main-model', 'backup-model']);
  });

  it('a spent quota switches to the backup model at once (no waiting), and skips that model for a minute', async () => {
    const quota = () => new Error('429 You exceeded your current quota, please check your plan and billing details');
    const { llm, calls } = scripted([quota(), 'from backup', 'again from backup'], 'backup-model');
    const t = Date.now();
    expect(await collect(llm.streamReply('sys', [], 'hi'))).toBe('from backup');
    expect(Date.now() - t).toBeLessThan(500); // no retry delays
    expect(await collect(llm.streamReply('sys', [], 'hi again'))).toBe('again from backup');
    expect(calls.map((c) => c.model)).toEqual(['main-model', 'backup-model', 'backup-model']);
  });

  it('asks current (3.x) models to think less, so a chat reply comes back fast', async () => {
    const llm3 = new GeminiLlm('k', 'gemini-flash-latest');
    const seen: Record<string, unknown>[] = [];
    (llm3 as unknown as { ai: unknown }).ai = { models: { generateContentStream: async (r: { config: Record<string, unknown> }) => { seen.push(r.config); return (async function* () { yield { text: 'ok' }; })(); } } };
    await collect(llm3.streamReply('sys', [], 'hi'));
    expect(seen[0].thinkingConfig).toEqual({ thinkingLevel: 'MINIMAL' });
    const llm25 = scripted(['ok']);
    (llm25.llm as unknown as { model: string }).model = 'gemini-2.5-flash';
    await collect(llm25.llm.streamReply('sys', [], 'hi'));
    expect(llm25.calls[0].config.thinkingConfig).toBeUndefined(); // older models don't take a level
  });

  it('a stream that stalls before its first word falls back to a one-shot request (never hangs)', async () => {
    const llm = new GeminiLlm('k', 'main-model');
    llm.firstChunkMs = 50;
    let oneShot = 0;
    (llm as unknown as { ai: unknown }).ai = {
      models: {
        generateContentStream: async () => ({ [Symbol.asyncIterator]: () => ({ next: () => new Promise(() => undefined) }) }), // stalls forever
        generateContent: async () => { oneShot++; return { text: 'Here for you.' }; },
      },
    };
    const t = Date.now();
    expect(await collect(llm.streamReply('sys', [], 'hi'))).toBe('Here for you.');
    expect(oneShot).toBe(1);
    expect(Date.now() - t).toBeLessThan(2000);
  });

  it('when Google is overloaded, a reply gives up within its time budget (never past a serverless limit)', async () => {
    const llm = new GeminiLlm('k', 'main-model', 'backup-model');
    llm.replyBudgetMs = 3_000;
    let calls = 0;
    const overloaded = async () => { calls++; throw new Error('503 UNAVAILABLE: This model is currently experiencing high demand'); };
    (llm as unknown as { ai: unknown }).ai = { models: { generateContentStream: overloaded, generateContent: overloaded } };
    const t = Date.now();
    await expect(collect(llm.streamReply('sys', [], 'hi'))).rejects.toThrow();
    expect(Date.now() - t).toBeLessThan(4_000);
    expect(calls).toBeGreaterThan(1); // it did retry while time allowed
  });

  it('on Vercel (streaming off) a reply is fetched in one piece, never via a stream', async () => {
    const llm = new GeminiLlm('k', 'main-model');
    llm.streaming = false;
    let streamed = 0;
    (llm as unknown as { ai: unknown }).ai = {
      models: {
        generateContentStream: async () => { streamed++; throw new Error('should not stream'); },
        generateContent: async () => ({ text: 'One piece.' }),
      },
    };
    expect(await collect(llm.streamReply('sys', [], 'hi'))).toBe('One piece.');
    expect(streamed).toBe(0);
  });

  it('gives replies room for "thinking" models and only blocks clearly harmful content', async () => {
    const { llm, calls } = scripted(['ok']);
    await collect(llm.streamReply('sys', [], 'hi'));
    expect(calls[0].config.maxOutputTokens).toBeGreaterThanOrEqual(2048);
    expect((calls[0].config.safetySettings as { threshold: string }[]).every((s) => s.threshold === 'BLOCK_ONLY_HIGH')).toBe(true);
  });

  it('analyzeTurn parses structured output', async () => {
    const { llm } = scripted([JSON.stringify({ emotions: ['loneliness'], intensity: 'medium', need: 'emotional_support', language: 'en', vague: false, memories: [] })]);
    expect(await llm.analyzeTurn([], "I'm feeling lonely")).toMatchObject({ emotions: ['loneliness'], need: 'emotional_support' });
  });
});

describe('prepareHistory', () => {
  it('merges same-role turns, drops empty ones, and starts with the person', () => {
    expect(
      prepareHistory([
        { role: 'assistant', content: 'Hi!' },
        { role: 'user', content: 'exam tomorrow' },
        { role: 'user', content: 'and no sleep' },
        { role: 'assistant', content: '   ' },
        { role: 'assistant', content: 'That is a lot.' },
      ]),
    ).toEqual([
      { role: 'user', content: 'exam tomorrow\n\nand no sleep' },
      { role: 'assistant', content: 'That is a lot.' },
    ]);
  });
});

describe('normaliseAnalysis', () => {
  it('keeps known values, defaults the rest, and never stores contact details as memories', () => {
    const a = normaliseAnalysis({
      emotions: ['sadness', 'made-up'] as never,
      intensity: 'extreme' as never,
      need: 'nonsense' as never,
      language: 'banglish',
      vague: true,
      memories: [
        { key: 'Stress Relief!', fact: 'Music helps when stressed' },
        { key: 'friend', fact: 'Talks to Rina at +880 1711 111111' },
        { key: 'email', fact: 'writes to me@test.dev' },
      ],
    });
    expect(a).toEqual({
      emotions: ['sadness'], intensity: 'medium', need: 'listening', language: 'banglish', vague: true,
      memories: [{ key: 'stress_relief_', fact: 'Music helps when stressed' }],
    });
  });
});
