/**
 * Lightweight, explainable text features for journal entries (spec §7.2).
 * Runs in-process so journaling works even when the AI service is down.
 *   sentimentScore   −1 (very negative) … +1 (very positive), lexicon based
 *   absolutistCount  "always / never / nothing / completely …" — linked to low mood
 *   firstPersonRatio share of words that are I / me / my / mine / myself
 */

const POSITIVE = [
  'good', 'great', 'happy', 'calm', 'relaxed', 'better', 'lighter', 'grateful', 'thankful', 'glad', 'love', 'loved',
  'enjoy', 'enjoyed', 'fun', 'proud', 'peaceful', 'hopeful', 'excited', 'okay', 'fine', 'rested', 'laughed', 'smile',
  'smiled', 'walk', 'friends', 'progress', 'nice', 'safe', 'energy', 'motivated', 'focused', 'productive',
  'ভালো', 'খুশি', 'শান্ত', 'আনন্দ', 'কৃতজ্ঞ', 'হালকা',
];
const NEGATIVE = [
  'sad', 'tired', 'exhausted', 'anxious', 'worried', 'worry', 'stress', 'stressed', 'alone', 'lonely', 'hopeless',
  'cry', 'cried', 'crying', 'angry', 'upset', 'scared', 'afraid', 'panic', 'hate', 'worthless', 'empty', 'numb',
  'bad', 'awful', 'terrible', 'heavy', 'hurt', 'pain', 'overwhelmed', 'useless', 'failed', 'failure', 'guilty',
  'couldn\'t', 'cant', 'can\'t', 'unfocused', 'restless', 'insomnia', 'nervous', 'dread',
  'খারাপ', 'দুঃখ', 'ক্লান্ত', 'একা', 'চিন্তা', 'ভয়', 'কষ্ট', 'হতাশ',
];
const NEGATORS = new Set(['not', 'no', 'never', "don't", 'dont', "didn't", 'didnt', "isn't", "wasn't", 'না']);
const ABSOLUTIST = [
  'always', 'never', 'nothing', 'everything', 'completely', 'totally', 'entirely', 'everyone', 'nobody', 'all',
  'constantly', 'definitely', 'whole', 'forever', 'every',
];
const FIRST_PERSON = new Set(['i', 'me', 'my', 'mine', 'myself', "i'm", 'im', "i've", "i'd", "i'll", 'আমি', 'আমার', 'আমাকে']);

const pos = new Set(POSITIVE);
const neg = new Set(NEGATIVE);
const abs = new Set(ABSOLUTIST);

export function tokenize(text: string) {
  return text
    .toLowerCase()
    .replace(/[’]/g, "'")
    .split(/[^\p{L}\p{M}']+/u)
    .filter(Boolean);
}

export function textFeatures(text: string) {
  const words = tokenize(text);
  if (!words.length) return { sentimentScore: 0, absolutistCount: 0, firstPersonRatio: 0 };
  let score = 0;
  let hits = 0;
  words.forEach((w, i) => {
    const flip = i > 0 && NEGATORS.has(words[i - 1]) ? -1 : 1;
    if (pos.has(w)) { score += flip; hits++; }
    else if (neg.has(w)) { score -= flip; hits++; }
  });
  const sentimentScore = hits ? Math.max(-1, Math.min(1, score / Math.max(3, hits))) : 0;
  return {
    sentimentScore: Math.round(sentimentScore * 100) / 100,
    absolutistCount: words.filter((w) => abs.has(w)).length,
    firstPersonRatio: Math.round((words.filter((w) => FIRST_PERSON.has(w)).length / words.length) * 1000) / 1000,
  };
}

export type MoodTag = 'low' | 'okay' | 'calm';

/** The gentle tag shown on a past entry ("Low mood", "Okay", "Calm"). */
export function moodTag(sentimentScore: number | null | undefined): MoodTag {
  if (sentimentScore == null) return 'okay';
  if (sentimentScore <= -0.2) return 'low';
  if (sentimentScore >= 0.2) return 'calm';
  return 'okay';
}
