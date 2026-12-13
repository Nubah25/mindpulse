import { useRef } from 'react';

/** Taps closer together than this are one burst (a double or triple tap), not separate answers. */
export const BURST_MS = 350;

/**
 * Guards one-question-per-screen flows against a fast double tap answering the *next* question:
 * the next question appears where the finger already is, so a stray second tap would answer
 * something the person never read (and skip ahead). A burst belongs to the question it started on;
 * taps in it that land on a later question are ignored. A deliberate tap after a short pause always
 * counts, and changing the answer on the same question still works.
 *
 * Returns `accept(questionKey)`: call it first in the tap handler and stop if it returns false.
 */
export function useTapBurstGuard(ms = BURST_MS) {
  const burst = useRef({ at: -Infinity, key: '' });
  return (key: string | number) => {
    const now = performance.now();
    const b = burst.current;
    const inBurst = now - b.at < ms;
    burst.current = { at: now, key: inBurst ? b.key : String(key) };
    return !inBurst || b.key === String(key);
  };
}
