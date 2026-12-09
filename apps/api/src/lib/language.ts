/**
 * Local, instant language detection for a message (no model call):
 *   'bn'      Bangla script (≥ 30 % of letters in U+0980–U+09FF)
 *   'bn-latn' Banglish — Bangla written in English letters
 *   'mixed'   substantial Bangla script AND Latin-script English
 *   'en'      everything else
 */
export type Lang = 'bn' | 'bn-latn' | 'en' | 'mixed';

/** Common romanised Bangla words (several spellings). Kept small; it only has to tip the balance. */
const BANGLISH = new Set(
  `ami amar amake amra tumi tomar tomake apni apnar tui tor se tar oder ki keno kemne kemon kothay kokhon
   valo bhalo kharap kharaap lagche lagchhe lage lagbe laagche lagse kichu kicchu kisu kichhu na nai nei nah
   korbo korte korchi korsi korechi kori koro korish korte parchi parina parchi parsi pari parbo hobe hoise hoyeche
   hocche hoche hoy mon moner kosto koshto dukkho ajke aaj aj kal kalke onek anek khub besi beshi jonno sathe
   bujhi bujhe bujhte chai chaina chacchi lagtese ghum ghumate ashe ase jai jabo jaite thakbo theke ekhon ekta
   ektu shudhu sudhu kemon accho achi acho achen bolo bolchi bolte shob sob keu kaoke kauke icche iccha ichcha
   morte bachte shesh sesh nijeke nijer pore porbo porte parlam gelo geche jhogra mama baba ma bhai apu bondhu`
    .split(/\s+/)
    .filter(Boolean),
);

export function detectLanguage(text: string): Lang {
  // Count WORDS by script (Bangla vowel signs are combining marks, so letter counts under-count Bangla).
  const words = text.match(/[\p{L}\p{M}]+/gu) ?? [];
  if (!words.length) return 'en';
  const bnWords = words.filter((w) => /[ঀ-৿]/.test(w)).length;  // range = Bengali block U+0980–U+09FF
  const latinWords = words.filter((w) => /[A-Za-z]/.test(w));
  const bnShare = bnWords / words.length;
  if (bnShare >= 0.3) return latinWords.length / words.length >= 0.3 ? 'mixed' : 'bn';
  if (bnWords > 0) return 'mixed';
  const hits = latinWords.filter((w) => BANGLISH.has(w.toLowerCase())).length;
  if (hits >= 2 || (latinWords.length > 0 && hits / latinWords.length >= 0.25)) return 'bn-latn';
  return 'en';
}

/** Language for the next reply: the newest message decides, the last few smooth out one-word messages. */
export function conversationLanguage(recent: Lang[], lastWordCount = 1): Lang {
  const last = recent.at(-1) ?? 'en';
  if (last !== 'en') return last;
  // A SHORT English-looking message ("ok", "hmm", "thanks") in an otherwise Bangla conversation stays Bangla;
  // a real English sentence switches to English.
  if (lastWordCount > 3) return 'en';
  const prev = recent.slice(-3, -1);
  return prev.length && prev.every((l) => l === prev[0]) && prev[0] !== 'en' ? prev[0] : 'en';
}

/** The safety/fallback text set to show: Bangla for Bangla script, Banglish and mixed; else English. */
export const uiLang = (l: Lang): 'en' | 'bn' => (l === 'en' ? 'en' : 'bn');
