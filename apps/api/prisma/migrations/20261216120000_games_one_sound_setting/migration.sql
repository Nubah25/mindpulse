-- One sound setting for the games: on/off and one volume. There is no game music any more, so the separate
-- effects and music volumes become a single `volume`, keeping each person's effects volume.
ALTER TABLE "game_settings" ADD COLUMN "volume" DOUBLE PRECISION NOT NULL DEFAULT 0.6;
UPDATE "game_settings" SET "volume" = "effects_volume";
ALTER TABLE "game_settings" DROP COLUMN "effects_volume";
ALTER TABLE "game_settings" DROP COLUMN "music_volume";
