-- Weekly Progress, data step (a separate migration: new enum values can't be used in the transaction that adds them).

-- 1. Keep every old daily and weekly check-in, readable for reports and export, but never scored again.
UPDATE "checkins" SET "legacy" = true WHERE "kind" IN ('daily', 'weekly');
UPDATE "question_sets" SET "is_active" = false WHERE "type" IN ('daily', 'weekly');

-- 2. The Weekly Progress question set, scoring key wp-v1 (scoring keys, item order and option scores are locked;
--    wording edits in the admin console make a new version with the same key).
--    Bangla wording: to be reviewed by a native speaker.
DO $$
DECLARE set_id uuid := gen_random_uuid();
  freq jsonb := '[{"value":0,"label":"Not at all","labelBn":"একদম না"},{"value":1,"label":"Several days","labelBn":"কয়েক দিন"},{"value":2,"label":"More than half the days","labelBn":"অর্ধেকের বেশি দিন"},{"value":3,"label":"Nearly every day","labelBn":"প্রায় প্রতিদিন"}]';
BEGIN
  IF EXISTS (SELECT 1 FROM "question_sets" WHERE "type" = 'weekly_progress') THEN RETURN; END IF;
  INSERT INTO "question_sets" ("id", "type", "version", "is_active", "scoring_key", "created_at", "updated_at")
  VALUES (set_id, 'weekly_progress', 1, true, 'wp-v1', now(), now());
  INSERT INTO "questions" ("id", "set_id", "order", "key", "text", "text_bn", "answer_type", "options", "is_safety_item", "created_at", "updated_at") VALUES
  (gen_random_uuid(), set_id, 1, 'wp_overall',
   'Over the past 7 days, how would you rate your overall mental and emotional health?',
   'গত ৭ দিনে আপনার সামগ্রিক মানসিক ও আবেগের অবস্থা কেমন ছিল?',
   'choice', '[{"value":0,"label":"Good","labelBn":"ভালো"},{"value":1,"label":"Okay","labelBn":"মোটামুটি"},{"value":2,"label":"Not so good","labelBn":"খুব একটা ভালো না"},{"value":3,"label":"Poor","labelBn":"খারাপ"}]', false, now(), now()),
  (gen_random_uuid(), set_id, 2, 'wp_sleep',
   'Over the past 7 days, how often did you have trouble with sleep — falling asleep, staying asleep, waking too early, or sleeping much more than usual?',
   'গত ৭ দিনে কতবার ঘুম নিয়ে সমস্যা হয়েছে — ঘুম আসতে দেরি, ঘুম ভেঙে যাওয়া, খুব ভোরে উঠে পড়া, বা স্বাভাবিকের চেয়ে অনেক বেশি ঘুমানো?',
   'likert_0_3', freq, false, now(), now()),
  (gen_random_uuid(), set_id, 3, 'wp_interest',
   'Over the past 7 days, how often did you have little interest or pleasure in doing things you usually enjoy?',
   'গত ৭ দিনে কতবার এমন হয়েছে যে সাধারণত যা করতে ভালো লাগে, তাতে আগ্রহ বা আনন্দ কম পেয়েছেন?',
   'likert_0_3', freq, false, now(), now()),
  (gen_random_uuid(), set_id, 4, 'wp_energy',
   'Over the past 7 days, how often did you feel tired or low on energy, so that studying, work or daily tasks felt hard to get through?',
   'গত ৭ দিনে কতবার এতটা ক্লান্ত বা শক্তিহীন লেগেছে যে পড়াশোনা, কাজ বা প্রতিদিনের কাজ শেষ করা কঠিন মনে হয়েছে?',
   'likert_0_3', freq, false, now(), now()),
  (gen_random_uuid(), set_id, 5, 'wp_mood',
   'Over the past 7 days, how often did you feel down, sad, or hopeless?',
   'গত ৭ দিনে কতবার মন খারাপ, দুঃখ বা হতাশা লেগেছে?',
   'likert_0_3', freq, false, now(), now()),
  -- Not scored: asked only when the sleep answer is 1 or more.
  (gen_random_uuid(), set_id, 6, 'wp_sleep_detail',
   'Mostly:', 'বেশিরভাগ সময়:',
   'choice', '[{"value":"too_little","label":"Sleeping too little","labelBn":"খুব কম ঘুম"},{"value":"too_much","label":"Sleeping too much","labelBn":"খুব বেশি ঘুম"},{"value":"broken","label":"Broken sleep","labelBn":"ঘুম বারবার ভেঙে যাওয়া"}]', false, now(), now()),
  -- Not scored: the safety follow-up, asked only when mood ≥ 2, overall = Poor, or total ≥ 10.
  (gen_random_uuid(), set_id, 7, 'wp_safety',
   'In the past 7 days, have you had thoughts that you''d be better off dead, or of hurting yourself?',
   'গত ৭ দিনে কি কখনো মনে হয়েছে যে মরে গেলে ভালো হতো, বা নিজেকে আঘাত করার কথা ভেবেছেন?',
   'choice', '[{"value":"no","label":"No","labelBn":"না"},{"value":"yes","label":"Yes","labelBn":"হ্যাঁ"},{"value":"declined","label":"I''d rather not say","labelBn":"বলতে চাই না"}]', true, now(), now());
END $$;
