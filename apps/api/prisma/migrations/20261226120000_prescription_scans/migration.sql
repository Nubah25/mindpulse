-- CreateEnum
CREATE TYPE "RxSource" AS ENUM ('manual', 'scan');

-- CreateEnum
CREATE TYPE "RxStatus" AS ENUM ('active', 'paused', 'completed', 'stopped');

-- CreateEnum
CREATE TYPE "ScanStatus" AS ENUM ('processing', 'needs_review', 'confirmed', 'failed', 'discarded');

-- AlterTable
ALTER TABLE "patient_profiles" ADD COLUMN     "keep_prescription_photos" BOOLEAN NOT NULL DEFAULT true,
ADD COLUMN     "med_daily_times" JSONB,
ADD COLUMN     "med_meal_offsets" JSONB,
ADD COLUMN     "med_times_checked_at" TIMESTAMP(3),
ADD COLUMN     "rx_scan_consent_at" TIMESTAMP(3);

-- AlterTable
ALTER TABLE "user_prescriptions" ADD COLUMN     "end_date" DATE,
ADD COLUMN     "form" TEXT,
ADD COLUMN     "instructions_text" TEXT,
ADD COLUMN     "phases" JSONB,
ADD COLUMN     "scan_id" UUID,
ADD COLUMN     "source" "RxSource" NOT NULL DEFAULT 'manual',
ADD COLUMN     "start_date" DATE,
ADD COLUMN     "status" "RxStatus" NOT NULL DEFAULT 'active',
ADD COLUMN     "strength_text" TEXT;

-- CreateTable
CREATE TABLE "prescription_scans" (
    "id" UUID NOT NULL,
    "user_id" UUID NOT NULL,
    "client_scan_id" UUID NOT NULL,
    "image_keys" TEXT[],
    "image_mimes" TEXT[],
    "image_sha256" TEXT[],
    "status" "ScanStatus" NOT NULL DEFAULT 'processing',
    "extraction" TEXT,
    "model_name" TEXT,
    "model_version" TEXT,
    "doctor_name_note" TEXT,
    "prescribed_on" DATE,
    "error_code" TEXT,
    "attempts" INTEGER NOT NULL DEFAULT 0,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,
    "confirmed_at" TIMESTAMP(3),
    "image_deleted_at" TIMESTAMP(3),
    "cleanup_notice_at" TIMESTAMP(3),

    CONSTRAINT "prescription_scans_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "prescription_scans_user_id_created_at_idx" ON "prescription_scans"("user_id", "created_at");

-- CreateIndex
CREATE INDEX "prescription_scans_status_updated_at_idx" ON "prescription_scans"("status", "updated_at");

-- CreateIndex
CREATE UNIQUE INDEX "prescription_scans_user_id_client_scan_id_key" ON "prescription_scans"("user_id", "client_scan_id");

-- AddForeignKey
ALTER TABLE "user_prescriptions" ADD CONSTRAINT "user_prescriptions_scan_id_fkey" FOREIGN KEY ("scan_id") REFERENCES "prescription_scans"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "prescription_scans" ADD CONSTRAINT "prescription_scans_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;


-- Existing medicines become one daily phase at exactly their current times, typed in by hand.
-- Their reminders (past answers included) are untouched. Start date: the local day they were added.
UPDATE "user_prescriptions" AS up
SET "phases" = jsonb_build_array(jsonb_build_object(
      'slots', '{}'::jsonb,
      'slotTimes', '{}'::jsonb,
      'times', COALESCE(up."schedule"->'times', '[]'::jsonb),
      'meal', 'none',
      'repeat', 'daily',
      'weekday', NULL,
      'duration', NULL,
      'asNeeded', false
    )),
    "start_date" = (up."created_at" AT TIME ZONE 'UTC' AT TIME ZONE COALESCE(
      (SELECT pp."timezone" FROM "patient_profiles" pp WHERE pp."user_id" = up."user_id"), 'Asia/Dhaka'))::date,
    "status" = CASE WHEN up."active" THEN 'active'::"RxStatus" ELSE 'stopped'::"RxStatus" END
WHERE up."phases" IS NULL;
