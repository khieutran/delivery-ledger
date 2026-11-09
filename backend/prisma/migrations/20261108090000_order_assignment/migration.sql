-- CreateEnum
CREATE TYPE "order_event_type" AS ENUM ('ASSIGNED', 'REASSIGNED', 'UNASSIGNED', 'CANCELLED', 'DETAILS_CHANGED', 'CONTACT_SUCCEEDED', 'CONTACT_FAILED');

-- CreateEnum
CREATE TYPE "device_platform" AS ENUM ('ANDROID', 'IOS');

-- CreateEnum
CREATE TYPE "notification_kind" AS ENUM ('ORDERS_ASSIGNED', 'ORDER_UNASSIGNED', 'ORDER_CANCELLED', 'ORDER_CHANGED');

-- CreateEnum
CREATE TYPE "notification_status" AS ENUM ('PENDING', 'SENT', 'FAILED', 'FAKE');

-- AlterEnum
-- This migration adds more than one value to an enum.
-- With PostgreSQL versions 11 and earlier, this is not possible
-- in a single migration. This can be worked around by creating
-- multiple migrations, each migration adding only one value to
-- the enum.


ALTER TYPE "order_status" ADD VALUE 'ASSIGNED' BEFORE 'CANCELLED';
ALTER TYPE "order_status" ADD VALUE 'CONTACTED' BEFORE 'CANCELLED';

-- AlterTable
ALTER TABLE "orders" ADD COLUMN     "assigned_at" TIMESTAMPTZ(6),
ADD COLUMN     "assignee_id" UUID,
ADD COLUMN     "failed_contact_count" INTEGER NOT NULL DEFAULT 0;

-- CreateTable
CREATE TABLE "order_events" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "order_id" UUID NOT NULL,
    "type" "order_event_type" NOT NULL,
    "actor_id" UUID NOT NULL,
    "from_assignee_id" UUID,
    "to_assignee_id" UUID,
    "note" TEXT NOT NULL DEFAULT '',
    "phone" TEXT,
    "client_id" UUID,
    "recorded_at" TIMESTAMPTZ(6) NOT NULL,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "order_events_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "devices" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "token" TEXT NOT NULL,
    "user_id" UUID NOT NULL,
    "session_id" UUID NOT NULL,
    "platform" "device_platform" NOT NULL,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "devices_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "notifications" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "recipient_id" UUID NOT NULL,
    "kind" "notification_kind" NOT NULL,
    "title" TEXT NOT NULL,
    "body" TEXT NOT NULL,
    "data" JSONB NOT NULL,
    "status" "notification_status" NOT NULL DEFAULT 'PENDING',
    "error" TEXT,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "sent_at" TIMESTAMPTZ(6),

    CONSTRAINT "notifications_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "order_events_client_id_key" ON "order_events"("client_id");

-- CreateIndex
CREATE INDEX "order_events_order_id_recorded_at_idx" ON "order_events"("order_id", "recorded_at");

-- CreateIndex
CREATE UNIQUE INDEX "devices_token_key" ON "devices"("token");

-- CreateIndex
CREATE INDEX "devices_user_id_idx" ON "devices"("user_id");

-- CreateIndex
CREATE INDEX "notifications_status_created_at_idx" ON "notifications"("status", "created_at");

-- CreateIndex
CREATE INDEX "orders_assignee_id_ceremony_date_idx" ON "orders"("assignee_id", "ceremony_date");

-- AddForeignKey
ALTER TABLE "orders" ADD CONSTRAINT "orders_assignee_id_fkey" FOREIGN KEY ("assignee_id") REFERENCES "users"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "order_events" ADD CONSTRAINT "order_events_order_id_fkey" FOREIGN KEY ("order_id") REFERENCES "orders"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "order_events" ADD CONSTRAINT "order_events_actor_id_fkey" FOREIGN KEY ("actor_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "order_events" ADD CONSTRAINT "order_events_from_assignee_id_fkey" FOREIGN KEY ("from_assignee_id") REFERENCES "users"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "order_events" ADD CONSTRAINT "order_events_to_assignee_id_fkey" FOREIGN KEY ("to_assignee_id") REFERENCES "users"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "devices" ADD CONSTRAINT "devices_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "devices" ADD CONSTRAINT "devices_session_id_fkey" FOREIGN KEY ("session_id") REFERENCES "sessions"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "notifications" ADD CONSTRAINT "notifications_recipient_id_fkey" FOREIGN KEY ("recipient_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;


-- Ràng buộc người giữ đơn theo trạng thái. So sánh dạng text vì giá trị enum vừa thêm
-- chưa dùng được trực tiếp trong cùng giao dịch.
ALTER TABLE "orders" ADD CONSTRAINT "orders_assignee_matches_status" CHECK (
  CASE "status"::text
    WHEN 'NEW' THEN "assignee_id" IS NULL
    WHEN 'ASSIGNED' THEN "assignee_id" IS NOT NULL
    WHEN 'CONTACTED' THEN "assignee_id" IS NOT NULL
    ELSE true
  END
);
ALTER TABLE "orders" ADD CONSTRAINT "orders_failed_contact_count_not_negative" CHECK ("failed_contact_count" >= 0);
ALTER TABLE "order_events" ADD CONSTRAINT "order_events_note_length" CHECK (char_length("note") <= 500);
