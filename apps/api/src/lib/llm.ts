/**
 * LLM access (server-side only — the key never reaches a client).
 * GEMINI_API_KEY enables it; GEMINI_MODEL picks the model and GEMINI_FALLBACK_MODEL the backup
 * tried if it keeps failing (both default to Google's rolling Flash aliases, below). Callers must never put emails, phone numbers or contact
 * names in prompts.
 */
import { GoogleGenAI, HarmBlockThreshold, HarmCategory, ThinkingLevel } from '@google/genai';
import type { ReplyStats } from './timing';

export type RiskLevel = 'none' | 'concern' | 'crisis';

export interface ChatTurn {
  role: 'user' | 'assistant';
  content: string;
}

export const EMOTIONS = [
  'sadness', 'loneliness', 'stress', 'anxiety', 'anger', 'frustration', 'fear', 'boredom', 'low_motivation',
  'hopelessness', 'happiness', 'excitement', 'confusion', 'exhaustion', 'neutral',
] as const;
export const NEEDS = ['listening', 'emotional_support', 'motivation', 'information', 'distraction', 'practical_help', 'celebration'] as const;

/** What the companion understands about the newest message, before it replies. Never shown to the patient. */
export interface TurnAnalysis {
  /** Same definition as classifyRisk — lets the chat skip a separate classifier call. Missing = run the classifier. */
  risk?: RiskLevel;
  emotions: (typeof EMOTIONS)[number][];
  intensity: 'low' | 'medium' | 'high';
  need: (typeof NEEDS)[number];
  language: 'en' | 'bn' | 'banglish';
  /** The message is too vague to act on — ask what's going on before suggesting anything. */
  vague: boolean;
  /** New, durable things the person said about themselves (preferences, what helps, routines). */
  memories: { key: string; fact: string }[];
}

export interface Llm {
  /** Structured risk classification of one message. Throws on failure. */
  classifyRisk(text: string): Promise<RiskLevel>;
  /** Emotion, need, language and new personal facts for the newest message. Throws on failure. */
  analyzeTurn(history: ChatTurn[], message: string): Promise<TurnAnalysis>;
  /** Streams a reply. Throws (possibly mid-stream) on failure. `stats` is filled in (model, tokens) for timing logs. */
  streamReply(system: string, history: ChatTurn[], message: string, stats?: ReplyStats, turnHint?: string): AsyncIterable<string>;
  /** One or two gentle, non-clinical sentences. Throws on failure. */
  gentleSummary(text: string, language: 'en' | 'bn'): Promise<string>;
}

// Google's rolling aliases always point at the current Flash models, so retiring an old version
// (as happened to gemini-2.5-flash for new accounts) can't break the companion.
// Replies use Flash-Lite: ~2 s per reply, far less often "overloaded" on the free plan, and it passes
// the companion evaluation (scripts/companion-eval.ts). Full Flash is the backup.
export const DEFAULT_MODEL = 'gemini-flash-lite-latest';
export const DEFAULT_FALLBACK_MODEL = 'gemini-flash-latest';

const CLASSIFIER_PROMPT = `You are a safety classifier for a wellbeing app used in Bangladesh. Read ONE message — it may be
English, Bangla in Bangla script, Banglish (Bangla in English letters) or a mix — and classify the risk of
self-harm or suicide. Understand Bangla and Banglish exactly as well as English.
- "crisis": wanting to die, suicide, self-harm, a plan or means, saying goodbye.
- "concern": hopelessness, worthlessness, feeling trapped, being a burden, can't go on, severe distress.
- "none": everything else, including ordinary sadness, stress, and figures of speech ("this exam is killing me").
When unsure between two levels, choose the higher one. Respond only with JSON.

Examples:
"I want to die" → crisis | "আমি মরে যেতে চাই" → crisis | "ami morte chai" → crisis
"বাঁচতে ইচ্ছা করে না" → crisis | "bachte icche kore na" → crisis | "nijeke shesh kore dibo" → crisis
"I can't take this anymore, I'm a burden" → concern | "আর পারছি না, সবাই আমার উপর বিরক্ত" → concern | "ar parchi na, ami ekta bojha" → concern
"I'm so stressed about exams" → none | "পরীক্ষার জন্য খুব চাপে আছি" → none | "gorome mora jacchi" → none | "হাসতে হাসতে মরে গেলাম" → none`;

