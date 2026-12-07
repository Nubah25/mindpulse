-- DropForeignKey
ALTER TABLE "allergies" DROP CONSTRAINT "allergies_user_id_fkey";

-- AlterTable
ALTER TABLE "patient_profiles" DROP COLUMN "consent_analytics_opt_in",
DROP COLUMN "consent_share_with_counselor",
DROP COLUMN "consent_store_voice_audio",
DROP COLUMN "help_goals",
DROP COLUMN "preferred_games",
DROP COLUMN "prior_diagnosis",
DROP COLUMN "reminder_time",
DROP COLUMN "support_person_note",
ADD COLUMN     "bedtime" TEXT,
ADD COLUMN     "wake_time" TEXT;

-- DropTable
DROP TABLE "allergies";

-- DropEnum
DROP TYPE "PriorDiagnosis";


-- Data: the baseline screening becomes 5 questions (PHQ-4 + the PHQ-9 safety item):
--   phq9_1, phq9_2 (depression), gad7_1, gad7_2 (anxiety), phq9_9 (self-harm, asked last).
-- Adds a new active baseline set copied from the current 16-question one and retires the old
-- set (kept, inactive, because past assessments reference its questions). No-op on an empty
-- database (the seed then creates the 5-question set directly) or if already applied.
DO $$
DECLARE
  old_set UUID;
  new_set UUID;
BEGIN
  SELECT qs.id INTO old_set FROM "question_sets" qs
  WHERE qs."type" = 'baseline' AND qs."is_active"
  ORDER BY qs."version" DESC LIMIT 1;

  IF old_set IS NULL OR (SELECT count(*) FROM "questions" q WHERE q."set_id" = old_set) <= 5 THEN
    RETURN;
  END IF;

  new_set := gen_random_uuid();
  INSERT INTO "question_sets" ("id", "type", "version", "is_active", "updated_at")
  SELECT new_set, 'baseline', max("version") + 1, true, CURRENT_TIMESTAMP FROM "question_sets" WHERE "type" = 'baseline';

  INSERT INTO "questions" ("id", "set_id", "order", "key", "text", "text_bn", "answer_type", "options", "is_safety_item", "updated_at")
  SELECT gen_random_uuid(), new_set, o.ord, q."key", q."text", q."text_bn", q."answer_type", q."options", q."is_safety_item", CURRENT_TIMESTAMP
  FROM "questions" q
  JOIN (VALUES ('phq9_1', 1), ('phq9_2', 2), ('gad7_1', 3), ('gad7_2', 4), ('phq9_9', 5)) AS o(k, ord) ON o.k = q."key"
  WHERE q."set_id" = old_set;

  UPDATE "question_sets" SET "is_active" = false, "updated_at" = CURRENT_TIMESTAMP WHERE "id" = old_set;
END $$;
