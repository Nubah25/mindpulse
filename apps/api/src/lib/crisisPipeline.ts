/**
 * Crisis pipeline (spec §7.4, §9). Runs on the server for every free-text input:
 * chat messages, journal text and transcripts, and game free text.
 *   1. keyword match (EN + BN, normalised)
 *   2. LLM classifier with structured JSON output
 * The higher of the two wins. If the classifier is unavailable the keyword
 * result stands — the pipeline never fails open silently; `classifier` reports why.
 */
import { prisma } from './prisma';
import { matchCrisisKeywords, type KeywordRow } from './crisis';
import { getLlm, type RiskLevel } from './llm';

const RANK: Record<RiskLevel, number> = { none: 0, concern: 1, crisis: 2 };
const KEYWORD_TTL_MS = 60_000;
let keywordCache: { rows: KeywordRow[]; at: number } | null = null;

export function invalidateKeywordCache() {
  keywordCache = null;
}

async function keywords(): Promise<KeywordRow[]> {
  if (!keywordCache || Date.now() - keywordCache.at > KEYWORD_TTL_MS) {
    const rows = await prisma.crisisKeyword.findMany({ select: { phrase: true, language: true, severity: true } });
    keywordCache = { rows, at: Date.now() };
  }
  return keywordCache.rows;
}

export interface CrisisAssessment {
  level: RiskLevel;
  keyword: { level: RiskLevel; matched: string[] };
  classifier: RiskLevel | 'unavailable' | 'error';
}

/**
 * `precomputed`: a classifier verdict the caller already has (the chat's turn analysis returns one, saving
 * a model call). Keyword matching always runs; without a valid precomputed verdict the classifier is called.
 */
export async function assessText(text: string, precomputed?: RiskLevel | null): Promise<CrisisAssessment> {
  const keyword = matchCrisisKeywords(text, await keywords());
  let classifier: CrisisAssessment['classifier'] = 'unavailable';
  const llm = getLlm();
  if (precomputed === 'none' || precomputed === 'concern' || precomputed === 'crisis') {
    classifier = precomputed;
  } else if (llm && text.trim()) {
    try {
      classifier = await withTimeout(llm.classifyRisk(text), 8_000);
    } catch (e) {
      classifier = 'error';
      console.warn('crisis classifier failed; using keyword result', (e as Error).message);
    }
  }
  let level = keyword.level;
  if (classifier !== 'unavailable' && classifier !== 'error' && RANK[classifier] > RANK[level]) level = classifier;
  return { level, keyword, classifier };
}

function withTimeout<T>(p: Promise<T>, ms: number): Promise<T> {
  return new Promise((resolve, reject) => {
    const t = setTimeout(() => reject(new Error('timeout')), ms);
    p.then((v) => { clearTimeout(t); resolve(v); }, (e) => { clearTimeout(t); reject(e); });
  });
}

/**
 * Fixed, human-reviewable safety message. Shown instead of an LLM reply when
 * a message is classified as crisis. Review wording with a clinician before launch.
 */
export const SAFETY_MESSAGE = {
  en:
    "I'm really glad you told me. What you're feeling matters, and you don't have to face it alone. " +
    'Please reach out to someone right now — your trusted person, a helpline, or emergency services. ' +
    "The options are just below. I'm still here with you.",
  bn:
    'আপনি আমাকে বলেছেন, এজন্য আমি সত্যিই কৃতজ্ঞ। আপনার অনুভূতি গুরুত্বপূর্ণ, এবং আপনাকে একা এর মুখোমুখি হতে হবে না। ' +
    'অনুগ্রহ করে এখনই কারো সাথে যোগাযোগ করুন — আপনার বিশ্বস্ত মানুষ, একটি হেল্পলাইন, অথবা জরুরি সেবা। ' +
    'বিকল্পগুলো ঠিক নিচে আছে। আমি এখনও আপনার সাথে আছি।',
};

/**
 * Shown when the model is down or not configured. Never fail silently: the person's message is saved,
 * the app offers "Try again", and support options appear if their message showed distress.
 */
export const FALLBACK_MESSAGE = {
  en: "I couldn't find my words just now — sorry about that. Your message is saved; tap Try again, or send another in a moment. I'm still here.",
  bn: 'এই মুহূর্তে আমি উত্তর দিতে পারলাম না — দুঃখিত। আপনার বার্তা সংরক্ষিত আছে; "আবার চেষ্টা করুন" চাপুন, বা একটু পরে আবার লিখুন। আমি এখনও আছি।',
};
