-- CreateEnum
CREATE TYPE "user_role" AS ENUM ('ADMIN', 'COURIER');

-- CreateTable
CREATE TABLE "users" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "full_name" TEXT NOT NULL,
    "phone" TEXT NOT NULL,
    "role" "user_role" NOT NULL,
    "is_active" BOOLEAN NOT NULL DEFAULT true,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "users_pkey" PRIMARY KEY ("id"),
    CONSTRAINT "users_phone_format_check" CHECK ("phone" ~ '^[0-9]{10}$'),
    CONSTRAINT "users_full_name_not_blank_check" CHECK (length(btrim("full_name")) > 0)
);

-- CreateIndex
CREATE UNIQUE INDEX "users_phone_key" ON "users"("phone");
