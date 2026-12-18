-- Retired game modes: MindWord's Daily Word, Candy Bloom's Zen Garden, Fresh Slash's Release and Zen Orchard.
-- Only the list of modes the games offer changes. Past sessions keep their mode and stay readable.
UPDATE "games" SET "modes" = '["clue", "relax"]'::jsonb WHERE "id" = 'mindword';
