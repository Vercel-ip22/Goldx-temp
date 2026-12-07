-- CreateSchema
CREATE SCHEMA IF NOT EXISTS "public";

-- CreateEnum
CREATE TYPE "UserRole" AS ENUM ('CUSTOMER', 'ADMIN', 'OPERATOR');

-- CreateEnum
CREATE TYPE "UserStatus" AS ENUM ('ACTIVE', 'SUSPENDED', 'CLOSED');

-- CreateEnum
CREATE TYPE "KycStatus" AS ENUM ('NOT_SUBMITTED', 'PENDING', 'APPROVED', 'REJECTED');

-- CreateEnum
CREATE TYPE "KycVerificationMethod" AS ENUM ('MANUAL_REVIEW', 'SIMULATED_DOCUMENT');

-- CreateEnum
CREATE TYPE "BackingUnit" AS ENUM ('GRAM');

-- CreateEnum
CREATE TYPE "ReserveVerificationStatus" AS ENUM ('UNVERIFIED', 'PENDING', 'VERIFIED', 'DISCREPANCY');

-- CreateEnum
CREATE TYPE "AllocationStatus" AS ENUM ('PENDING', 'ALLOCATED', 'RELEASED', 'CANCELLED');

-- CreateEnum
CREATE TYPE "TransactionType" AS ENUM ('PURCHASE', 'REDEMPTION', 'TRANSFER', 'MINT', 'BURN');

-- CreateEnum
CREATE TYPE "TransactionStatus" AS ENUM ('PENDING', 'PROCESSING', 'COMPLETED', 'FAILED', 'REJECTED', 'CANCELLED');

-- CreateEnum
CREATE TYPE "AssetType" AS ENUM ('GLDX', 'GOLD_GRAM', 'USD');

-- CreateEnum
CREATE TYPE "RedemptionMethod" AS ENUM ('VAULT_PICKUP', 'INSURED_DELIVERY');

-- CreateEnum
CREATE TYPE "RedemptionStatus" AS ENUM ('REQUESTED', 'APPROVED', 'REJECTED', 'FULFILLED', 'CANCELLED');

-- CreateEnum
CREATE TYPE "NotificationType" AS ENUM ('KYC_UPDATE', 'TRANSACTION_UPDATE', 'REDEMPTION_UPDATE', 'SYSTEM');

