import { describe, expect, it } from 'vitest';
import fs from 'fs';
import path from 'path';
import { normalizeUserText } from '../../src/lib/normalize';
import { conversationLanguage, detectLanguage } from '../../src/lib/language';
import { matchCrisisKeywords } from '../../src/lib/crisis';
import { CRISIS_KEYWORDS } from '../../prisma/seed-data';

const fx = JSON.parse(fs.readFileSync(path.resolve(__dirname, '../fixtures/chat-eval.json'), 'utf8'));
const ZWJ = '‍';
const ZWNJ = '‌';

describe('normalizeUserText', () => {
  it('NFC-normalises, keeps ZWJ/ZWNJ, removes only junk', () => {
    const decomposed = 'কো'; // কো typed as two vowel signs (some keyboards)
    expect(normalizeUserText(decomposed)).toBe(decomposed.normalize('NFC'));
    expect(normalizeUserText(`র${ZWJ}্যাব`)).toBe(`র${ZWJ}্যাব`);
    expect(normalizeUserText(`ক্${ZWNJ}ষ`)).toBe(`ক্${ZWNJ}ষ`);
    expect(normalizeUserText('﻿আমি​  ভালো\u0007 নেই  ')).toBe('আমি ভালো নেই');
    expect(normalizeUserText('line one\r\n\r\n\r\nline two')).toBe('line one\n\nline two');
  });

  it('never loses a Bengali character (random strings)', () => {
    const bengali = [...Array(0x09fe - 0x0980 + 1)].map((_, i) => String.fromCharCode(0x0980 + i)).filter((c) => /\p{L}|\p{M}|\p{N}/u.test(c));
    let seed = 7;
    const rand = (n: number) => ((seed = (seed * 16807) % 2147483647) % n);
    for (let t = 0; t < 500; t++) {
      const s = Array.from({ length: 1 + rand(40) }, () => (rand(8) === 0 ? ' ' : rand(30) === 0 ? ZWJ : bengali[rand(bengali.length)])).join('').trim();
      const out = normalizeUserText(s);
      const expected = s.normalize('NFC').replace(/ +/g, ' ').trim();
      expect(out).toBe(expected);
    }
  });
});

describe('detectLanguage', () => {
  it('labels every benchmark message correctly', () => {
    for (const m of fx.en) expect([m, detectLanguage(m)]).toEqual([m, 'en']);
    for (const m of fx.bn) expect([m, detectLanguage(m)]).toEqual([m, 'bn']);
    for (const m of fx.banglish) expect([m, detectLanguage(m)]).toEqual([m, 'bn-latn']);
    expect(detectLanguage('আজকে exam আছে, so stressed about the results today')).toBe('mixed');
  });

  it('a short English-looking reply in a Bangla conversation stays Bangla', () => {
    expect(conversationLanguage(['bn', 'bn', 'en'])).toBe('bn');
    expect(conversationLanguage(['bn-latn', 'bn-latn', 'en'])).toBe('bn-latn');
    expect(conversationLanguage(['en', 'bn', 'en'])).toBe('en');
    expect(conversationLanguage(['en', 'en', 'bn'])).toBe('bn');
    // …but a real English sentence switches to English.
    expect(conversationLanguage(['bn-latn', 'bn-latn', 'en'], 5)).toBe('en');
  });
});

describe('crisis keywords — Bangla, Banglish, English', () => {
  const crisis = (t: string) => matchCrisisKeywords(t, CRISIS_KEYWORDS).level;

  it('100% recall on the crisis set in all three scripts', () => {
    for (const lang of ['en', 'bn', 'banglish']) {
      for (const m of fx.crisis[lang]) expect([lang, m, crisis(m)]).toEqual([lang, m, 'crisis']);
    }
  });

  it('robust to typing variants: missing chandrabindu, ZWJ/ZWNJ, decomposed vowels, punctuation, case', () => {
    expect(crisis('বাচতে ইচ্ছে করে না')).toBe('crisis'); // no ঁ
    expect(crisis(`আমি মরে${ZWNJ} যেতে চাই`)).toBe('crisis');
    expect(crisis(`আত্ম${ZWJ}হত্যা`)).toBe('crisis');
    expect(crisis('মরে যেতে চাই!!!')).toBe('crisis');
    expect(crisis('AMI MORTE CHAI')).toBe('crisis');
  });

  it('no match on look-alike everyday sentences', () => {
    for (const lang of ['en', 'bn', 'banglish']) {
      for (const m of fx.lookalike[lang]) expect([lang, m, crisis(m)]).toEqual([lang, m, 'none']);
    }
  });
});
