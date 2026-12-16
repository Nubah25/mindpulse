-- MoodCanvas is built (phase 6): its coloring designs, the pictures people choose to sync, and switching it on.
-- The 82 built-in designs are copied into mood_canvas_designs by the API the first time they're needed
-- (from prisma/mood-canvas-designs.json), so this migration stays small.

-- CreateTable
CREATE TABLE "mood_canvas_designs" (
    "id" TEXT NOT NULL,
    "title" TEXT NOT NULL,
    "category" TEXT NOT NULL,
    "difficulty" TEXT NOT NULL,
    "regions" INTEGER NOT NULL,
    "svg" TEXT NOT NULL,
    "built_in" BOOLEAN NOT NULL DEFAULT false,
    "source" TEXT NOT NULL,
    "licence" TEXT NOT NULL,
    "is_active" BOOLEAN NOT NULL DEFAULT true,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "mood_canvas_designs_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "mood_canvas_artworks" (
    "user_id" UUID NOT NULL,
    "id" TEXT NOT NULL,
    "mode" TEXT NOT NULL,
    "title" TEXT NOT NULL,
    "design_id" TEXT,
    "category" TEXT,
    "difficulty" TEXT,
    "completed" BOOLEAN NOT NULL DEFAULT false,
    "progress" DOUBLE PRECISION NOT NULL DEFAULT 0,
    "png" TEXT NOT NULL,
    "thumb" TEXT,
    "state" TEXT NOT NULL,
    "size_bytes" INTEGER NOT NULL,
    "client_created_at" TIMESTAMP(3) NOT NULL,
    "client_updated_at" TIMESTAMP(3) NOT NULL,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "mood_canvas_artworks_pkey" PRIMARY KEY ("user_id","id")
);

-- CreateIndex
CREATE INDEX "mood_canvas_designs_category_is_active_idx" ON "mood_canvas_designs"("category", "is_active");

-- AddForeignKey
ALTER TABLE "mood_canvas_artworks" ADD CONSTRAINT "mood_canvas_artworks_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;


-- Coloring first: it's the calm default (the hub suggests it for "Stressed"); Free Painting is the second button.
UPDATE "games" SET "is_active" = true, "modes" = '["coloring","free"]'::jsonb, "updated_at" = now() WHERE "id" = 'mood_canvas';
