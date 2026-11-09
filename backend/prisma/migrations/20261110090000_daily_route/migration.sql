-- CreateTable
CREATE TABLE "company_settings" (
    "id" INTEGER NOT NULL DEFAULT 1,
    "name" TEXT NOT NULL DEFAULT '',
    "address" TEXT NOT NULL DEFAULT '',
    "near_minutes" INTEGER NOT NULL DEFAULT 60,
    "updated_by_id" UUID,
    "updated_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "company_settings_pkey" PRIMARY KEY ("id"),
    CONSTRAINT "company_settings_single_row" CHECK ("id" = 1),
    CONSTRAINT "company_settings_near_minutes_range" CHECK ("near_minutes" BETWEEN 15 AND 240),
    CONSTRAINT "company_settings_name_length" CHECK (char_length("name") <= 120),
    CONSTRAINT "company_settings_address_length" CHECK (char_length("address") <= 300)
);

-- CreateTable
CREATE TABLE "routes" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "courier_id" UUID NOT NULL,
    "day" DATE NOT NULL,
    "order_ids" UUID[],
    "confirmed_at" TIMESTAMPTZ(6) NOT NULL,

    CONSTRAINT "routes_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "routes_courier_id_day_key" ON "routes"("courier_id", "day");

-- AddForeignKey
ALTER TABLE "company_settings" ADD CONSTRAINT "company_settings_updated_by_id_fkey" FOREIGN KEY ("updated_by_id") REFERENCES "users"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "routes" ADD CONSTRAINT "routes_courier_id_fkey" FOREIGN KEY ("courier_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- Dòng cài đặt duy nhất
INSERT INTO "company_settings" ("id") VALUES (1);