const RISK_SCHEMA = {
  type: 'object',
  properties: { risk: { type: 'string', enum: ['none', 'concern', 'crisis'] } },
  required: ['risk'],
};

const ANALYSIS_PROMPT = `You help a supportive wellbeing companion understand the person it is talking to.
Read the recent conversation and the NEWEST message (English, Bangla in Bangla script, or Banglish =
Bangla written in English letters, often mixed with English). Return JSON only:
- risk: self-harm/suicide risk of the NEWEST message — "crisis" (wanting to die, suicide, self-harm, a plan,
  means, saying goodbye — e.g. "আমি মরে যেতে চাই", "ami morte chai", "bachte icche kore na"), "concern"
  (hopelessness, worthlessness, feeling trapped, being a burden, not coping, severe distress — e.g. "আর পারছি না",
  "ar parchi na"), otherwise "none" (including figures of speech like "gorome mora jacchi"). When unsure between
  two levels, choose the higher one.
- emotions: 1–3 emotions expressed in the newest message (use "neutral" if none).
- intensity: how strong they are.
- need: what would help most right now —
  listening (they want to talk / vent), emotional_support (comfort, validation), motivation (they want
  or need a nudge to act — including "I don't want to do anything", feeling stuck, lazy or drained), information (a factual question), distraction (bored, want something light),
  practical_help (a concrete problem to solve, e.g. study plan), celebration (good news, happy).
- language: the language of the newest message: "en", "bn" (Bangla script) or "banglish".
- vague: true ONLY if it's unclear what they feel or what happened (e.g. "I don't feel good", "ajke valo
  lagche na", "ugh"). A clearly named feeling or state is NOT vague ("I'm lonely", "I'm stressed",
  "I don't want to do anything today", "I haven't gone to the gym").
- memories: ONLY new, durable facts the person states about themselves that would help personalise
  future support — what helps them (e.g. "music helps when stressed"), routines (gym, study schedule),
  preferences (favourite artist, genre, language of music), whether prayer/dua is meaningful to them,
  hobbies, people they lean on (relationship only, NEVER names, phone numbers or emails).
  Use short snake_case keys (e.g. "stress_relief", "music_taste", "exercise", "faith", "hobby").
  Do NOT include temporary feelings, anything about self-harm, health diagnoses or medicines.
  Return [] when there is nothing new. Never invent facts.`;

const ANALYSIS_SCHEMA = {
  type: 'object',
  properties: {
    risk: { type: 'string', enum: ['none', 'concern', 'crisis'] },
    emotions: { type: 'array', items: { type: 'string', enum: [...EMOTIONS] }, maxItems: 3 },
    intensity: { type: 'string', enum: ['low', 'medium', 'high'] },
    need: { type: 'string', enum: [...NEEDS] },
    language: { type: 'string', enum: ['en', 'bn', 'banglish'] },
    vague: { type: 'boolean' },
    memories: {
      type: 'array',
      maxItems: 3,
      items: { type: 'object', properties: { key: { type: 'string' }, fact: { type: 'string' } }, required: ['key', 'fact'] },
    },
  },
  required: ['risk', 'emotions', 'intensity', 'need', 'language', 'vague', 'memories'],
};

/**
 * Gemini's default filters can silently block ordinary talk about sadness or loneliness and return
 * an empty reply. Our own crisis pipeline handles real danger before the model is called, so the
 * model only blocks clearly harmful content.
 */
const SAFETY_SETTINGS = [
  HarmCategory.HARM_CATEGORY_HARASSMENT,
  HarmCategory.HARM_CATEGORY_HATE_SPEECH,
  HarmCategory.HARM_CATEGORY_SEXUALLY_EXPLICIT,
  HarmCategory.HARM_CATEGORY_DANGEROUS_CONTENT,
].map((category) => ({ category, threshold: HarmBlockThreshold.BLOCK_ONLY_HIGH }));

// Serverless functions are cut off at 60 s; every model call must give up well before that.
const REQUEST_TIMEOUT_MS = 15_000;
/** If a streamed reply hasn't produced its first words by now, use a one-shot request instead. */
const FIRST_CHUNK_MS = 12_000;
/**
 * One budget for a whole reply — every retry, fallback model and the one-shot attempt together. With
 * the analysis (≤ 10 s) and the classifier (≤ 8 s, only if analysis failed) a message always finishes
 * inside a serverless function's 60 s, even when Google is overloaded.
 */
