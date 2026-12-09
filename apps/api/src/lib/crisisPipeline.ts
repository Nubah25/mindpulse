/**
 * Crisis pipeline (spec §7.4, §9). Runs on the server for every free-text input:
 * chat messages, journal text and transcripts, and game free text.
 *   1. keyword match (EN + BN, normalised)
 *   2. LLM classifier with structured JSON output
 * The higher of the two wins. If the classifier is unavailable the keyword
 * result stands — the pipeline never fails open silently; `classifier` reports why.
 */
import { prisma } from './prisma';
import en from '../i18n/en.json';
import bn from '../i18n/bn.json';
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
/** Keyword stage only (in-memory list, refreshed every minute) — used to answer a crisis before any model call. */
export async function keywordAssessment(text: string) {
  return matchCrisisKeywords(text, await keywords());
}

export async function assessText(text: string, precomputed?: RiskLevel | null): Promise<CrisisAssessment> {
  const keyword = matchCrisisKeywords(text, await keywords());
  let classifier: CrisisAssessment['classifier'] = 'unavailable';
  const llm = getLlm();
  if (precomputed === 'none' || precomputed === 'concern' || precomputed === 'crisis') {
    classifier = precomputed;
  } else if (precomputed === null) {
    classifier = 'unavailable'; // caller knows no model is configured: keywords decide
  } else if (precomputed === undefined && arguments.length > 1 && llm) {
    classifier = 'error'; // caller's classifier timed out or failed → concern (below), never "safe"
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
  // The classifier timed out or answered nonsense: never read that as "safe" — treat it as concern, so
  // support options are offered alongside the reply. (No AI configured at all → keywords alone decide.)
  if (classifier === 'error' && RANK.concern > RANK[level]) level = 'concern';
  return { level, keyword, classifier };
}

function withTimeout<T>(p: Promise<T>, ms: number): Promise<T> {
  return new Promise((resolve, reject) => {
    const t = setTimeout(() => reject(new Error('timeout')), ms);
    p.then((v) => { clearTimeout(t); resolve(v); }, (e) => { clearTimeout(t); reject(e); });
  });
}

/**
 * Fixed, human-reviewable texts (src/i18n/{en,bn}.json). The safety message is shown instead of a model
 * reply when a message is classified as crisis; the fallback when the model is down. Chosen by the
 * language the person WROTE in (Bangla script, Banglish and mixed → Bangla). Review with a clinician.
 */
export const SAFETY_MESSAGE = { en: en.safetyMessage, bn: bn.safetyMessage };
export const FALLBACK_MESSAGE = { en: en.fallbackMessage, bn: bn.fallbackMessage };