-- CreateTable
CREATE TABLE "users" (
    "id" TEXT NOT NULL,
    "email" TEXT NOT NULL,
    "password_hash" TEXT NOT NULL,
    "first_name" TEXT NOT NULL,
    "last_name" TEXT NOT NULL,
    "role" "UserRole" NOT NULL DEFAULT 'CUSTOMER',
    "status" "UserStatus" NOT NULL DEFAULT 'ACTIVE',
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "users_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "kyc" (
    "id" TEXT NOT NULL,
    "user_id" TEXT NOT NULL,
    "status" "KycStatus" NOT NULL DEFAULT 'NOT_SUBMITTED',
    "verification_method" "KycVerificationMethod" NOT NULL DEFAULT 'MANUAL_REVIEW',
    "reviewed_by" TEXT,
    "reviewed_at" TIMESTAMP(3),
    "rejection_reason" TEXT,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "kyc_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "wallets" (
    "id" TEXT NOT NULL,
    "user_id" TEXT NOT NULL,
    "address" TEXT NOT NULL,
    "gold_balance" DECIMAL(36,18) NOT NULL DEFAULT 0,
    "currency" VARCHAR(3) NOT NULL DEFAULT 'USD',
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "wallets_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "tokens" (
    "id" TEXT NOT NULL,
    "symbol" TEXT NOT NULL DEFAULT 'GLDX',
    "name" TEXT NOT NULL DEFAULT 'GoldX Gold Token',
    "decimals" INTEGER NOT NULL DEFAULT 18,
    "backing_unit" "BackingUnit" NOT NULL DEFAULT 'GRAM',
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "tokens_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "gold_prices" (
    "id" TEXT NOT NULL,
    "price_per_gram" DECIMAL(20,8) NOT NULL,
    "currency" VARCHAR(3) NOT NULL DEFAULT 'USD',
    "source" TEXT NOT NULL DEFAULT 'manual',
    "effective_at" TIMESTAMP(3) NOT NULL,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "gold_prices_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "gold_reserves" (
    "id" TEXT NOT NULL,
    "custodian_name" TEXT NOT NULL,
    "vault_reference" TEXT NOT NULL,
    "total_gold_grams" DECIMAL(36,18) NOT NULL,
    "allocated_gold_grams" DECIMAL(36,18) NOT NULL,
    "available_gold_grams" DECIMAL(36,18) NOT NULL,
    "verification_status" "ReserveVerificationStatus" NOT NULL DEFAULT 'UNVERIFIED',
    "last_verified_at" TIMESTAMP(3),
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "gold_reserves_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "gold_allocations" (
    "id" TEXT NOT NULL,
    "user_id" TEXT NOT NULL,
    "transaction_id" TEXT NOT NULL,
    "allocated_grams" DECIMAL(36,18) NOT NULL,
    "status" "AllocationStatus" NOT NULL DEFAULT 'PENDING',
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "gold_allocations_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "transactions" (
    "id" TEXT NOT NULL,
    "user_id" TEXT NOT NULL,
    "type" "TransactionType" NOT NULL,
    "status" "TransactionStatus" NOT NULL DEFAULT 'PENDING',
    "quantity_grams" DECIMAL(36,18) NOT NULL,
    "gold_price_per_gram" DECIMAL(20,8) NOT NULL,
    "amount" DECIMAL(20,2) NOT NULL,
    "currency" VARCHAR(3) NOT NULL DEFAULT 'USD',
    "fee" DECIMAL(20,2) NOT NULL DEFAULT 0,
    "idempotency_key" TEXT NOT NULL,
    "reference" TEXT NOT NULL,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "transactions_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "ledger_entries" (
    "id" TEXT NOT NULL,
    "transaction_id" TEXT NOT NULL,
    "account_id" TEXT NOT NULL,
    "debit_amount" DECIMAL(36,18) NOT NULL,
    "credit_amount" DECIMAL(36,18) NOT NULL,
    "asset_type" "AssetType" NOT NULL,
    "description" TEXT NOT NULL,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "ledger_entries_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "redemption_requests" (
    "id" TEXT NOT NULL,
    "user_id" TEXT NOT NULL,
    "quantity_grams" DECIMAL(36,18) NOT NULL,
    "redemption_method" "RedemptionMethod" NOT NULL,
    "status" "RedemptionStatus" NOT NULL DEFAULT 'REQUESTED',
    "fee" DECIMAL(20,2) NOT NULL DEFAULT 0,
    "reference" TEXT NOT NULL,
    "reviewed_by" TEXT,
    "reviewed_at" TIMESTAMP(3),
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "redemption_requests_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "audit_logs" (
    "id" TEXT NOT NULL,
    "actor_id" TEXT NOT NULL,
    "action" TEXT NOT NULL,
    "entity_type" TEXT NOT NULL,
    "entity_id" TEXT NOT NULL,
    "previous_values" JSONB,
    "new_values" JSONB,
    "ip_address" VARCHAR(45),
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "audit_logs_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "notifications" (
    "id" TEXT NOT NULL,
    "user_id" TEXT NOT NULL,
    "type" "NotificationType" NOT NULL,
    "title" TEXT NOT NULL,
    "body" TEXT NOT NULL,
    "read_at" TIMESTAMP(3),
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "notifications_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "users_email_key" ON "users"("email");

-- CreateIndex
CREATE INDEX "users_role_status_idx" ON "users"("role", "status");

-- CreateIndex
CREATE UNIQUE INDEX "kyc_user_id_key" ON "kyc"("user_id");

-- CreateIndex
CREATE INDEX "kyc_status_idx" ON "kyc"("status");

-- CreateIndex
CREATE UNIQUE INDEX "wallets_user_id_key" ON "wallets"("user_id");

-- CreateIndex
CREATE UNIQUE INDEX "wallets_address_key" ON "wallets"("address");

-- CreateIndex
CREATE INDEX "wallets_currency_idx" ON "wallets"("currency");

-- CreateIndex
CREATE UNIQUE INDEX "tokens_symbol_key" ON "tokens"("symbol");

-- CreateIndex
CREATE INDEX "gold_prices_currency_effective_at_idx" ON "gold_prices"("currency", "effective_at");

-- CreateIndex
CREATE UNIQUE INDEX "gold_reserves_vault_reference_key" ON "gold_reserves"("vault_reference");

-- CreateIndex
CREATE INDEX "gold_reserves_verification_status_idx" ON "gold_reserves"("verification_status");

-- CreateIndex
CREATE INDEX "gold_allocations_user_id_created_at_idx" ON "gold_allocations"("user_id", "created_at");

-- CreateIndex
CREATE INDEX "gold_allocations_transaction_id_idx" ON "gold_allocations"("transaction_id");

-- CreateIndex
CREATE INDEX "gold_allocations_status_idx" ON "gold_allocations"("status");

-- CreateIndex
CREATE UNIQUE INDEX "transactions_idempotency_key_key" ON "transactions"("idempotency_key");

-- CreateIndex
CREATE UNIQUE INDEX "transactions_reference_key" ON "transactions"("reference");

-- CreateIndex
CREATE INDEX "transactions_user_id_created_at_idx" ON "transactions"("user_id", "created_at");

-- CreateIndex
CREATE INDEX "transactions_type_status_idx" ON "transactions"("type", "status");

-- CreateIndex
CREATE INDEX "ledger_entries_transaction_id_idx" ON "ledger_entries"("transaction_id");

-- CreateIndex
CREATE INDEX "ledger_entries_account_id_created_at_idx" ON "ledger_entries"("account_id", "created_at");

-- CreateIndex
CREATE UNIQUE INDEX "redemption_requests_reference_key" ON "redemption_requests"("reference");

-- CreateIndex
CREATE INDEX "redemption_requests_user_id_created_at_idx" ON "redemption_requests"("user_id", "created_at");

-- CreateIndex
CREATE INDEX "redemption_requests_status_idx" ON "redemption_requests"("status");

-- CreateIndex
CREATE INDEX "audit_logs_actor_id_created_at_idx" ON "audit_logs"("actor_id", "created_at");

-- CreateIndex
CREATE INDEX "audit_logs_entity_type_entity_id_idx" ON "audit_logs"("entity_type", "entity_id");

-- CreateIndex
CREATE INDEX "notifications_user_id_created_at_idx" ON "notifications"("user_id", "created_at");

-- CreateIndex
CREATE INDEX "notifications_user_id_read_at_idx" ON "notifications"("user_id", "read_at");

-- AddForeignKey
ALTER TABLE "kyc" ADD CONSTRAINT "kyc_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "kyc" ADD CONSTRAINT "kyc_reviewed_by_fkey" FOREIGN KEY ("reviewed_by") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "wallets" ADD CONSTRAINT "wallets_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "gold_allocations" ADD CONSTRAINT "gold_allocations_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "gold_allocations" ADD CONSTRAINT "gold_allocations_transaction_id_fkey" FOREIGN KEY ("transaction_id") REFERENCES "transactions"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "transactions" ADD CONSTRAINT "transactions_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "ledger_entries" ADD CONSTRAINT "ledger_entries_transaction_id_fkey" FOREIGN KEY ("transaction_id") REFERENCES "transactions"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "ledger_entries" ADD CONSTRAINT "ledger_entries_account_id_fkey" FOREIGN KEY ("account_id") REFERENCES "wallets"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "redemption_requests" ADD CONSTRAINT "redemption_requests_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "redemption_requests" ADD CONSTRAINT "redemption_requests_reviewed_by_fkey" FOREIGN KEY ("reviewed_by") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "audit_logs" ADD CONSTRAINT "audit_logs_actor_id_fkey" FOREIGN KEY ("actor_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "notifications" ADD CONSTRAINT "notifications_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;


-- GoldX integrity rules.
-- Ledger rows are append-only. Completed transactions cannot be edited or deleted.

ALTER TABLE "gold_prices" ADD CONSTRAINT "gold_prices_non_negative" CHECK (
  "price_per_gram" >= 0
);

ALTER TABLE "kyc" ADD CONSTRAINT "kyc_no_self_review" CHECK (
  "reviewed_by" IS NULL OR "reviewed_by" <> "user_id"
);

ALTER TABLE "kyc" ADD CONSTRAINT "kyc_rejection_reason_required" CHECK (
  "status" <> 'REJECTED'::"KycStatus" OR "rejection_reason" IS NOT NULL
);

ALTER TABLE "gold_reserves" ADD CONSTRAINT "gold_reserves_non_negative" CHECK (
  "total_gold_grams" >= 0
  AND "allocated_gold_grams" >= 0
  AND "available_gold_grams" >= 0
);

ALTER TABLE "gold_reserves" ADD CONSTRAINT "gold_reserves_balanced" CHECK (
  "allocated_gold_grams" + "available_gold_grams" = "total_gold_grams"
);

ALTER TABLE "gold_allocations" ADD CONSTRAINT "gold_allocations_positive" CHECK (
  "allocated_grams" > 0
);

ALTER TABLE "transactions" ADD CONSTRAINT "transactions_non_negative" CHECK (
  "quantity_grams" > 0
  AND "gold_price_per_gram" >= 0
  AND "amount" >= 0
  AND "fee" >= 0
);

ALTER TABLE "ledger_entries" ADD CONSTRAINT "ledger_entries_single_sided" CHECK (
  "debit_amount" >= 0
  AND "credit_amount" >= 0
  AND (
    ("debit_amount" > 0 AND "credit_amount" = 0)
    OR ("credit_amount" > 0 AND "debit_amount" = 0)
  )
);

ALTER TABLE "redemption_requests" ADD CONSTRAINT "redemption_requests_positive" CHECK (
  "quantity_grams" > 0 AND "fee" >= 0
);

ALTER TABLE "redemption_requests" ADD CONSTRAINT "redemption_requests_no_self_review" CHECK (
  "reviewed_by" IS NULL OR "reviewed_by" <> "user_id"
);

ALTER TABLE "tokens" ADD CONSTRAINT "tokens_decimals_range" CHECK (
  "decimals" >= 0 AND "decimals" <= 18
);

CREATE OR REPLACE FUNCTION goldx_reject_ledger_mutation()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  RAISE EXCEPTION 'ledger_entries are append-only';
END;
$$;

CREATE TRIGGER ledger_entries_no_update
BEFORE UPDATE ON "ledger_entries"
FOR EACH ROW EXECUTE FUNCTION goldx_reject_ledger_mutation();

CREATE TRIGGER ledger_entries_no_delete
BEFORE DELETE ON "ledger_entries"
FOR EACH ROW EXECUTE FUNCTION goldx_reject_ledger_mutation();

CREATE OR REPLACE FUNCTION goldx_protect_completed_transaction()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  IF TG_OP = 'DELETE' AND OLD.status = 'COMPLETED'::"TransactionStatus" THEN
    RAISE EXCEPTION 'completed transactions cannot be deleted';
  END IF;

  IF TG_OP = 'UPDATE' AND OLD.status = 'COMPLETED'::"TransactionStatus" THEN
    RAISE EXCEPTION 'completed transactions cannot be modified';
  END IF;

  IF TG_OP = 'DELETE' THEN
    RETURN OLD;
  END IF;

  RETURN NEW;
END;
$$;

CREATE TRIGGER transactions_protect_completed
BEFORE UPDATE OR DELETE ON "transactions"
FOR EACH ROW EXECUTE FUNCTION goldx_protect_completed_transaction();
