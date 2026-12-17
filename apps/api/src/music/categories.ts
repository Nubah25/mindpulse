/**
 * Music categories, as config rather than code: these are the defaults, and an admin can replace any
 * category's config (PUT /admin/music/categories/:id, stored in music_categories). Genre and mood values are
 * Audius's own (checked against its SDK's Genre and Mood lists, 16 Dec 2026). Labels are in the apps' i18n.
 *
 * Categories are labels, never health claims: "Stress Relief" is a kind of music, not a treatment.
 */
import { z } from 'zod';
import { prisma } from '../lib/prisma';
import { CATEGORY_IDS, type CategoryId } from './types';

const LOUD = ['Aggressive', 'Fiery', 'Rowdy', 'Defiant', 'Gritty'];

export const categoryConfigSchema = z.object({
  enabled: z.boolean().default(true),
  audius: z.object({
    genres: z.array(z.string().min(1).max(40)).max(10),
    moods: z.array(z.string().min(1).max(40)).max(10),
    /** Search words; each one is its own stream of results, interleaved so the list stays varied. */
    words: z.array(z.string().min(1).max(60)).max(8),
  }),
  jamendo: z.object({ tags: z.array(z.string().min(1).max(40)).max(8) }),
  /** Audius moods never shown in this category. */
  excludeMoods: z.array(z.string().min(1).max(40)).max(20).default([]),
  noExplicit: z.boolean().default(true),
  preferInstrumental: z.boolean().default(false),
  minDurationSec: z.number().int().min(0).max(3600).default(60),
});
export type CategoryConfig = z.infer<typeof categoryConfigSchema>;

export const DEFAULT_CATEGORIES: Record<CategoryId, CategoryConfig> = {
  calm: {
    enabled: true,
    audius: { genres: ['Ambient', 'Acoustic', 'Lo-Fi'], moods: ['Peaceful', 'Easygoing', 'Tender'], words: ['calm', 'relaxing', 'soft piano'] },
    jamendo: { tags: ['relaxing', 'calm', 'piano'] },
    excludeMoods: LOUD, noExplicit: true, preferInstrumental: false, minDurationSec: 60,
  },
  sleep: {
    enabled: true,
    audius: { genres: ['Ambient', 'Classical'], moods: ['Peaceful'], words: ['sleep', 'deep sleep', 'lullaby'] },
    jamendo: { tags: ['sleep', 'ambient'] },
    excludeMoods: [...LOUD, 'Excited', 'Energizing', 'Upbeat', 'Empowering', 'Stirring'], noExplicit: true, preferInstrumental: true, minDurationSec: 90,
  },
  focus: {
    enabled: true,
    audius: { genres: ['Lo-Fi', 'Ambient', 'Classical', 'Electronic'], moods: ['Easygoing', 'Cool'], words: ['focus', 'study', 'concentration'] },
    jamendo: { tags: ['instrumental', 'lofi'] },
    excludeMoods: LOUD, noExplicit: true, preferInstrumental: true, minDurationSec: 60,
  },
  happy: {
    enabled: true,
    audius: { genres: ['Pop', 'Funk', 'Acoustic'], moods: ['Upbeat', 'Excited', 'Empowering'], words: ['happy', 'feel good', 'sunshine'] },
    jamendo: { tags: ['happy', 'positive'] },
    excludeMoods: [...LOUD, 'Melancholy', 'Brooding'], noExplicit: true, preferInstrumental: false, minDurationSec: 60,
  },
  meditation: {
    enabled: true,
    audius: { genres: ['Ambient', 'World'], moods: ['Peaceful'], words: ['meditation', 'mindfulness', 'singing bowl'] },
    jamendo: { tags: ['meditation', 'newage'] },
    excludeMoods: [...LOUD, 'Excited', 'Energizing'], noExplicit: true, preferInstrumental: true, minDurationSec: 180,
  },
  stress: {
    enabled: true,
    audius: { genres: ['Ambient', 'Acoustic', 'Jazz'], moods: ['Peaceful', 'Easygoing'], words: ['stress relief', 'unwind', 'nature'] },
    jamendo: { tags: ['relaxing', 'nature'] },
    excludeMoods: LOUD, noExplicit: true, preferInstrumental: false, minDurationSec: 60,
  },
};

/** Trending is drawn from calmer genres, with the same safety exclusions. */
export const TRENDING = { genres: ['Ambient', 'Lo-Fi', 'Acoustic', 'Classical', 'Pop'], excludeMoods: LOUD };

let cache: { at: number; value: Record<CategoryId, CategoryConfig> } | null = null;

/** Defaults with any admin overrides applied (read at most once a minute per server instance). */
export async function categories(): Promise<Record<CategoryId, CategoryConfig>> {
  if (cache && Date.now() - cache.at < 60_000) return cache.value;
  const value = { ...DEFAULT_CATEGORIES };
  const rows = await prisma.musicCategory.findMany().catch(() => []);
  for (const r of rows) {
    const parsed = categoryConfigSchema.safeParse(r.config);
    if (parsed.success && (CATEGORY_IDS as readonly string[]).includes(r.id)) value[r.id as CategoryId] = parsed.data;
  }
  cache = { at: Date.now(), value };
  return value;
}

export function invalidateCategories() {
  cache = null;
}

/**
 * Words people type → categories, in English, Bangla and Banglish ("ঘুম" → sleep). Search adds the category's
 * filters and still searches the original text.
 */
const WORDS: [CategoryId, RegExp][] = [
  ['sleep', /\b(sleep\w*|lullab\w*|insomnia|bedtime|ghum)\b|ঘুম/iu],
  ['meditation', /\b(meditat\w*|mindful\w*|yoga|singing bowl|dhyan)\b|ধ্যান|মেডিটেশন/iu],
  ['focus', /\b(focus\w*|study\w*|concentrat\w*|work|lofi|lo-fi|porashona|pora)\b|মনোযোগ|পড়াশোনা|পড়া/iu],
  ['stress', /\b(stress\w*|anxi\w*|unwind|tension)\b|চাপ|স্ট্রেস|টেনশন|দুশ্চিন্তা/iu],
  ['happy', /\b(happy|happiness|joy\w*|feel good|upbeat|cheerful|khushi|anondo)\b|খুশি|আনন্দ/iu],
  ['calm', /\b(calm\w*|relax\w*|peace\w*|chill\w*|soothing|shanto|aram)\b|শান্ত|আরাম|প্রশান্তি/iu],
];

/** Bangla words that Audius (mostly English titles) would otherwise miss. */
const TRANSLATE: [RegExp, string][] = [
  [/বৃষ্টি|\bbrishti\b/iu, 'rain'],
  [/পিয়ানো/u, 'piano'],
  [/গিটার/u, 'guitar'],
  [/বাঁশি|\bbashi\b/iu, 'flute'],
  [/সমুদ্র|সাগর/u, 'ocean'],
  [/প্রকৃতি/u, 'nature'],
  [/ঘুম|\bghum\b/iu, 'sleep'],
  [/শান্ত|\bshanto\b/iu, 'calm'],
  [/খুশি|\bkhushi\b/iu, 'happy'],
  [/ধ্যান/u, 'meditation'],
];

export function detectTerms(text: string): { categories: CategoryId[]; english: string[] } {
  const categories = WORDS.filter(([, re]) => re.test(text)).map(([c]) => c);
  const english = TRANSLATE.filter(([re]) => re.test(text)).map(([, w]) => w);
  return { categories, english };
}
