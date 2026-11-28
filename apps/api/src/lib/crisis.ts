/**
 * Keyword stage of the crisis pipeline. Runs server-side on every free-text
 * input (chat, journal, voice transcript, game text). Normalises case, Unicode
 * form, punctuation and spacing so "Kill   MYSELF!!" still matches.
 */
export interface KeywordRow {
  phrase: string;
  language: 'en' | 'bn';
  severity: number; // 1 concern … 3 crisis
}

export function normalizeText(s: string): string {
  return s
    .normalize('NFC')
    .toLowerCase()
    .replace(/[‘’]/g, "'")
    // keep letters, digits, Bengali block, apostrophes; everything else becomes space
    .replace(/[^\p{L}\p{N}\p{M}'ঀ-৿]+/gu, ' ')
    .replace(/\s+/g, ' ')
    .trim();
}

export interface KeywordMatch {
  level: 'none' | 'concern' | 'crisis';
  matched: string[];
}

export function matchCrisisKeywords(text: string, keywords: KeywordRow[]): KeywordMatch {
  const hay = ` ${normalizeText(text)} `;
  const matched: string[] = [];
  let maxSeverity = 0;
  for (const k of keywords) {
    const needle = normalizeText(k.phrase);
    if (!needle) continue;
    if (hay.includes(` ${needle} `)) {
      matched.push(k.phrase);
      maxSeverity = Math.max(maxSeverity, k.severity);
    }
  }
  const level = maxSeverity >= 3 ? 'crisis' : maxSeverity >= 1 ? 'concern' : 'none';
  return { level, matched };
}
