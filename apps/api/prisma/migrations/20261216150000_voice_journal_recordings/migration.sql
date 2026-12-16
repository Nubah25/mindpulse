-- CreateEnum
CREATE TYPE "AudioStatus" AS ENUM ('ready', 'missing', 'deleted');

-- AlterEnum
ALTER TYPE "SupportTrigger" ADD VALUE 'voice_low_mood';

-- AlterTable
ALTER TABLE "journal_entries" ADD COLUMN     "audio_duration_ms" INTEGER,
ADD COLUMN     "audio_key" TEXT,
ADD COLUMN     "audio_mime" TEXT,
ADD COLUMN     "audio_playback_key" TEXT,
ADD COLUMN     "audio_sha256" TEXT,
ADD COLUMN     "audio_size_bytes" INTEGER,
ADD COLUMN     "audio_status" "AudioStatus",
ADD COLUMN     "client_entry_id" UUID,
ADD COLUMN     "mood" INTEGER,
ADD COLUMN     "recorded_at" TIMESTAMP(3),
ADD COLUMN     "title" TEXT,
ADD COLUMN     "waveform" JSONB;

-- CreateTable
CREATE TABLE "stored_files" (
    "key" TEXT NOT NULL,
    "user_id" UUID,
    "data" BYTEA NOT NULL,
    "mime_type" TEXT NOT NULL,
    "size_bytes" INTEGER NOT NULL,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "stored_files_pkey" PRIMARY KEY ("key")
);

-- CreateTable
CREATE TABLE "storage_deletions" (
    "key" TEXT NOT NULL,
    "attempts" INTEGER NOT NULL DEFAULT 0,
    "last_tried_at" TIMESTAMP(3),
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "storage_deletions_pkey" PRIMARY KEY ("key")
);

-- CreateIndex
CREATE INDEX "stored_files_user_id_idx" ON "stored_files"("user_id");

-- CreateIndex
CREATE UNIQUE INDEX "journal_entries_user_id_client_entry_id_key" ON "journal_entries"("user_id", "client_entry_id");

-- AddForeignKey
ALTER TABLE "stored_files" ADD CONSTRAINT "stored_files_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;


-- Older entries. Nothing is deleted: transcripts stay in place (no longer returned for entries with audio).
-- An audio reference, if any was ever written, becomes the new key.
UPDATE "journal_entries" SET "audio_key" = "audio_url", "audio_status" = 'ready' WHERE "audio_url" IS NOT NULL AND "deleted_at" IS NULL;
-- An older voice entry whose audio wasn't kept: its text stays visible, labelled as such.
UPDATE "journal_entries" SET "audio_status" = 'missing' WHERE "type" = 'voice' AND "audio_url" IS NULL AND "deleted_at" IS NULL;
