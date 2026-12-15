-- Fresh Slash is built (phase 5): switch it on. Its fruit and timings ship inside the game; its config stays {}.
-- Release mode's "Still feeling a lot?" card logs a comfort support event with its own trigger.
ALTER TYPE "SupportTrigger" ADD VALUE 'game_frustration';
UPDATE "games" SET "is_active" = true, "updated_at" = now() WHERE "id" = 'fresh_slash';