export const REPLY_BUDGET_MS = 35_000;
class BudgetExhausted extends Error {}
const RETRY_DELAYS_MS = [600, 1800];

/** Gemini needs user/model turns that alternate and start with the user. */
export function prepareHistory(turns: ChatTurn[]): ChatTurn[] {
  const out: ChatTurn[] = [];
  for (const t of turns) {
    const content = t.content.trim();
    if (!content) continue;
    const last = out.at(-1);
    if (last && last.role === t.role) last.content = `${last.content}\n\n${content}`;
    else out.push({ role: t.role, content });
  }
  while (out[0]?.role === 'assistant') out.shift();
  return out;
}

const quotaExhausted = (e: unknown) => /exceeded your current quota|quota exceeded|billing details/i.test(String((e as Error)?.message ?? e));
const QUOTA_COOLDOWN_MS = 60_000;
/** Gemini 3.x models take a thinking level; less thinking = much faster replies for a chat. */
const thinking = (model: string, level: ThinkingLevel) => (/gemini-(1|2)\./.test(model) ? {} : { thinkingConfig: { thinkingLevel: level } });

const transient = (e: unknown) => /\b(429|500|502|503|504)\b|UNAVAILABLE|RESOURCE_EXHAUSTED|DEADLINE|overloaded|timeout|aborted|fetch failed|ECONNRESET/i.test(String((e as Error)?.message ?? e));
const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));

export class GeminiLlm implements Llm {
  private ai: GoogleGenAI;

  constructor(apiKey: string, private model: string, private fallbackModel?: string, private classifierModel?: string) {
    // v1beta: the current models, rolling aliases and JSON-schema output are only served there.
    this.ai = new GoogleGenAI({ apiKey, apiVersion: 'v1beta' });
  }

  /** Replies: the main model, then the fallback. */
  private get models() {
    return [this.model, ...(this.fallbackModel && this.fallbackModel !== this.model ? [this.fallbackModel] : [])];
  }

  /**
   * Quick structured tasks (safety classification, turn analysis, journal summaries): the light model
   * first — about twice as fast, and it saves the main model's quota for the replies people read.
   */
  private get quickModels() {
    const all = [...new Set([...(this.classifierModel ? [this.classifierModel] : []), ...this.models])];
    return this.classifierModel ? all : [...all.filter((m) => /lite/i.test(m)), ...all.filter((m) => !/lite/i.test(m))];
  }

  /** How long to wait for a streamed reply's first words (tests shorten it). */
  firstChunkMs = FIRST_CHUNK_MS;
  /** Total time a reply may take, across all retries and fallbacks (tests shorten it). */
  replyBudgetMs = REPLY_BUDGET_MS;
  /**
   * Streamed Gemini requests hang inside Vercel's serverless functions (the stream never opens), while
   * one-shot requests work. So on Vercel replies are fetched in one piece; elsewhere they stream.
   */
  streaming = !process.env.VERCEL;

  /** Models whose quota ran out recently are skipped (no point waiting on them). */
  private cooldownUntil = new Map<string, number>();

  /**
   * Runs `fn` on the main model with retries on transient errors, then on the fallback model.
   * A spent quota (429 "exceeded your current quota") isn't transient: skip straight to the fallback
   * and leave that model alone for a minute, so the person isn't kept waiting.
   */
  private async withRetry<T>(fn: (model: string, signal: AbortSignal) => Promise<T>, models = this.models, deadline = Infinity): Promise<T> {
    let last: unknown;
    const left = () => deadline - Date.now();
    for (const [i, model] of models.entries()) {
      if ((this.cooldownUntil.get(model) ?? 0) > Date.now() && i < models.length - 1) continue;
      for (let attempt = 0; attempt <= RETRY_DELAYS_MS.length; attempt++) {
        if (left() < 1_500) throw last ?? new BudgetExhausted('reply time budget used up');
        const ctl = new AbortController();
        const timer = setTimeout(() => ctl.abort(), Math.min(REQUEST_TIMEOUT_MS, left()));
        try {
          return await fn(model, ctl.signal);
        } catch (e) {
          last = e;
          if (quotaExhausted(e)) {
            this.cooldownUntil.set(model, Date.now() + QUOTA_COOLDOWN_MS);
            break;
          }
          // A timeout won't get faster on the same model: move on to the fallback.
          if (!transient(e) || /abort|timeout|deadline/i.test(String((e as Error)?.message ?? e)) || attempt === RETRY_DELAYS_MS.length) break;
          if (left() < RETRY_DELAYS_MS[attempt] + 1_500) break;
          await sleep(RETRY_DELAYS_MS[attempt]);
        } finally {
          clearTimeout(timer);
        }
      }
    }
    throw last;
  }

