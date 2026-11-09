-- CreateEnum
CREATE TYPE "run_cancel_reason" AS ENUM ('COURIER', 'REASSIGNED', 'UNASSIGNED', 'ORDER_CANCELLED');

-- CreateEnum
CREATE TYPE "run_gps_state" AS ENUM ('OK', 'GAP', 'NONE');

-- AlterEnum
-- This migration adds more than one value to an enum.
-- With PostgreSQL versions 11 and earlier, this is not possible
-- in a single migration. This can be worked around by creating
-- multiple migrations, each migration adding only one value to
-- the enum.


ALTER TYPE "order_event_type" ADD VALUE 'RUN_STARTED';
ALTER TYPE "order_event_type" ADD VALUE 'RUN_CANCELLED';
ALTER TYPE "order_event_type" ADD VALUE 'ARRIVED';
ALTER TYPE "order_event_type" ADD VALUE 'KM_EDITED';

-- AlterEnum
-- This migration adds more than one value to an enum.
-- With PostgreSQL versions 11 and earlier, this is not possible
-- in a single migration. This can be worked around by creating
-- multiple migrations, each migration adding only one value to
-- the enum.


-- Chèn trước CANCELLED để thứ tự theo đúng vòng đời đơn.
ALTER TYPE "order_status" ADD VALUE 'ON_THE_WAY' BEFORE 'CANCELLED';
ALTER TYPE "order_status" ADD VALUE 'ARRIVED' BEFORE 'CANCELLED';

-- AlterTable
ALTER TABLE "company_settings" ADD COLUMN     "late_minutes" INTEGER NOT NULL DEFAULT 30;

-- CreateTable
CREATE TABLE "runs" (
    "id" UUID NOT NULL,
    "order_id" UUID NOT NULL,
    "courier_id" UUID NOT NULL,
    "started_at" TIMESTAMPTZ(6) NOT NULL,
    "arrived_at" TIMESTAMPTZ(6),
    "cancelled_at" TIMESTAMPTZ(6),
    "cancel_reason" "run_cancel_reason",
    "gps_meters" INTEGER,
    "edited_meters" INTEGER,
    "edited_by_id" UUID,
    "edit_reason" TEXT NOT NULL DEFAULT '',
    "gps_state" "run_gps_state" NOT NULL DEFAULT 'OK',
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "runs_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "run_points" (
    "run_id" UUID NOT NULL,
    "seq" INTEGER NOT NULL,
    "lat" DOUBLE PRECISION NOT NULL,
    "lng" DOUBLE PRECISION NOT NULL,
    "accuracy" REAL NOT NULL,
    "recorded_at" TIMESTAMPTZ(6) NOT NULL,

    CONSTRAINT "run_points_pkey" PRIMARY KEY ("run_id","seq")
);

-- CreateTable
CREATE TABLE "run_photos" (
    "run_id" UUID NOT NULL,
    "file_name" TEXT NOT NULL,
    "taken_at" TIMESTAMPTZ(6) NOT NULL,
    "lat" DOUBLE PRECISION,
    "lng" DOUBLE PRECISION,
    "accuracy" REAL,
    "size_bytes" INTEGER NOT NULL,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "run_photos_pkey" PRIMARY KEY ("run_id")
);

-- CreateIndex
CREATE INDEX "runs_order_id_idx" ON "runs"("order_id");

-- CreateIndex
CREATE INDEX "run_points_recorded_at_idx" ON "run_points"("recorded_at");

-- CreateIndex
CREATE INDEX "run_photos_created_at_idx" ON "run_photos"("created_at");

-- AddForeignKey
ALTER TABLE "runs" ADD CONSTRAINT "runs_order_id_fkey" FOREIGN KEY ("order_id") REFERENCES "orders"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "runs" ADD CONSTRAINT "runs_courier_id_fkey" FOREIGN KEY ("courier_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "runs" ADD CONSTRAINT "runs_edited_by_id_fkey" FOREIGN KEY ("edited_by_id") REFERENCES "users"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "run_points" ADD CONSTRAINT "run_points_run_id_fkey" FOREIGN KEY ("run_id") REFERENCES "runs"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "run_photos" ADD CONSTRAINT "run_photos_run_id_fkey" FOREIGN KEY ("run_id") REFERENCES "runs"("id") ON DELETE CASCADE ON UPDATE CASCADE;


-- Ngưỡng cảnh báo trễ
ALTER TABLE "company_settings" ADD CONSTRAINT "company_settings_late_minutes_range" CHECK ("late_minutes" BETWEEN 10 AND 120);

-- Lượt chạy: không vừa tới vừa hủy; quãng đường trong khoảng hợp lệ; lý do hủy đi cùng thời điểm hủy
ALTER TABLE "runs" ADD CONSTRAINT "runs_not_arrived_and_cancelled" CHECK ("arrived_at" IS NULL OR "cancelled_at" IS NULL);
ALTER TABLE "runs" ADD CONSTRAINT "runs_cancel_reason_with_time" CHECK (("cancelled_at" IS NULL) = ("cancel_reason" IS NULL));
ALTER TABLE "runs" ADD CONSTRAINT "runs_gps_meters_range" CHECK ("gps_meters" IS NULL OR "gps_meters" BETWEEN 0 AND 500000);
ALTER TABLE "runs" ADD CONSTRAINT "runs_edited_meters_range" CHECK ("edited_meters" IS NULL OR "edited_meters" BETWEEN 0 AND 500000);

-- Một lượt đang mở mỗi nhân viên; một lượt chưa hủy mỗi đơn
CREATE UNIQUE INDEX "runs_one_open_per_courier" ON "runs"("courier_id") WHERE "arrived_at" IS NULL AND "cancelled_at" IS NULL;
CREATE UNIQUE INDEX "runs_one_live_per_order" ON "runs"("order_id") WHERE "cancelled_at" IS NULL;

-- Điểm vị trí trong khoảng hợp lệ
ALTER TABLE "run_points" ADD CONSTRAINT "run_points_lat_range" CHECK ("lat" BETWEEN -90 AND 90);
ALTER TABLE "run_points" ADD CONSTRAINT "run_points_lng_range" CHECK ("lng" BETWEEN -180 AND 180);
