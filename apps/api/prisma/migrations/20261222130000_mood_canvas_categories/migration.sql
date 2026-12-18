-- MoodCanvas categories. Three nature scenes were filed under Flowers; they belong in Landscapes.
-- (The 19 new built-in designs are copied in by the API, as the others were.)
UPDATE "mood_canvas_designs" SET "category" = 'landscapes'
  WHERE "built_in" = true AND "id" IN ('nature-mushrooms', 'nature-branch', 'nature-tree');

-- Every design has exactly one category from the fixed list (the API's MOOD_CANVAS_CATEGORIES and the game's
-- designCategories; a test keeps the three in step).
ALTER TABLE "mood_canvas_designs" ADD CONSTRAINT "mood_canvas_designs_category_check"
  CHECK ("category" IN ('flowers', 'landscapes', 'animals', 'space', 'butterflies', 'cozy', 'ocean', 'happy', 'mandala', 'inspirational'));