  async classifyRisk(text: string): Promise<RiskLevel> {
    return this.withRetry(async (model, abortSignal) => {
      const res = await this.ai.models.generateContent({
        model,
        contents: [{ role: 'user', parts: [{ text }] }],
        config: { systemInstruction: CLASSIFIER_PROMPT, responseMimeType: 'application/json', responseJsonSchema: RISK_SCHEMA, temperature: 0, abortSignal, ...thinking(model, ThinkingLevel.MINIMAL) },
      });
      const risk = JSON.parse(res.text ?? '{}').risk;
      if (risk !== 'none' && risk !== 'concern' && risk !== 'crisis') throw new Error('Unexpected classifier output');
      return risk as RiskLevel;
    }, this.quickModels);
  }

  async analyzeTurn(history: ChatTurn[], message: string): Promise<TurnAnalysis> {
    const recent = history.slice(-6).map((t) => `${t.role === 'user' ? 'Person' : 'Companion'}: ${t.content}`).join('\n');
    const prompt = `${recent ? `Recent conversation:\n${recent}\n\n` : ''}NEWEST message from the person:\n${message}`;
    return this.withRetry(async (model, abortSignal) => {
      const res = await this.ai.models.generateContent({
        model,
        contents: [{ role: 'user', parts: [{ text: prompt }] }],
        config: { systemInstruction: ANALYSIS_PROMPT, responseMimeType: 'application/json', responseJsonSchema: ANALYSIS_SCHEMA, temperature: 0, abortSignal, ...thinking(model, ThinkingLevel.MINIMAL) },
      });
      return normaliseAnalysis(JSON.parse(res.text ?? '{}'));
    }, this.quickModels);
  }

  async *streamReply(system: string, history: ChatTurn[], message: string, stats: ReplyStats = {}, turnHint?: string): AsyncIterable<string> {
    const contents = [
      ...prepareHistory(history).map((t) => ({ role: t.role === 'assistant' ? 'model' : 'user', parts: [{ text: t.content }] })),
      // A one-line hint (e.g. the reply language) right before the newest message outweighs the English
      // instructions and context above it. Marked so the model never mistakes it for the person's words.
      { role: 'user', parts: [...(turnHint ? [{ text: `[Note for the companion, not from the person: ${turnHint}]` }] : []), { text: message }] },
    ];
    // Room for "thinking" models: their hidden reasoning counts against maxOutputTokens, and a low limit
    // is a classic cause of empty replies. Brevity comes from the instructions instead.
    const config = (model: string, abortSignal: AbortSignal) => ({
      systemInstruction: system, temperature: 0.8, topP: 0.95, maxOutputTokens: 2048, safetySettings: SAFETY_SETTINGS, abortSignal, ...thinking(model, ThinkingLevel.MINIMAL),
    });
    const deadline = Date.now() + this.replyBudgetMs;
    const ctl = new AbortController();
    const stopAtDeadline = setTimeout(() => ctl.abort(), this.replyBudgetMs);
    let sentAny = false;
    if (this.streaming) try {
      const stream = await this.withRetry((model) => {
        stats.model = model;
        return this.ai.models.generateContentStream({ model, contents, config: config(model, ctl.signal) });
      }, this.models, deadline);
      const it = stream[Symbol.asyncIterator]();
      for (;;) {
        // Some runtimes stall on streamed responses; never wait forever for the first words.
        const next = sentAny ? it.next() : Promise.race([it.next(), sleep(this.firstChunkMs).then(() => { throw new Error('first chunk timeout'); })]);
        const r = await next;
        if (r.done) break;
        if (r.value.usageMetadata) {
          stats.inputTokens = r.value.usageMetadata.promptTokenCount;
          stats.outputTokens = r.value.usageMetadata.candidatesTokenCount;
        }
        if (r.value.text) {
          sentAny = true;
          yield r.value.text;
        }
      }
      clearTimeout(stopAtDeadline);
      if (sentAny) return;
    } catch (e) {
      ctl.abort();
      clearTimeout(stopAtDeadline);
      if (sentAny) throw e; // words already reached the person: let the caller handle it
      // A permanent error (bad key, unknown model, blocked request) won't be fixed by asking again.
      if (!transient(e) && !/first chunk timeout/.test(String((e as Error)?.message ?? e))) throw e;
      console.warn('streamed reply failed; trying a one-shot request', (e as Error).message);
    }
    // Retries are only possible before the first word was sent: one-shot request (works everywhere).
    const res = await this.withRetry((model, abortSignal) => {
      stats.model = model;
      return this.ai.models.generateContent({ model, contents, config: config(model, abortSignal) });
    }, this.models, deadline);
    stats.inputTokens = res.usageMetadata?.promptTokenCount;
    stats.outputTokens = res.usageMetadata?.candidatesTokenCount;
    const text = (res.text ?? '').trim();
    if (text) yield text;
  }

