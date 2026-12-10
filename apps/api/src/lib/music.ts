/**
 * Music for your mood: the mood → music mapping, the bundled tracks, and the mix builder.
 *
 * Low moods follow the *iso principle*: start with music that meets the mood (soft, gentle), then step
 * the energy up — never "sadder" music for someone who is already low. All pure functions; unit-tested.
 */
import type { MusicMood } from '@prisma/client';

export const MOODS = ['low', 'anxious', 'angry', 'tired', 'neutral', 'happy'] as const satisfies readonly MusicMood[];

/** A stage of a mood's energy path: which catalogue tags to draw from, and how energetic they are (0–4). */
export interface MoodStage {
  tags: string[];
  energy: number;
}
export interface MoodConfig {
  stages: MoodStage[];
  /** Instrumental-only by default (sleep, anxiety). */
  instrumental: boolean;
  emoji: string;
}

export const MOOD_CONFIG: Record<MusicMood, MoodConfig> = {
  low: { stages: [{ tags: ['calm', 'piano', 'acoustic'], energy: 1 }, { tags: ['uplifting', 'hopeful'], energy: 3 }], instrumental: false, emoji: '🌧️' },
  anxious: { stages: [{ tags: ['relaxing', 'ambient', 'meditation'], energy: 1 }], instrumental: true, emoji: '🌊' },
  angry: { stages: [{ tags: ['rock', 'energetic'], energy: 4 }, { tags: ['chillout', 'lounge'], energy: 2 }], instrumental: false, emoji: '🔥' },
  tired: { stages: [{ tags: ['ambient', 'piano', 'relaxation'], energy: 0 }], instrumental: true, emoji: '🌙' },
  neutral: { stages: [{ tags: ['lounge', 'chillout', 'instrumental'], energy: 2 }], instrumental: false, emoji: '☁️' },
  happy: { stages: [{ tags: ['happy', 'pop'], energy: 3 }, { tags: ['dance', 'funk'], energy: 4 }], instrumental: false, emoji: '☀️' },
};

/** How pleasant a mood is, to tell whether a session helped (after > before). */
const VALENCE: Record<MusicMood, number> = { low: 0, anxious: 0, angry: 0, tired: 1, neutral: 2, happy: 3 };
export const improved = (before: MusicMood, after: MusicMood) => VALENCE[after] > VALENCE[before];

/** Today's daily check-in (1–5 face, hours slept) → a suggested mood. */
export function moodFromCheckin(face: number | undefined, sleepHours?: number): MusicMood | null {
  if (typeof face !== 'number') return null;
  if (face <= 3 && typeof sleepHours === 'number' && sleepHours < 5) return 'tired';
  return face <= 2 ? 'low' : face === 3 ? 'neutral' : 'happy';
}

/** The companion's reading of a message → a mood for the music card. */
export function moodFromEmotions(emotions: readonly string[]): MusicMood {
  const has = (...e: string[]) => e.some((x) => emotions.includes(x));
  if (has('anger', 'frustration')) return 'angry';
  if (has('anxiety', 'stress', 'fear')) return 'anxious';
  if (has('exhaustion')) return 'tired';
  if (has('sadness', 'loneliness', 'hopelessness', 'low_motivation')) return 'low';
  if (has('happiness', 'excitement')) return 'happy';
  return 'neutral';
}

export interface CatalogueTrack {
  source: 'bundled' | 'jamendo' | 'youtube';
  externalId: string;
  title: string;
  artist: string;
  durationSec: number | null;
  artworkUrl: string | null;
  streamUrl: string | null;
  licence: string | null;
  pageUrl: string | null;
  moodTags: MusicMood[];
  energy: number;
  instrumental: boolean;
}

const MP = 'MindPulse';
const CC0 = 'CC0 1.0 (public domain)';
const CC0_URL = 'https://creativecommons.org/publicdomain/zero/1.0/';
const b = (id: string, title: string, durationSec: number, energy: number, moodTags: MusicMood[]): CatalogueTrack => ({
  source: 'bundled', externalId: id, title, artist: MP, durationSec, artworkUrl: null, streamUrl: `/music/${id}.mp3`,
  licence: CC0, pageUrl: CC0_URL, moodTags, energy, instrumental: true,
});

