-- Retired game modes: MindWord's Daily Word, Candy Bloom's Zen Garden, Fresh Slash's Release and Zen Orchard.
-- Only the list of modes the games offer changes. Past sessions keep their mode and stay readable.
UPDATE "games" SET "modes" = '["clue", "relax"]'::jsonb WHERE "id" = 'mindword';
UPDATE "games" SET "modes" = '["levels"]'::jsonb WHERE "id" = 'candy_bloom';
UPDATE "games" SET "modes" = '["frenzy"]'::jsonb WHERE "id" = 'fresh_slash';
