-- Hàng hóa chuyển từ mẫu bày trí sang hàng chuẩn của gói (specs/013 R1).
-- Đơn đã tạo không bị ảnh hưởng: hàng của đơn nằm ở order_items.
DROP TABLE "template_items";

-- Số lượng hàng chuẩn của gói ít nhất 1, như order_items (ràng buộc cũ của template_items).
ALTER TABLE "package_items" ADD CONSTRAINT "package_items_quantity_check" CHECK ("quantity" >= 1);
