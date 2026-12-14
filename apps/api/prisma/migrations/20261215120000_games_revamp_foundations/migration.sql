-- AlterTable
ALTER TABLE "game_sessions" ADD COLUMN     "client_id" UUID,
ADD COLUMN     "feeling_after" SMALLINT,
ADD COLUMN     "mode" TEXT;

-- AlterTable
ALTER TABLE "games" ADD COLUMN     "color_tokens" JSONB NOT NULL DEFAULT '{}',
ADD COLUMN     "good_for" TEXT,
ADD COLUMN     "modes" JSONB NOT NULL DEFAULT '[]',
ADD COLUMN     "sort_order" INTEGER NOT NULL DEFAULT 0,
ADD COLUMN     "thumbnail_key" TEXT;

-- CreateTable
CREATE TABLE "game_progress" (
    "id" UUID NOT NULL,
    "user_id" UUID NOT NULL,
    "game_id" TEXT NOT NULL,
    "state" JSONB NOT NULL,
    "platform" "Source" NOT NULL DEFAULT 'mobile',
    "client_updated_at" TIMESTAMP(3) NOT NULL,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "game_progress_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "game_settings" (
    "user_id" UUID NOT NULL,
    "sound_on" BOOLEAN NOT NULL DEFAULT true,
    "effects_volume" DOUBLE PRECISION NOT NULL DEFAULT 0.6,
    "music_volume" DOUBLE PRECISION NOT NULL DEFAULT 0.4,
    "haptics_on" BOOLEAN NOT NULL DEFAULT true,
    "options" JSONB NOT NULL DEFAULT '{}',
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "game_settings_pkey" PRIMARY KEY ("user_id")
);

-- CreateIndex
CREATE UNIQUE INDEX "game_progress_user_id_game_id_key" ON "game_progress"("user_id", "game_id");

-- CreateIndex
CREATE UNIQUE INDEX "game_sessions_user_id_client_id_key" ON "game_sessions"("user_id", "client_id");

-- AddForeignKey
ALTER TABLE "game_progress" ADD CONSTRAINT "game_progress_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "game_progress" ADD CONSTRAINT "game_progress_game_id_fkey" FOREIGN KEY ("game_id") REFERENCES "games"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "game_settings" ADD CONSTRAINT "game_settings_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;


-- ───────────── Data: the new Games section ─────────────
-- Retire the nine old games. Their rows stay (inactive) so past sessions remain readable in the person's
-- history; nothing is deleted.
UPDATE "games" SET "is_active" = false, "updated_at" = now()
WHERE "id" IN ('breathsync', 'thought_cloud_sorter', 'lantern_drift', 'tiny_steps_garden', 'perspective_lens',
               'grounding_54321', 'gratitude_constellation', 'echo_dialogue', 'soundscape_weaver');

-- Echoes of Joy stays, first in the hub.
UPDATE "games" SET "sort_order" = 1, "good_for" = 'memory', "thumbnail_key" = 'echoes_of_joy',
  "modes" = '["classic"]', "color_tokens" = '{"from":"#FFD8C2","to":"#F7B9C4","ink":"#3A2A2E"}', "updated_at" = now()
WHERE "id" = 'echoes_of_joy';

-- The four new games, switched off until each one is built and released.
INSERT INTO "games" ("id", "title", "title_bn", "config", "is_active", "sort_order", "good_for", "thumbnail_key", "modes", "color_tokens", "created_at", "updated_at") VALUES
  ('mindword',    'MindWord',    'মাইন্ডওয়ার্ড', '{}', false, 2, 'focus',         'mindword',    '["clue","daily","relax"]',       '{"from":"#B9D7CE","to":"#C8F0DF","ink":"#1F3C3A"}', now(), now()),
  ('candy_bloom', 'Candy Bloom', 'ক্যান্ডি ব্লুম',  '{}', false, 3, 'concentration', 'candy_bloom', '["levels","zen"]',               '{"from":"#F9C6DA","to":"#D9C8F3","ink":"#3B2747"}', now(), now()),
  ('fresh_slash', 'Fresh Slash', 'ফ্রেশ স্ল্যাশ',  '{}', false, 4, 'release',       'fresh_slash', '["release","zen","frenzy"]',     '{"from":"#FFB8A1","to":"#FFE38A","ink":"#4A2A12"}', now(), now()),
  ('mood_canvas', 'MoodCanvas',  'মুড ক্যানভাস',  '{}', false, 5, 'calm',          'mood_canvas', '["free","coloring"]',            '{"from":"#BFE0F7","to":"#D8CBF2","ink":"#1E2F4A"}', now(), now())
ON CONFLICT ("id") DO NOTHING;
