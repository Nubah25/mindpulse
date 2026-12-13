-- Weekly Progress (replaces the daily and weekly check-ins): new kinds, record fields, a locked scoring key per question set, and the weekly reminder settings.
-- AlterEnum
ALTER TYPE "QuestionSetType" ADD VALUE 'weekly_progress';

-- AlterEnum
ALTER TYPE "CheckinKind" ADD VALUE 'weekly_progress';

-- AlterEnum
-- This migration adds more than one value to an enum.
-- With PostgreSQL versions 11 and earlier, this is not possible
-- in a single migration. This can be worked around by creating
-- multiple migrations, each migration adding only one value to
-- the enum.


ALTER TYPE "SupportTrigger" ADD VALUE 'weekly_progress_safety';
ALTER TYPE "SupportTrigger" ADD VALUE 'weekly_progress_pattern';

-- AlterTable
ALTER TABLE "patient_profiles" ADD COLUMN     "last_reminder_sent_at" TIMESTAMP(3),
ADD COLUMN     "nudge_sent_at" TIMESTAMP(3),
ADD COLUMN     "phq9_due_early_at" TIMESTAMP(3),
ADD COLUMN     "weekly_intro_seen_at" TIMESTAMP(3),
ADD COLUMN     "weekly_push_enabled" BOOLEAN NOT NULL DEFAULT true,
ADD COLUMN     "weekly_reminder_day" INTEGER NOT NULL DEFAULT 0,
ADD COLUMN     "weekly_reminder_time" TEXT NOT NULL DEFAULT '20:00';

-- AlterTable
ALTER TABLE "question_sets" ADD COLUMN     "scoring_key" TEXT;

-- AlterTable
ALTER TABLE "checkins" ADD COLUMN     "core_mood_score" INTEGER,
ADD COLUMN     "cycle_start" TIMESTAMP(3),
ADD COLUMN     "flags" TEXT[] DEFAULT ARRAY[]::TEXT[],
ADD COLUMN     "legacy" BOOLEAN NOT NULL DEFAULT false,
ADD COLUMN     "period_end" TIMESTAMP(3),
ADD COLUMN     "period_start" TIMESTAMP(3),
ADD COLUMN     "safety_answer" TEXT,
ADD COLUMN     "scores" JSONB,
ADD COLUMN     "scoring_key" TEXT,
ADD COLUMN     "sleep_chip" TEXT;

-- CreateIndex
CREATE UNIQUE INDEX "checkins_user_id_cycle_start_key" ON "checkins"("user_id", "cycle_start");

