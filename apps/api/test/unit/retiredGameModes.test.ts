import { describe, expect, it } from 'vitest';
import { checkRetiredGameModes } from '../../scripts/check-retired-game-modes';

// The grep check, in CI: no code, route, asset or translation for MindWord's Daily Word, Candy Bloom's Zen Garden,
// or Fresh Slash's Release and Zen Orchard comes back.
describe('retired game modes', () => {
  it('none are left in the apps', () => {
    expect(checkRetiredGameModes()).toEqual([]);
  });
});