/** Composed for MindPulse (apps/web/scripts/compose-music.mjs), CC0. Shipped with web and mobile. */
export const BUNDLED: CatalogueTrack[] = [
  b('still-water', 'Still Water', 84, 0, ['tired', 'anxious']),
  b('slow-breath', 'Slow Breath', 80, 1, ['anxious', 'tired']),
  b('soft-morning', 'Soft Morning', 80, 1, ['low', 'neutral', 'anxious']),
  b('small-light', 'Small Light', 80, 3, ['low', 'happy']),
  b('desk-lamp', 'Desk Lamp', 82, 2, ['neutral', 'angry', 'low']),
  b('let-it-out', 'Let It Out', 76, 4, ['angry']),
  b('sunny-steps', 'Sunny Steps', 76, 4, ['happy']),
  b('open-window', 'Open Window', 78, 3, ['happy', 'neutral', 'low']),
];

/** Starter playlists anyone can copy (read-only, built from the bundled tracks). */
export const STARTERS: { key: string; name: string; nameBn: string; emoji: string; mood: MusicMood; trackIds: string[] }[] = [
  { key: 'calm-down', name: 'Calm down', nameBn: 'শান্ত হোন', emoji: '🌊', mood: 'anxious', trackIds: ['slow-breath', 'soft-morning', 'still-water', 'desk-lamp'] },
  { key: 'sleep', name: 'Sleep', nameBn: 'ঘুম', emoji: '🌙', mood: 'tired', trackIds: ['still-water', 'slow-breath', 'soft-morning'] },
  { key: 'lift-me-up', name: 'Lift me up', nameBn: 'মন ভালো করুন', emoji: '☀️', mood: 'low', trackIds: ['soft-morning', 'open-window', 'small-light', 'sunny-steps'] },
];

export const bundledFor = (mood: MusicMood, instrumental: boolean) =>
  BUNDLED.filter((t) => t.moodTags.includes(mood) && (!instrumental || t.instrumental));

/** Up / down / flat: the energy path a mood's mix follows. */
export function energyDirection(mood: MusicMood): 1 | -1 | 0 {
  const s = MOOD_CONFIG[mood].stages;
  if (s.length < 2) return 0;
  return s[s.length - 1].energy > s[0].energy ? 1 : -1;
}

export const MIX_SIZE = 20;

export interface MixInput<T extends { id: string; energy: number; instrumental: boolean; moodTags: MusicMood[] }> {
  mood: MusicMood;
  instrumental: boolean;
  /** Catalogue tracks for this mood (already in stage order). */
  catalogue: T[];
  favourites: T[];
  helped: T[];
  notForMe: Set<string>;
  /** Played in the last few sessions — used only if nothing fresh is left. */
  recent: Set<string>;
  size?: number;
  random?: () => number;
}

/**
 * A mood mix: ~60 % catalogue, ~25 % the person's favourites for this mood, ~15 % tracks that helped them
 * before, ordered along the mood's energy path. Never a "not for me" track; recent tracks only as filler.
 */
export function buildMix<T extends { id: string; energy: number; instrumental: boolean; moodTags: MusicMood[] }>(input: MixInput<T>): T[] {
  const size = input.size ?? MIX_SIZE;
  const random = input.random ?? Math.random;
  const ok = (t: T) => !input.notForMe.has(t.id) && (!input.instrumental || t.instrumental);
  const forMood = (t: T) => t.moodTags.includes(input.mood);
  const shuffle = (xs: T[]) => {
    const a = [...xs];
    for (let i = a.length - 1; i > 0; i--) {
      const j = Math.floor(random() * (i + 1));
      [a[i], a[j]] = [a[j], a[i]];
    }
    return a;
  };
  const chosen = new Map<string, T>();
  const take = (pool: T[], n: number, allowRecent: boolean) => {
    for (const t of pool) {
      if (n <= 0 || chosen.size >= size) break;
      if (chosen.has(t.id) || !ok(t) || (!allowRecent && input.recent.has(t.id))) continue;
      chosen.set(t.id, t);
      n--;
    }
  };
  take(shuffle(input.helped.filter(forMood)), Math.round(size * 0.15), false);
  take(shuffle(input.favourites.filter(forMood)), Math.round(size * 0.25), false);
  take(input.catalogue, size, false);
  // Still short (small catalogue)? Allow recent tracks rather than an empty mix.
  for (const pool of [input.helped.filter(forMood), input.favourites.filter(forMood), input.catalogue]) take(pool, size, true);

  const dir = energyDirection(input.mood);
  const list = [...chosen.values()];
  if (dir === 0) return shuffle(list);
  // Stable sort by energy along the path; ties keep a shuffled order.
  return shuffle(list)
    .map((t, i) => ({ t, i }))
    .sort((a, b) => dir * (a.t.energy - b.t.energy) || a.i - b.i)
    .map((x) => x.t);
}

