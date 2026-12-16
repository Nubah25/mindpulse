-- CreateEnum
CREATE TYPE "MusicAvailability" AS ENUM ('ok', 'unavailable');

-- AlterEnum
ALTER TYPE "MusicSource" ADD VALUE 'audius';

-- AlterTable
ALTER TABLE "music_tracks" ADD COLUMN     "availability" "MusicAvailability" NOT NULL DEFAULT 'ok',
ADD COLUMN     "blocked_at" TIMESTAMP(3),
ADD COLUMN     "is_blocked" BOOLEAN NOT NULL DEFAULT false,
ADD COLUMN     "last_checked_at" TIMESTAMP(3),
ALTER COLUMN "title" DROP NOT NULL,
ALTER COLUMN "artist" DROP NOT NULL;

-- CreateTable
CREATE TABLE "music_cache" (
    "key" TEXT NOT NULL,
    "value" JSONB NOT NULL,
    "expires_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "music_cache_pkey" PRIMARY KEY ("key")
);

-- CreateTable
CREATE TABLE "music_provider_usage" (
    "provider" TEXT NOT NULL,
    "month" TEXT NOT NULL,
    "count" INTEGER NOT NULL DEFAULT 0,
    "updated_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "music_provider_usage_pkey" PRIMARY KEY ("provider","month")
);

-- CreateTable
CREATE TABLE "music_categories" (
    "id" TEXT NOT NULL,
    "config" JSONB NOT NULL,
    "updated_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "music_categories_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "music_cache_expires_at_idx" ON "music_cache"("expires_at");


-- Provider songs keep only a reference and a short label: audio links, artwork links and details now load
-- live from the provider (Audius / Jamendo terms). Bundled (our own) and YouTube (oEmbed) rows are unchanged.
-- Nothing is deleted: favourites, playlists, opinions and listening history keep pointing at the same rows.
UPDATE "music_tracks" SET "stream_url" = NULL, "artwork_url" = NULL, "duration_sec" = NULL, "licence" = NULL
WHERE "source" = 'jamendo';