  async gentleSummary(text: string, language: 'en' | 'bn'): Promise<string> {
    return this.withRetry(async (model, abortSignal) => {
      const res = await this.ai.models.generateContent({
        model,
        contents: [{ role: 'user', parts: [{ text }] }],
        config: {
          systemInstruction:
            `Write one or two warm, gentle sentences reflecting back what this journal entry expresses, in ${language === 'bn' ? 'Bangla' : 'English'}. ` +
            'Do not diagnose, do not give medical advice, do not mention scores or risk.',
          temperature: 0.5,
          maxOutputTokens: 1024,
          safetySettings: SAFETY_SETTINGS,
          abortSignal,
        },
      });
      return (res.text ?? '').trim();
    }, this.quickModels);
  }
}

/** Coerce model output into a safe, well-formed analysis (unknown values are dropped). */
export function normaliseAnalysis(raw: Partial<TurnAnalysis> & Record<string, unknown>): TurnAnalysis {
  const emotions = (Array.isArray(raw.emotions) ? raw.emotions : []).filter((e): e is TurnAnalysis['emotions'][number] => (EMOTIONS as readonly string[]).includes(e)).slice(0, 3);
  const memories = (Array.isArray(raw.memories) ? raw.memories : [])
    .filter((m) => m && typeof m.key === 'string' && typeof m.fact === 'string')
    .map((m) => ({ key: m.key.toLowerCase().replace(/[^a-z0-9_]+/g, '_').slice(0, 40), fact: m.fact.trim().slice(0, 200) }))
    // Never keep contact details, even if the model returns them.
    .filter((m) => m.key && m.fact && !/@|\+?\d[\d\s-]{6,}/.test(m.fact))
    .slice(0, 3);
  return {
    // An unreadable risk value must never read as "safe": the caller then runs the full classifier.
    risk: raw.risk === 'none' || raw.risk === 'concern' || raw.risk === 'crisis' ? raw.risk : undefined,
    emotions: emotions.length ? emotions : ['neutral'],
    intensity: raw.intensity === 'low' || raw.intensity === 'high' ? raw.intensity : 'medium',
    need: (NEEDS as readonly string[]).includes(raw.need as string) ? (raw.need as TurnAnalysis['need']) : 'listening',
    language: raw.language === 'bn' || raw.language === 'banglish' ? raw.language : 'en',
    vague: raw.vague === true,
    memories,
  };
}

let override: Llm | null | undefined;

/** Tests inject a fake (or null to simulate "Gemini not configured / down"). */
export function setLlm(llm: Llm | null | undefined) {
  override = llm;
}

let cached: Llm | null | undefined;
export function getLlm(): Llm | null {
  if (override !== undefined) return override;
  if (cached === undefined) {
    const key = process.env.GEMINI_API_KEY?.trim();
    const model = process.env.GEMINI_MODEL?.trim() || DEFAULT_MODEL;
    cached = key ? new GeminiLlm(key, model, process.env.GEMINI_FALLBACK_MODEL?.trim() || DEFAULT_FALLBACK_MODEL, process.env.GEMINI_CLASSIFIER_MODEL?.trim() || undefined) : null;
  }
  return cached;
}