/** Words that mean the person is talking about music, in English, Bangla script and Banglish. */
const MUSIC_WORDS = /\b(music|songs?|playlist|tunes?|gaan|gan|gaana|songit|sangeet)\b|গান|সঙ্গীত|মিউজিক|প্লেলিস্ট/i;
const YES = /^\s*(yes|yeah|yep|sure|ok(ay)?|please|go on|why not|hm+ ok|ha+|haa?n?|hya|hae|ji|thik ache|accha|হ্যাঁ|হ্যা|জি|ঠিক আছে|আচ্ছা|ওকে)\b|^\s*(হ্যাঁ|হ্যা|জি|ঠিক আছে|আচ্ছা|ওকে)/i;
export const mentionsMusic = (text: string) => MUSIC_WORDS.test(text);
/** "I don't want music", "stop the songs", "gaan shunte chai na", "গান ভালো লাগছে না" — no card. */
const NO_MUSIC = new RegExp(
  [
    String.raw`\b(don'?t|do not|doesn'?t|no|not|never|hate|stop|without|turn off|no more)\b[^.!?]{0,25}\b(music|songs?|playlist|tunes?)\b`,
    String.raw`\b(music|songs?)\b[^.!?]{0,15}\b(annoy\w*|irritat\w*|doesn'?t help|won'?t help|makes? it worse)`,
    String.raw`\b(gaan|gan)\b[^.!?]{0,20}\b(na|nah|lagbe na|valo lage na|bhalo lage na)\b`,
    // Bangla "না" as its own word (not inside a word like শোনাও).
    String.raw`(গান|মিউজিক)[^.!?।]{0,20}\s(না|লাগবে না)(?=$|\s|[.!?।])`,
  ].join('|'),
  'i',
);

/**
 * Should the chat show a music card? Only when the person asked for music, or said yes right after the
 * companion offered some. (Never on a safety reply — the crisis path doesn't call this.)
 */
export function wantsMusic(userText: string, previousAssistant: string | null): boolean {
  if (NO_MUSIC.test(userText)) return false;
  if (mentionsMusic(userText)) return true;
  return !!previousAssistant && mentionsMusic(previousAssistant) && YES.test(userText) && userText.trim().split(/\s+/).length <= 6;
}

/** A quick, local reading of mood from words (EN / Bangla / Banglish) — used when the model's analysis isn't run. */
const MOOD_WORDS: [MusicMood, RegExp][] = [
  ['angry', /\b(angry|furious|mad at|pissed|irritated|annoyed|rag|raag|rage)\b|রাগ|বিরক্ত/i],
  ['anxious', /\b(anxious|anxiety|stress(ed)?|nervous|panic|worried|tension|chinta|voy|bhoy)\b|চিন্তা|টেনশন|ভয়|দুশ্চিন্তা|অস্থির/i],
  ['tired', /\b(tired|exhausted|sleepy|can'?t sleep|insomnia|ghum|klanto)\b|ঘুম|ক্লান্ত/i],
  ['low', /\b(sad|down|low|lonely|cry(ing)?|depressed|hopeless|empty|mon kharap|mon valo na|dukkho|eka)\b|মন খারাপ|দুঃখ|একা|কষ্ট|কান্না/i],
  ['happy', /\b(happy|great|excited|good day|glad|khushi|anondo|valo lagche)\b|খুশি|আনন্দ|ভালো লাগছে/i],
];
export function moodFromText(...texts: string[]): MusicMood | null {
  for (const t of texts) for (const [m, re] of MOOD_WORDS) if (re.test(t)) return m;
  return null;
}
