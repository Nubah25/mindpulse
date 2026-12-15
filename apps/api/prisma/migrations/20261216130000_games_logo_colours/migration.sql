-- Each game's colours now follow its new logo's gradient (start → end); the text ink is unchanged.
UPDATE "games" SET "color_tokens" = '{"from":"#F9BE9E","to":"#EC8EA8","ink":"#3A2A2E"}', "updated_at" = now() WHERE "id" = 'echoes_of_joy';
UPDATE "games" SET "color_tokens" = '{"from":"#AEDABF","to":"#5DAA98","ink":"#1F3C3A"}', "updated_at" = now() WHERE "id" = 'mindword';
UPDATE "games" SET "color_tokens" = '{"from":"#F7A9C4","to":"#B7A2EA","ink":"#3B2747"}', "updated_at" = now() WHERE "id" = 'candy_bloom';
UPDATE "games" SET "color_tokens" = '{"from":"#FF9F80","to":"#FFD26C","ink":"#4A2A12"}', "updated_at" = now() WHERE "id" = 'fresh_slash';
UPDATE "games" SET "color_tokens" = '{"from":"#9CD2F2","to":"#C0A6EE","ink":"#1E2F4A"}', "updated_at" = now() WHERE "id" = 'mood_canvas';
