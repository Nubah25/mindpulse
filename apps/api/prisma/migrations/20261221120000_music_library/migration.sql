-- Music phase 4: Recently Played, and playlists that can be restored after deleting (Undo).

ALTER TABLE "playlists" ADD COLUMN "deleted_at" TIMESTAMP(3);

CREATE TABLE "music_recent" (
    "user_id" UUID NOT NULL,
    "track_id" UUID NOT NULL,
    "last_played_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "music_recent_pkey" PRIMARY KEY ("user_id","track_id")
);

CREATE INDEX "music_recent_user_id_last_played_at_idx" ON "music_recent"("user_id", "last_played_at");

ALTER TABLE "music_recent" ADD CONSTRAINT "music_recent_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "music_recent" ADD CONSTRAINT "music_recent_track_id_fkey" FOREIGN KEY ("track_id") REFERENCES "music_tracks"("id") ON DELETE CASCADE ON UPDATE CASCADE;
