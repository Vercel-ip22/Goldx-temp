CREATE TYPE "PremiumAsset" AS ENUM ('ETH', 'POL', 'SOL', 'BTC');

ALTER TABLE "premium_access" ADD COLUMN "asset" "PremiumAsset";
ALTER TABLE "premium_access" ADD COLUMN "usd_amount" DECIMAL(20,2);
ALTER TABLE "premium_access" RENAME COLUMN "value_wei" TO "minor_units";
UPDATE "premium_access" SET "asset" = 'ETH' WHERE "asset" IS NULL;
UPDATE "premium_access" SET "usd_amount" = 0 WHERE "usd_amount" IS NULL;
ALTER TABLE "premium_access" ALTER COLUMN "asset" SET NOT NULL;
ALTER TABLE "premium_access" ALTER COLUMN "usd_amount" SET NOT NULL;
ALTER TABLE "premium_access" ALTER COLUMN "network" DROP NOT NULL;
ALTER TABLE "premium_access" ALTER COLUMN "payer" TYPE VARCHAR(128);
ALTER TABLE "premium_access" ALTER COLUMN "treasury" TYPE VARCHAR(128);
ALTER TABLE "premium_access" ALTER COLUMN "tx_hash" TYPE VARCHAR(128);

ALTER TABLE "premium_payments" ADD COLUMN "asset" "PremiumAsset";
ALTER TABLE "premium_payments" ADD COLUMN "usd_amount" DECIMAL(20,2);
ALTER TABLE "premium_payments" RENAME COLUMN "value_wei" TO "minor_units";
UPDATE "premium_payments" SET "asset" = 'ETH' WHERE "asset" IS NULL;
UPDATE "premium_payments" SET "usd_amount" = 0 WHERE "usd_amount" IS NULL;
ALTER TABLE "premium_payments" ALTER COLUMN "asset" SET NOT NULL;
ALTER TABLE "premium_payments" ALTER COLUMN "usd_amount" SET NOT NULL;
ALTER TABLE "premium_payments" ALTER COLUMN "network" DROP NOT NULL;
ALTER TABLE "premium_payments" ALTER COLUMN "payer" TYPE VARCHAR(128);
ALTER TABLE "premium_payments" ALTER COLUMN "treasury" TYPE VARCHAR(128);
ALTER TABLE "premium_payments" ALTER COLUMN "tx_hash" TYPE VARCHAR(128);

CREATE TABLE "premium_quotes" (
    "id" TEXT NOT NULL,
    "user_id" TEXT NOT NULL,
    "plan" "PremiumPlan" NOT NULL,
    "asset" "PremiumAsset" NOT NULL,
    "usd_amount" DECIMAL(20,2) NOT NULL,
    "minor_units" VARCHAR(78) NOT NULL,
    "rate_usd" VARCHAR(40) NOT NULL,
    "expires_at" TIMESTAMP(3) NOT NULL,
    "used_at" TIMESTAMP(3),
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "premium_quotes_pkey" PRIMARY KEY ("id")
);

CREATE INDEX "premium_quotes_user_id_created_at_idx" ON "premium_quotes"("user_id", "created_at");

ALTER TABLE "premium_quotes" ADD CONSTRAINT "premium_quotes_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
