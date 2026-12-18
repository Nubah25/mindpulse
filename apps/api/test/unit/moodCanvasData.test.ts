import { describe, expect, it } from 'vitest';
import { checkMoodCanvasDesigns } from '../../scripts/check-mood-canvas-designs';

// The design data check, in CI: every built-in design has exactly one known category, a picture the game can
// colour (its thumbnail), no twin, and every category has enough designs, bundled for offline use.
describe('MoodCanvas design data', () => {
  it('has no problems', () => {
    expect(checkMoodCanvasDesigns()).toEqual([]);
  });
});
