import { describe, expect, it } from 'vitest';
import type { MusicMood } from '@prisma/client';
import { BUNDLED, MOODS, MOOD_CONFIG, STARTERS, buildMix, bundledFor, energyDirection, improved, moodFromEmotions, moodFromText, wantsMusic } from '../../src/lib/music';
import { darkTitle, decodeEntities, harmfulTitle, heavyTitle, licenceName } from '../../src/lib/jamendo';
import { youtubeId } from '../../src/routes/music';

type T = { id: string; energy: number; instrumental: boolean; moodTags: MusicMood[] };
const tr = (id: string, energy: number, moodTags: MusicMood[] = ['low'], instrumental = true): T => ({ id, energy, instrumental, moodTags });
const seq = (seed = 1) => () => ((seed = (seed * 16807) % 2147483647) / 2147483647);

describe('mood → music mapping', () => {
  it('has every mood, low moods lift (iso principle), anger settles, sleep and anxiety default to instrumental', () => {
    expect(Object.keys(MOOD_CONFIG).sort()).toEqual([...MOODS].sort());
    expect(energyDirection('low')).toBe(1);
    expect(energyDirection('angry')).toBe(-1);
    expect(energyDirection('anxious')).toBe(0);
    expect(MOOD_CONFIG.tired.instrumental && MOOD_CONFIG.anxious.instrumental).toBe(true);
    // The low mood path starts soft — never "sadder" music.
    expect(MOOD_CONFIG.low.stages[0].tags).not.toContain('sad');
    expect(MOOD_CONFIG.low.stages[0].energy).toBeLessThan(MOOD_CONFIG.low.stages.at(-1)!.energy);
  });

  it('every mood has bundled tracks, so music always plays without a catalogue key', () => {
    for (const m of MOODS) expect(bundledFor(m, MOOD_CONFIG[m].instrumental).length).toBeGreaterThan(0);
    for (const t of BUNDLED) expect(t.licence).toMatch(/CC0/);
    for (const s of STARTERS) for (const id of s.trackIds) expect(BUNDLED.some((t) => t.externalId === id)).toBe(true);
  });

  it('reads moods from the companion and plain words (EN / BN / Banglish)', () => {
    expect(moodFromEmotions(['stress'])).toBe('anxious');
    expect(moodFromEmotions(['sadness', 'anger'])).toBe('angry');
    expect(moodFromEmotions(['neutral'])).toBe('neutral');
    expect(moodFromText('I feel so lonely today')).toBe('low');
    expect(moodFromText('আজ খুব মন খারাপ')).toBe('low');
    expect(moodFromText('exam niye onek tension')).toBe('anxious');
    expect(moodFromText('ghum ashche na')).toBe('tired');
    expect(moodFromText('the weather')).toBeNull();
    expect(improved('low', 'neutral')).toBe(true);
    expect(improved('happy', 'neutral')).toBe(false);
  });
});

describe('buildMix', () => {
  const base = { favourites: [] as T[], helped: [] as T[], notForMe: new Set<string>(), recent: new Set<string>(), random: seq() };

  it('orders a low-mood mix from soft to brighter (energy never drops)', () => {
    const catalogue = [...Array.from({ length: 15 }, (_, i) => tr(`a${i}`, 1)), ...Array.from({ length: 15 }, (_, i) => tr(`b${i}`, 3))];
    const mix = buildMix({ ...base, mood: 'low', instrumental: false, catalogue });
    expect(mix).toHaveLength(20);
    for (let i = 1; i < mix.length; i++) expect(mix[i].energy).toBeGreaterThanOrEqual(mix[i - 1].energy);
    expect(mix[0].energy).toBe(1);
  });

  it('an angry mix releases first, then settles', () => {
    const catalogue = [...Array.from({ length: 10 }, (_, i) => tr(`r${i}`, 4, ['angry'])), ...Array.from({ length: 10 }, (_, i) => tr(`c${i}`, 2, ['angry']))];
    const mix = buildMix({ ...base, mood: 'angry', instrumental: false, catalogue });
    expect(mix[0].energy).toBe(4);
    expect(mix.at(-1)!.energy).toBe(2);
  });

  it('mixes in their favourites and what helped, never a "not for me" track, and skips recent plays while it can', () => {
    const catalogue = Array.from({ length: 40 }, (_, i) => tr(`c${i}`, 1));
    const favourites = Array.from({ length: 10 }, (_, i) => tr(`f${i}`, 1));
    const helped = Array.from({ length: 6 }, (_, i) => tr(`h${i}`, 1));
    const mix = buildMix({ ...base, mood: 'low', instrumental: false, catalogue, favourites, helped, notForMe: new Set(['c0', 'f0', 'h0']), recent: new Set(['c1', 'c2']) });
    const ids = mix.map((t) => t.id);
    expect(ids.filter((x) => x.startsWith('f'))).toHaveLength(5); // ~25 %
    expect(ids.filter((x) => x.startsWith('h'))).toHaveLength(3); // ~15 %
    expect(ids).not.toContain('c0');
    expect(ids).not.toContain('f0');
    expect(ids).not.toContain('h0');
    expect(ids).not.toContain('c1');
    expect(new Set(ids).size).toBe(ids.length);
  });

  it('favourites for another mood stay out; instrumental-only is respected', () => {
    const catalogue = [tr('v', 1, ['low'], false), tr('i', 1, ['low'], true)];
    const mix = buildMix({ ...base, mood: 'low', instrumental: true, catalogue, favourites: [tr('happyfav', 3, ['happy'])] });
    expect(mix.map((t) => t.id)).toEqual(['i']);
  });

  it('a small catalogue still gives music: recent tracks come back rather than an empty mix', () => {
    const catalogue = [tr('x', 1), tr('y', 1)];
    const mix = buildMix({ ...base, mood: 'low', instrumental: false, catalogue, recent: new Set(['x', 'y']) });
    expect(mix.map((t) => t.id).sort()).toEqual(['x', 'y']);
  });
});

