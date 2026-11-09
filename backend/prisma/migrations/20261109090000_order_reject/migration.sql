-- AlterEnum
ALTER TYPE "order_event_type" ADD VALUE 'REJECTED' AFTER 'UNASSIGNED';

-- AlterTable
ALTER TABLE "orders" ADD COLUMN     "return_reason" TEXT,
ADD COLUMN     "returned_at" TIMESTAMPTZ(6),
ADD COLUMN     "returned_by_id" UUID;

-- AddForeignKey
ALTER TABLE "orders" ADD CONSTRAINT "orders_returned_by_id_fkey" FOREIGN KEY ("returned_by_id") REFERENCES "users"("id") ON DELETE SET NULL ON UPDATE CASCADE;


-- Dấu "Bị trả về" chỉ có ở đơn đang chờ chia lại; lý do 3–500 ký tự.
ALTER TABLE "orders" ADD CONSTRAINT "orders_return_mark_only_new" CHECK ("returned_by_id" IS NULL OR "status"::text = 'NEW');
ALTER TABLE "orders" ADD CONSTRAINT "orders_return_reason_length" CHECK ("return_reason" IS NULL OR char_length("return_reason") BETWEEN 3 AND 500);
