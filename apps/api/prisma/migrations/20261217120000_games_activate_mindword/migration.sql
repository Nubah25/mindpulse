-- MindWord is built (phase 3): switch it on. Its words ship inside the game; the admin config only adds or hides
-- words, so it starts as empty lists (an admin's existing config is left alone).
UPDATE "games" SET "is_active" = true, "updated_at" = now() WHERE "id" = 'mindword';
UPDATE "games" SET "config" = '{"words":[],"hide":[]}', "updated_at" = now() WHERE "id" = 'mindword' AND "config" = '{}'::jsonb;