describe('music card in chat', () => {
  it('only when they ask for music, or say yes right after an offer', () => {
    expect(wantsMusic('can you suggest some songs?', null)).toBe(true);
    expect(wantsMusic('একটা গান শোনাও', null)).toBe(true);
    expect(wantsMusic('kono gaan suggest koro', null)).toBe(true);
    expect(wantsMusic('yes please', 'Would some calming music help right now?')).toBe(true);
    expect(wantsMusic('হ্যাঁ', 'কিছু শান্ত গান শুনবেন?')).toBe(true);
    expect(wantsMusic('yes please', 'Would a short walk help?')).toBe(false);
    expect(wantsMusic('yes', null)).toBe(false);
    expect(wantsMusic('I had a long day at work', 'How was your day?')).toBe(false);
    // Saying no to music never shows a card.
    for (const no of ["I don't want any music right now", 'please stop the songs', 'I hate music', 'music just annoys me', 'gaan shunte chai na', 'gan lagbe na', 'এখন গান শুনতে চাই না']) {
      expect(wantsMusic(no, 'Would some calm music help?')).toBe(false);
    }
  });
});

describe('links and licences', () => {
  it('accepts only real YouTube video links', () => {
    expect(youtubeId('https://www.youtube.com/watch?v=dQw4w9WgXcQ')).toBe('dQw4w9WgXcQ');
    expect(youtubeId('https://youtu.be/dQw4w9WgXcQ?t=10')).toBe('dQw4w9WgXcQ');
    expect(youtubeId('https://m.youtube.com/shorts/dQw4w9WgXcQ')).toBe('dQw4w9WgXcQ');
    expect(youtubeId('https://music.youtube.com/watch?v=dQw4w9WgXcQ&list=x')).toBe('dQw4w9WgXcQ');
    expect(youtubeId('https://www.youtube.com/playlist?list=PL123')).toBeNull();
    expect(youtubeId('https://evil.example/watch?v=dQw4w9WgXcQ')).toBeNull();
    expect(youtubeId('https://youtube.com.evil.example/watch?v=dQw4w9WgXcQ')).toBeNull();
    expect(youtubeId('javascript:alert(1)//youtube.com/watch?v=dQw4w9WgXcQ')).toBeNull();
    expect(youtubeId('not a url')).toBeNull();
  });

  it('decodes HTML-encoded names from Jamendo', () => {
    expect(decodeEntities('Bessonn&amp;sa')).toBe('Bessonn&sa');
    expect(decodeEntities('Don&#39;t &quot;stop&quot; &#x263A;')).toBe(`Don't "stop" ☺`);
    expect(decodeEntities('&bogus; plain')).toBe('&bogus; plain');
  });

  it('never recommends songs whose titles dwell on sadness, death or self-harm', () => {
    for (const t of ['I Carry Your Heart With Me- Sad Romantic Piano', 'Tears in Rain', 'Dying Light', 'Bad Intentions', 'Lonely Nights', 'Kill the Lights']) expect(darkTitle(t)).toBe(true);
    for (const t of ['Soft Morning', 'Cosmic Inspiration', 'Lofi Chillout Hip Hop Beat', 'Ambient Future', 'Painting the Sky', 'Hello', 'Diesel']) expect(darkTitle(t)).toBe(false);
  });

  it('titles about suicide or self-harm are harmful (never offered); sad ones are only heavy (found by search)', () => {
    for (const t of ['Suicide Note', 'self-harm', 'Killing Myself Slowly', 'End It All', 'Want to Die', 'Overdose', 'Cut Myself', 'আত্মহত্যা']) {
      expect(harmfulTitle(t)).toBe(true);
      expect(darkTitle(t)).toBe(true);
    }
    for (const t of ['Sad Piano', 'Lonely Nights', 'Broken', 'Tears in Rain', 'Cutting Edge']) {
      expect(harmfulTitle(t)).toBe(false);
      expect(heavyTitle(t)).toBe(true);
    }
    for (const t of ['The End My Friend', 'Endless Summer', 'Shono Shono Jatri']) expect(darkTitle(t)).toBe(false);
  });

  it('names Creative Commons licences', () => {
    expect(licenceName('http://creativecommons.org/licenses/by-nc-sa/3.0/')).toBe('CC BY-NC-SA 3.0');
    expect(licenceName(undefined)).toBeNull();
  });
});
