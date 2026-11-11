-- CreateEnum
CREATE TYPE "payment_method" AS ENUM ('CASH', 'TRANSFER', 'NONE');

-- CreateEnum
CREATE TYPE "completion_photo_kind" AS ENUM ('BEFORE', 'AFTER', 'OVERVIEW', 'EXTRA', 'TRANSFER');

-- AlterEnum
-- This migration adds more than one value to an enum.
-- With PostgreSQL versions 11 and earlier, this is not possible
-- in a single migration. This can be worked around by creating
-- multiple migrations, each migration adding only one value to
-- the enum.


ALTER TYPE "order_event_type" ADD VALUE 'COMPLETED';
ALTER TYPE "order_event_type" ADD VALUE 'WAGE_CHANGED';
ALTER TYPE "order_event_type" ADD VALUE 'RECONCILED';

-- AlterEnum
-- Chèn trước CANCELLED để thứ tự theo đúng vòng đời đơn.
ALTER TYPE "order_status" ADD VALUE 'COMPLETED' BEFORE 'CANCELLED';

-- AlterTable
ALTER TABLE "company_settings" ADD COLUMN     "bank_account" TEXT NOT NULL DEFAULT '',
ADD COLUMN     "bank_account_name" TEXT NOT NULL DEFAULT '',
ADD COLUMN     "bank_bin" TEXT NOT NULL DEFAULT '';

-- CreateTable
CREATE TABLE "completion_photos" (
    "id" UUID NOT NULL,
    "order_id" UUID NOT NULL,
    "courier_id" UUID NOT NULL,
    "kind" "completion_photo_kind" NOT NULL,
    "file_name" TEXT NOT NULL,
    "taken_at" TIMESTAMPTZ(6) NOT NULL,
    "lat" DOUBLE PRECISION,
    "lng" DOUBLE PRECISION,
    "accuracy" REAL,
    "size_bytes" INTEGER NOT NULL,
    "completion_id" UUID,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "completion_photos_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "order_completions" (
    "id" UUID NOT NULL,
    "order_id" UUID NOT NULL,
    "courier_id" UUID NOT NULL,
    "completed_at" TIMESTAMPTZ(6) NOT NULL,
    "due_vnd" INTEGER NOT NULL,
    "method" "payment_method" NOT NULL,
    "cash_vnd" INTEGER NOT NULL,
    "transfer_vnd" INTEGER NOT NULL,
    "note" TEXT NOT NULL DEFAULT '',
    "reconciliation_id" UUID,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "order_completions_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "wage_rates" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "first_order_vnd" INTEGER NOT NULL,
    "next_order_vnd" INTEGER NOT NULL,
    "free_meters" INTEGER NOT NULL,
    "per_km_vnd" INTEGER NOT NULL,
    "effective_from" DATE NOT NULL,
    "created_by_id" UUID,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "wage_rates_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "order_wages" (
    "order_id" UUID NOT NULL,
    "courier_id" UUID NOT NULL,
    "day" DATE NOT NULL,
    "first_of_day" BOOLEAN NOT NULL,
    "meters" INTEGER,
    "missing_km" BOOLEAN NOT NULL,
    "order_fee_vnd" INTEGER NOT NULL,
    "km_fee_vnd" INTEGER NOT NULL,
    "total_vnd" INTEGER NOT NULL,
    "rate_id" UUID NOT NULL,
    "shift_id" UUID,
    "note" TEXT NOT NULL DEFAULT '',
    "updated_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "order_wages_pkey" PRIMARY KEY ("order_id")
);

