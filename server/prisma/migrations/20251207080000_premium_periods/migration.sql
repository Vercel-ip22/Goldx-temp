CREATE TYPE "PremiumPlan" AS ENUM ('MONTHLY', 'SIX_MONTH', 'YEARLY');

ALTER TABLE "premium_access" ADD COLUMN "plan" "PremiumPlan";
ALTER TABLE "premium_access" ADD COLUMN "expires_at" TIMESTAMP(3);

UPDATE "premium_access"
SET "plan" = 'MONTHLY'
WHERE "plan" IS NULL;

UPDATE "premium_access"
SET "expires_at" = "paid_at" + interval '1 month'
WHERE "expires_at" IS NULL;

ALTER TABLE "premium_access" ALTER COLUMN "plan" SET NOT NULL;
ALTER TABLE "premium_access" ALTER COLUMN "expires_at" SET NOT NULL;

CREATE TABLE "premium_payments" (
    "id" TEXT NOT NULL,
    "user_id" TEXT NOT NULL,
    "network" "ChainNetwork" NOT NULL,
    "plan" "PremiumPlan" NOT NULL,
    "payer" VARCHAR(42) NOT NULL,
    "treasury" VARCHAR(42) NOT NULL,
    "value_wei" VARCHAR(78) NOT NULL,
    "tx_hash" VARCHAR(66) NOT NULL,
    "block_number" BIGINT NOT NULL,
    "starts_at" TIMESTAMP(3) NOT NULL,
    "expires_at" TIMESTAMP(3) NOT NULL,
    "paid_at" TIMESTAMP(3) NOT NULL,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "premium_payments_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX "premium_payments_tx_hash_key" ON "premium_payments"("tx_hash");
CREATE INDEX "premium_payments_user_id_paid_at_idx" ON "premium_payments"("user_id", "paid_at");

ALTER TABLE "premium_payments" ADD CONSTRAINT "premium_payments_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

INSERT INTO "premium_payments" (
    "id",
    "user_id",
    "network",
    "plan",
    "payer",
    "treasury",
    "value_wei",
    "tx_hash",
    "block_number",
    "starts_at",
    "expires_at",
    "paid_at",
    "created_at"
)
SELECT
    "id",
    "user_id",
    "network",
    "plan",
    "payer",
    "treasury",
    "value_wei",
    "tx_hash",
    "block_number",
    "paid_at",
    "expires_at",
    "paid_at",
    "created_at"
FROM "premium_access";
