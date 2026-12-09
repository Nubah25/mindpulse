-- Companion memory: durable, encrypted facts the person shared with the chatbot.
CREATE TABLE "companion_memories" (
    "id" UUID NOT NULL,
    "user_id" UUID NOT NULL,
    "key" TEXT NOT NULL,
    "fact" TEXT NOT NULL,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,
    CONSTRAINT "companion_memories_pkey" PRIMARY KEY ("id")
);
CREATE UNIQUE INDEX "companion_memories_user_id_key_key" ON "companion_memories"("user_id", "key");
ALTER TABLE "companion_memories" ADD CONSTRAINT "companion_memories_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;
