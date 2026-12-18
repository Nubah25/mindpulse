-- Safe Box content on the server, so one account sees the same items on Android and the web.
-- Only a new table: nothing existing is changed or removed.
CREATE TABLE "safebox_items" (
    "id" TEXT NOT NULL,
    "user_id" UUID NOT NULL,
    "kind" "SafeBoxKind" NOT NULL,
    "title" TEXT NOT NULL,
    "body" TEXT,
    "file_key" TEXT,
    "file_mime" TEXT,
    "file_size" INTEGER,
    "created_at" TIMESTAMP(3) NOT NULL,
    "updated_at" TIMESTAMP(3) NOT NULL,
    "deleted_at" TIMESTAMP(3),

    CONSTRAINT "safebox_items_pkey" PRIMARY KEY ("id"),
    CONSTRAINT "safebox_items_id_check" CHECK ("id" ~ '^[A-Za-z0-9-]{8,64}$')
);

CREATE INDEX "safebox_items_user_id_updated_at_idx" ON "safebox_items"("user_id", "updated_at");

ALTER TABLE "safebox_items" ADD CONSTRAINT "safebox_items_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;