-- CreateTable
CREATE TABLE "shifts" (
    "id" UUID NOT NULL,
    "courier_id" UUID NOT NULL,
    "closed_at" TIMESTAMPTZ(6) NOT NULL,
    "order_count" INTEGER NOT NULL,
    "cash_vnd" INTEGER NOT NULL,
    "wage_vnd" INTEGER NOT NULL,
    "due_vnd" INTEGER NOT NULL,

    CONSTRAINT "shifts_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "reconciliations" (
    "id" UUID NOT NULL,
    "number" SERIAL NOT NULL,
    "created_by_id" UUID NOT NULL,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "order_count" INTEGER NOT NULL,
    "cash_vnd" INTEGER NOT NULL,
    "transfer_vnd" INTEGER NOT NULL,
    "transfer_count" INTEGER NOT NULL,
    "wage_vnd" INTEGER NOT NULL,
    "due_vnd" INTEGER NOT NULL,
    "received_vnd" INTEGER NOT NULL,
    "note" TEXT NOT NULL DEFAULT '',

    CONSTRAINT "reconciliations_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "completion_photos_order_id_idx" ON "completion_photos"("order_id");

-- CreateIndex
CREATE INDEX "completion_photos_created_at_idx" ON "completion_photos"("created_at");

-- CreateIndex
CREATE UNIQUE INDEX "order_completions_order_id_key" ON "order_completions"("order_id");

-- CreateIndex
CREATE INDEX "order_completions_courier_id_idx" ON "order_completions"("courier_id");

-- CreateIndex
CREATE INDEX "order_completions_reconciliation_id_idx" ON "order_completions"("reconciliation_id");

-- CreateIndex
CREATE INDEX "wage_rates_effective_from_idx" ON "wage_rates"("effective_from");

-- CreateIndex
CREATE INDEX "order_wages_courier_id_day_idx" ON "order_wages"("courier_id", "day");

-- CreateIndex
CREATE INDEX "order_wages_shift_id_idx" ON "order_wages"("shift_id");

-- CreateIndex
CREATE INDEX "shifts_courier_id_closed_at_idx" ON "shifts"("courier_id", "closed_at");

-- CreateIndex
CREATE UNIQUE INDEX "reconciliations_number_key" ON "reconciliations"("number");

-- CreateIndex
CREATE INDEX "reconciliations_created_at_idx" ON "reconciliations"("created_at");

-- AddForeignKey
ALTER TABLE "completion_photos" ADD CONSTRAINT "completion_photos_order_id_fkey" FOREIGN KEY ("order_id") REFERENCES "orders"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "completion_photos" ADD CONSTRAINT "completion_photos_courier_id_fkey" FOREIGN KEY ("courier_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "completion_photos" ADD CONSTRAINT "completion_photos_completion_id_fkey" FOREIGN KEY ("completion_id") REFERENCES "order_completions"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "order_completions" ADD CONSTRAINT "order_completions_order_id_fkey" FOREIGN KEY ("order_id") REFERENCES "orders"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "order_completions" ADD CONSTRAINT "order_completions_courier_id_fkey" FOREIGN KEY ("courier_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "order_completions" ADD CONSTRAINT "order_completions_reconciliation_id_fkey" FOREIGN KEY ("reconciliation_id") REFERENCES "reconciliations"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "wage_rates" ADD CONSTRAINT "wage_rates_created_by_id_fkey" FOREIGN KEY ("created_by_id") REFERENCES "users"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "order_wages" ADD CONSTRAINT "order_wages_order_id_fkey" FOREIGN KEY ("order_id") REFERENCES "orders"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "order_wages" ADD CONSTRAINT "order_wages_courier_id_fkey" FOREIGN KEY ("courier_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "order_wages" ADD CONSTRAINT "order_wages_rate_id_fkey" FOREIGN KEY ("rate_id") REFERENCES "wage_rates"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "order_wages" ADD CONSTRAINT "order_wages_shift_id_fkey" FOREIGN KEY ("shift_id") REFERENCES "shifts"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "shifts" ADD CONSTRAINT "shifts_courier_id_fkey" FOREIGN KEY ("courier_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "reconciliations" ADD CONSTRAINT "reconciliations_created_by_id_fkey" FOREIGN KEY ("created_by_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;


-- Ràng buộc tiền: số nguyên VND không âm (trừ tiền phải nộp của ca và phiếu, có thể âm).
ALTER TABLE "wage_rates" ADD CONSTRAINT "wage_rates_non_negative"
  CHECK ("first_order_vnd" >= 0 AND "next_order_vnd" >= 0 AND "free_meters" >= 0 AND "per_km_vnd" >= 0);
ALTER TABLE "order_completions" ADD CONSTRAINT "order_completions_non_negative"
  CHECK ("due_vnd" >= 0 AND "cash_vnd" >= 0 AND "transfer_vnd" >= 0);
ALTER TABLE "order_wages" ADD CONSTRAINT "order_wages_non_negative"
  CHECK ("order_fee_vnd" >= 0 AND "km_fee_vnd" >= 0 AND "total_vnd" >= 0 AND ("meters" IS NULL OR "meters" >= 0));
ALTER TABLE "completion_photos" ADD CONSTRAINT "completion_photos_size_range" CHECK ("size_bytes" BETWEEN 1 AND 1500000);
ALTER TABLE "shifts" ADD CONSTRAINT "shifts_totals" CHECK ("order_count" > 0 AND "cash_vnd" >= 0 AND "wage_vnd" >= 0);
ALTER TABLE "reconciliations" ADD CONSTRAINT "reconciliations_totals"
  CHECK ("order_count" > 0 AND "cash_vnd" >= 0 AND "transfer_vnd" >= 0 AND "transfer_count" >= 0 AND "wage_vnd" >= 0);

-- Đơn đang chạy, đã tới và hoàn thành phải có người giữ (công tính theo người đó).
ALTER TABLE "orders" DROP CONSTRAINT "orders_assignee_matches_status";
ALTER TABLE "orders" ADD CONSTRAINT "orders_assignee_matches_status" CHECK (
  CASE "status"::text
    WHEN 'NEW' THEN "assignee_id" IS NULL
    WHEN 'ASSIGNED' THEN "assignee_id" IS NOT NULL
    WHEN 'CONTACTED' THEN "assignee_id" IS NOT NULL
    WHEN 'ON_THE_WAY' THEN "assignee_id" IS NOT NULL
    WHEN 'ARRIVED' THEN "assignee_id" IS NOT NULL
    WHEN 'COMPLETED' THEN "assignee_id" IS NOT NULL
    ELSE true
  END
);

-- Bảng giá công mặc định (quyết định câu 4 của chủ dự án, 2026-11-11).
INSERT INTO "wage_rates" ("first_order_vnd", "next_order_vnd", "free_meters", "per_km_vnd", "effective_from")
VALUES (120000, 100000, 15000, 5000, DATE '2026-01-01');
