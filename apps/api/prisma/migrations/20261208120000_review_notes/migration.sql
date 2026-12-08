-- AlterTable
ALTER TABLE "medicine_library" ADD COLUMN     "review_note" TEXT;

-- AlterTable
ALTER TABLE "prescription_uploads" ADD COLUMN     "review_note" TEXT,
ADD COLUMN     "reviewed_by" UUID;

