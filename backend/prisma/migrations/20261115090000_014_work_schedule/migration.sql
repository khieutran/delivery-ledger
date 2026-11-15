-- Phase 8: lịch làm việc theo tuần (specs/014-work-schedule/data-model.md).

-- AlterEnum
-- This migration adds more than one value to an enum.
-- With PostgreSQL versions 11 and earlier, this is not possible
-- in a single migration. This can be worked around by creating
-- multiple migrations, each migration adding only one value to
-- the enum.

ALTER TYPE "notification_kind" ADD VALUE 'SCHEDULE_REMINDER';
ALTER TYPE "notification_kind" ADD VALUE 'SCHEDULE_CHANGED';

-- CreateTable
CREATE TABLE "work_weeks" (
    "user_id" UUID NOT NULL,
    "week_start" DATE NOT NULL,
    "submitted_at" TIMESTAMPTZ(6) NOT NULL,
    "submitted_by_id" UUID,

    CONSTRAINT "work_weeks_pkey" PRIMARY KEY ("user_id","week_start")
);

-- CreateTable
CREATE TABLE "work_days" (
    "user_id" UUID NOT NULL,
    "day" DATE NOT NULL,
    "morning" BOOLEAN NOT NULL DEFAULT false,
    "afternoon" BOOLEAN NOT NULL DEFAULT false,
    "note" TEXT NOT NULL DEFAULT '',
    "updated_by_id" UUID,
    "updated_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "work_days_pkey" PRIMARY KEY ("user_id","day")
);

-- CreateTable
CREATE TABLE "work_day_changes" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "user_id" UUID NOT NULL,
    "day" DATE NOT NULL,
    "actor_id" UUID,
    "before" JSONB,
    "after" JSONB NOT NULL,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "work_day_changes_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "schedule_reminders" (
    "week_start" DATE NOT NULL,
    "sent_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "schedule_reminders_pkey" PRIMARY KEY ("week_start")
);

-- CreateIndex
CREATE INDEX "work_days_day_idx" ON "work_days"("day");

-- CreateIndex
CREATE INDEX "work_day_changes_user_id_day_idx" ON "work_day_changes"("user_id", "day");

-- AddForeignKey
ALTER TABLE "work_weeks" ADD CONSTRAINT "work_weeks_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "work_weeks" ADD CONSTRAINT "work_weeks_submitted_by_id_fkey" FOREIGN KEY ("submitted_by_id") REFERENCES "users"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "work_days" ADD CONSTRAINT "work_days_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "work_days" ADD CONSTRAINT "work_days_updated_by_id_fkey" FOREIGN KEY ("updated_by_id") REFERENCES "users"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "work_day_changes" ADD CONSTRAINT "work_day_changes_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "work_day_changes" ADD CONSTRAINT "work_day_changes_actor_id_fkey" FOREIGN KEY ("actor_id") REFERENCES "users"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- Tuần luôn bắt đầu thứ Hai; ghi chú của ngày tối đa 200 ký tự.
ALTER TABLE "work_weeks" ADD CONSTRAINT "work_weeks_monday_check" CHECK (extract(isodow from "week_start") = 1);
ALTER TABLE "work_days" ADD CONSTRAINT "work_days_note_length_check" CHECK (char_length("note") <= 200);
