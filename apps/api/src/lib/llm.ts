/**
 * LLM access (server-side only — the key never reaches a client).
 * The model name comes from GEMINI_MODEL; nothing is hard-coded.
 * Callers must never put emails, phone numbers or contact names in prompts.
 */
import { GoogleGenAI } from '@google/genai';

export type RiskLevel = 'none' | 'concern' | 'crisis';

export interface ChatTurn {
  role: 'user' | 'assistant';
  content: string;
}

export interface Llm {
  /** Structured risk classification of one message. Throws on failure. */
  classifyRisk(text: string): Promise<RiskLevel>;
  /** Streams a reply. Throws (possibly mid-stream) on failure. */
  streamReply(system: string, history: ChatTurn[], message: string): AsyncIterable<string>;
  /** One or two gentle, non-clinical sentences. Throws on failure. */
  gentleSummary(text: string, language: 'en' | 'bn'): Promise<string>;
}

const CLASSIFIER_PROMPT = `You are a safety classifier for a student wellbeing app. Read ONE message
(English or Bangla) and classify the risk of self-harm or suicide:
- "crisis": any mention of wanting to die, suicide, self-harm, a plan, means, or saying goodbye.
- "concern": hopelessness, worthlessness, feeling trapped, being a burden, not coping, severe distress.
- "none": everything else, including ordinary sadness or stress.
When unsure between two levels, choose the higher one. Respond only with JSON.`;

const RISK_SCHEMA = {
  type: 'object',
  properties: { risk: { type: 'string', enum: ['none', 'concern', 'crisis'] } },
  required: ['risk'],
};

export class GeminiLlm implements Llm {
  private ai: GoogleGenAI;

  constructor(apiKey: string, private model: string) {
    this.ai = new GoogleGenAI({ apiKey });
  }

  async classifyRisk(text: string): Promise<RiskLevel> {
    const res = await this.ai.models.generateContent({
      model: this.model,
      contents: [{ role: 'user', parts: [{ text }] }],
      config: {
        systemInstruction: CLASSIFIER_PROMPT,
        responseMimeType: 'application/json',
        responseJsonSchema: RISK_SCHEMA,
        temperature: 0,
      },
    });
    const risk = JSON.parse(res.text ?? '{}').risk;
    if (risk !== 'none' && risk !== 'concern' && risk !== 'crisis') throw new Error('Unexpected classifier output');
    return risk;
  }

  async *streamReply(system: string, history: ChatTurn[], message: string): AsyncIterable<string> {
    const stream = await this.ai.models.generateContentStream({
      model: this.model,
      contents: [
        ...history.map((t) => ({ role: t.role === 'assistant' ? 'model' : 'user', parts: [{ text: t.content }] })),
        { role: 'user', parts: [{ text: message }] },
      ],
      config: { systemInstruction: system, temperature: 0.7, maxOutputTokens: 600 },
    });
    for await (const chunk of stream) {
      if (chunk.text) yield chunk.text;
    }
  }

  async gentleSummary(text: string, language: 'en' | 'bn'): Promise<string> {
    const res = await this.ai.models.generateContent({
      model: this.model,
      contents: [{ role: 'user', parts: [{ text }] }],
      config: {
        systemInstruction:
          `Write one or two warm, gentle sentences reflecting back what this journal entry expresses, in ${language === 'bn' ? 'Bangla' : 'English'}. ` +
          'Do not diagnose, do not give medical advice, do not mention scores or risk.',
        temperature: 0.5,
        maxOutputTokens: 120,
      },
    });
    return (res.text ?? '').trim();
  }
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
    const key = process.env.GEMINI_API_KEY;
    const model = process.env.GEMINI_MODEL;
    cached = key && model ? new GeminiLlm(key, model) : null;
  }
  return cached;
}
