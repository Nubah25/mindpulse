/**
 * One normalisation for every piece of text a person sends (chat, journal, game free text).
 * - Unicode NFC, so the same Bangla word typed on Avro, Gboard, Ridmik or iOS is the same string.
 * - Keeps ZWJ (U+200D) and ZWNJ (U+200C): they shape Bangla conjuncts such as র‍্য.
 * - Removes only real junk: other zero-width characters, BOM, and control characters (newline and tab stay).
 * - Collapses runs of spaces. Never strips non-ASCII.
 */
export function normalizeUserText(text: string): string {
  return text
    .normalize('NFC')
    .replace(/[​⁠﻿­]/g, '') // zero-width space, word joiner, BOM, soft hyphen
    .replace(/[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F]/g, '') // control characters except \t \n \r
    .replace(/\r\n?/g, '\n')
    .replace(/[^\S\n]+/g, ' ')
    .replace(/\n{3,}/g, '\n\n')
    .trim();
}
