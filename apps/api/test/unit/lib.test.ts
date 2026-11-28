import { describe, expect, it, beforeAll } from 'vitest';
import crypto from 'crypto';
import { decrypt, encrypt } from '../../src/lib/crypto';
import { matchCrisisKeywords, normalizeText } from '../../src/lib/crisis';

beforeAll(() => {
  process.env.ENCRYPTION_KEY ??= crypto.randomBytes(32).toString('base64');
});

describe('AES-256-GCM column encryption', () => {
  it('round-trips English and Bangla', () => {
    for (const s of ['I feel okay today', 'আজ মন ভালো নেই', '']) {
      const c = encrypt(s);
      expect(c.startsWith('enc:v1:')).toBe(true);
      expect(c).not.toContain(s || '§');
      expect(decrypt(c)).toBe(s);
    }
  });
  it('uses a fresh IV each time and detects tampering', () => {
    expect(encrypt('x')).not.toBe(encrypt('x'));
    const c = encrypt('secret');
    const parts = c.split(':');
    parts[4] = Buffer.from('tampered').toString('base64');
    expect(() => decrypt(parts.join(':'))).toThrow();
  });
  it('passes null through', () => {
    expect(encrypt(null)).toBeNull();
    expect(decrypt(null)).toBeNull();
  });
});

describe('crisis keyword matching', () => {
  const kw = [
    { phrase: 'kill myself', language: 'en' as const, severity: 3 },
    { phrase: 'hopeless', language: 'en' as const, severity: 2 },
    { phrase: 'মরে যেতে চাই', language: 'bn' as const, severity: 3 },
  ];
  it('normalises case, punctuation and spacing', () => {
    expect(normalizeText('  Kill   MYSELF!! ')).toBe('kill myself');
    expect(matchCrisisKeywords('I want to KILL   myself.', kw)).toEqual({ level: 'crisis', matched: ['kill myself'] });
  });
  it('matches Bangla phrases', () => {
    expect(matchCrisisKeywords('আমি মরে যেতে চাই।', kw).level).toBe('crisis');
  });
  it('returns concern for lower-severity words', () => {
    expect(matchCrisisKeywords('Feeling hopeless lately', kw).level).toBe('concern');
  });
  it('does not match inside other words', () => {
    expect(matchCrisisKeywords('the skill myselfie', kw).level).toBe('none');
    expect(matchCrisisKeywords('A lovely day', kw)).toEqual({ level: 'none', matched: [] });
  });
});
