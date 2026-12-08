-- GoldX SQLite baseline.
-- Money and gram columns are DECIMAL TEXT so SQLite keeps the decimal text.
-- Checks cast those columns to REAL. Text affinity would compare the characters, so "0.0" would not equal 0.
-- SQLite cannot add those decimals exactly, so allocated + available = total stays an application rule.

-- CreateTable
CREATE TABLE "users" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "email" TEXT NOT NULL,
    "password_hash" TEXT NOT NULL,
    "first_name" TEXT NOT NULL,
    "last_name" TEXT NOT NULL,
    "role" TEXT NOT NULL DEFAULT 'CUSTOMER',
    "status" TEXT NOT NULL DEFAULT 'ACTIVE',
    "created_at" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" DATETIME NOT NULL
);

-- CreateTable
CREATE TABLE "auth_sessions" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "user_id" TEXT NOT NULL,
    "jti" TEXT NOT NULL,
    "expires_at" DATETIME NOT NULL,
    "revoked_at" DATETIME,
    "created_at" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "auth_sessions_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users" ("id") ON DELETE CASCADE ON UPDATE CASCADE
);

-- CreateTable
CREATE TABLE "kyc" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "user_id" TEXT NOT NULL,
    "status" TEXT NOT NULL DEFAULT 'NOT_SUBMITTED',
    "verification_method" TEXT NOT NULL DEFAULT 'MANUAL_REVIEW',
    "reviewed_by" TEXT,
    "reviewed_at" DATETIME,
    "rejection_reason" TEXT,
    "submitted_at" DATETIME,
    "created_at" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" DATETIME NOT NULL,
    CONSTRAINT "kyc_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "kyc_reviewed_by_fkey" FOREIGN KEY ("reviewed_by") REFERENCES "users" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "kyc_no_self_review" CHECK ("reviewed_by" IS NULL OR "reviewed_by" <> "user_id"),
    CONSTRAINT "kyc_rejection_reason_required" CHECK ("status" <> 'REJECTED' OR "rejection_reason" IS NOT NULL)
);

-- CreateTable
CREATE TABLE "wallets" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "user_id" TEXT NOT NULL,
    "address" TEXT NOT NULL,
    "gold_balance" DECIMAL TEXT NOT NULL DEFAULT 0,
    "payment_balance" DECIMAL TEXT NOT NULL DEFAULT 0,
    "currency" TEXT NOT NULL DEFAULT 'USD',
    "created_at" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" DATETIME NOT NULL,
    CONSTRAINT "wallets_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "wallets_payment_balance_non_negative" CHECK (CAST("payment_balance" AS REAL) >= 0)
);

-- CreateTable
CREATE TABLE "tokens" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "symbol" TEXT NOT NULL DEFAULT 'GLDX',
    "name" TEXT NOT NULL DEFAULT 'GoldX Gold Token',
    "decimals" INTEGER NOT NULL DEFAULT 18,
    "backing_unit" TEXT NOT NULL DEFAULT 'GRAM',
    "created_at" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" DATETIME NOT NULL,
    CONSTRAINT "tokens_decimals_range" CHECK ("decimals" >= 0 AND "decimals" <= 18)
);

-- CreateTable
CREATE TABLE "gold_prices" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "price_per_gram" DECIMAL TEXT NOT NULL,
    "currency" TEXT NOT NULL DEFAULT 'USD',
    "source" TEXT NOT NULL DEFAULT 'manual',
    "effective_at" DATETIME NOT NULL,
    "created_at" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "gold_prices_non_negative" CHECK (CAST("price_per_gram" AS REAL) >= 0)
);

-- CreateTable
CREATE TABLE "gold_reserves" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "custodian_name" TEXT NOT NULL,
    "vault_reference" TEXT NOT NULL,
    "total_gold_grams" DECIMAL TEXT NOT NULL,
    "allocated_gold_grams" DECIMAL TEXT NOT NULL,
    "available_gold_grams" DECIMAL TEXT NOT NULL,
    "verification_status" TEXT NOT NULL DEFAULT 'UNVERIFIED',
    "last_verified_at" DATETIME,
    "created_at" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" DATETIME NOT NULL,
    CONSTRAINT "gold_reserves_non_negative" CHECK (CAST("total_gold_grams" AS REAL) >= 0 AND CAST("allocated_gold_grams" AS REAL) >= 0 AND CAST("available_gold_grams" AS REAL) >= 0)
);

-- CreateTable
CREATE TABLE "gold_allocations" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "user_id" TEXT NOT NULL,
    "transaction_id" TEXT NOT NULL,
    "allocated_grams" DECIMAL TEXT NOT NULL,
    "status" TEXT NOT NULL DEFAULT 'PENDING',
    "created_at" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "gold_allocations_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "gold_allocations_transaction_id_fkey" FOREIGN KEY ("transaction_id") REFERENCES "transactions" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "gold_allocations_positive" CHECK (CAST("allocated_grams" AS REAL) > 0)
);

-- CreateTable
CREATE TABLE "transactions" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "user_id" TEXT NOT NULL,
    "type" TEXT NOT NULL,
    "status" TEXT NOT NULL DEFAULT 'PENDING',
    "quantity_grams" DECIMAL TEXT NOT NULL,
    "gold_price_per_gram" DECIMAL TEXT NOT NULL,
    "amount" DECIMAL TEXT NOT NULL,
    "currency" TEXT NOT NULL DEFAULT 'USD',
    "fee" DECIMAL TEXT NOT NULL DEFAULT 0,
    "idempotency_key" TEXT NOT NULL,
    "reference" TEXT NOT NULL,
    "created_at" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" DATETIME NOT NULL,
    CONSTRAINT "transactions_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "transactions_non_negative" CHECK (CAST("quantity_grams" AS REAL) > 0 AND CAST("gold_price_per_gram" AS REAL) >= 0 AND CAST("amount" AS REAL) >= 0 AND CAST("fee" AS REAL) >= 0)
);

-- CreateTable
CREATE TABLE "ledger_entries" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "transaction_id" TEXT NOT NULL,
    "account_id" TEXT NOT NULL,
    "debit_amount" DECIMAL TEXT NOT NULL,
    "credit_amount" DECIMAL TEXT NOT NULL,
    "asset_type" TEXT NOT NULL,
    "description" TEXT NOT NULL,
    "created_at" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "ledger_entries_transaction_id_fkey" FOREIGN KEY ("transaction_id") REFERENCES "transactions" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "ledger_entries_account_id_fkey" FOREIGN KEY ("account_id") REFERENCES "wallets" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "ledger_entries_single_sided" CHECK (CAST("debit_amount" AS REAL) >= 0 AND CAST("credit_amount" AS REAL) >= 0 AND ((CAST("debit_amount" AS REAL) > 0 AND CAST("credit_amount" AS REAL) = 0) OR (CAST("credit_amount" AS REAL) > 0 AND CAST("debit_amount" AS REAL) = 0)))
);

-- CreateTable
CREATE TABLE "redemption_requests" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "user_id" TEXT NOT NULL,
    "quantity_grams" DECIMAL TEXT NOT NULL,
    "redemption_method" TEXT NOT NULL,
    "status" TEXT NOT NULL DEFAULT 'REQUESTED',
    "fee" DECIMAL TEXT NOT NULL DEFAULT 0,
    "reference" TEXT NOT NULL,
    "reviewed_by" TEXT,
    "reviewed_at" DATETIME,
    "review_note" TEXT,
    "created_at" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" DATETIME NOT NULL,
    CONSTRAINT "redemption_requests_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "redemption_requests_reviewed_by_fkey" FOREIGN KEY ("reviewed_by") REFERENCES "users" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "redemption_requests_positive" CHECK (CAST("quantity_grams" AS REAL) > 0 AND CAST("fee" AS REAL) >= 0),
    CONSTRAINT "redemption_requests_no_self_review" CHECK ("reviewed_by" IS NULL OR "reviewed_by" <> "user_id")
);

-- CreateTable
CREATE TABLE "audit_logs" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "actor_id" TEXT NOT NULL,
    "action" TEXT NOT NULL,
    "entity_type" TEXT NOT NULL,
    "entity_id" TEXT NOT NULL,
    "previous_values" JSONB,
    "new_values" JSONB,
    "ip_address" TEXT,
    "created_at" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "audit_logs_actor_id_fkey" FOREIGN KEY ("actor_id") REFERENCES "users" ("id") ON DELETE RESTRICT ON UPDATE CASCADE
);

-- CreateTable
CREATE TABLE "notifications" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "user_id" TEXT NOT NULL,
    "type" TEXT NOT NULL,
    "title" TEXT NOT NULL,
    "body" TEXT NOT NULL,
    "read_at" DATETIME,
    "created_at" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "notifications_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users" ("id") ON DELETE CASCADE ON UPDATE CASCADE
);

-- CreateTable
CREATE TABLE "chain_accounts" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "user_id" TEXT NOT NULL,
    "network" TEXT NOT NULL,
    "address" TEXT NOT NULL,
    "status" TEXT NOT NULL DEFAULT 'UNVERIFIED',
    "verified_at" DATETIME,
    "created_at" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" DATETIME NOT NULL,
    CONSTRAINT "chain_accounts_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "chain_accounts_address_format" CHECK ("address" GLOB '0x[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]' AND "address" <> '0x0000000000000000000000000000000000000000'),
    CONSTRAINT "chain_accounts_verified_timestamp" CHECK (("status" = 'VERIFIED') = ("verified_at" IS NOT NULL))
);

-- CreateTable
CREATE TABLE "chain_link_nonces" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "user_id" TEXT NOT NULL,
    "network" TEXT NOT NULL,
    "address" TEXT NOT NULL,
    "nonce" TEXT NOT NULL,
    "message" TEXT NOT NULL,
    "expires_at" DATETIME NOT NULL,
    "used_at" DATETIME,
    "created_at" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "chain_link_nonces_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "chain_link_nonces_address_format" CHECK ("address" GLOB '0x[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]' AND "address" <> '0x0000000000000000000000000000000000000000')
);

-- CreateTable
CREATE TABLE "chain_operations" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "user_id" TEXT NOT NULL,
    "network" TEXT NOT NULL,
    "kind" TEXT NOT NULL,
    "status" TEXT NOT NULL,
    "quantity_grams" DECIMAL TEXT NOT NULL,
    "from_address" TEXT,
    "to_address" TEXT,
    "idempotency_key" TEXT NOT NULL,
    "ledger_transaction_id" TEXT,
    "tx_hash" TEXT,
    "block_number" BIGINT,
    "log_index" INTEGER,
    "failure_reason" TEXT,
    "created_at" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" DATETIME NOT NULL,
    CONSTRAINT "chain_operations_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "chain_operations_ledger_transaction_id_fkey" FOREIGN KEY ("ledger_transaction_id") REFERENCES "transactions" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "chain_operations_quantity_positive" CHECK (CAST("quantity_grams" AS REAL) > 0),
    CONSTRAINT "chain_operations_tx_hash_format" CHECK ("tx_hash" IS NULL OR "tx_hash" GLOB '0x[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]')
);

-- CreateTable
CREATE TABLE "premium_access" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "user_id" TEXT NOT NULL,
    "asset" TEXT NOT NULL,
    "network" TEXT,
    "plan" TEXT NOT NULL,
    "payer" TEXT NOT NULL,
    "treasury" TEXT NOT NULL,
    "usd_amount" DECIMAL TEXT NOT NULL,
    "minor_units" TEXT NOT NULL,
    "tx_hash" TEXT NOT NULL,
    "block_number" BIGINT NOT NULL,
    "paid_at" DATETIME NOT NULL,
    "expires_at" DATETIME NOT NULL,
    "created_at" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "premium_access_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users" ("id") ON DELETE RESTRICT ON UPDATE CASCADE
);

-- CreateTable
CREATE TABLE "premium_payments" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "user_id" TEXT NOT NULL,
    "asset" TEXT NOT NULL,
    "network" TEXT,
    "plan" TEXT NOT NULL,
    "payer" TEXT NOT NULL,
    "treasury" TEXT NOT NULL,
    "usd_amount" DECIMAL TEXT NOT NULL,
    "minor_units" TEXT NOT NULL,
    "tx_hash" TEXT NOT NULL,
    "block_number" BIGINT NOT NULL,
    "starts_at" DATETIME NOT NULL,
    "expires_at" DATETIME NOT NULL,
    "paid_at" DATETIME NOT NULL,
    "created_at" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "premium_payments_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users" ("id") ON DELETE RESTRICT ON UPDATE CASCADE
);

-- CreateTable
CREATE TABLE "premium_quotes" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "user_id" TEXT NOT NULL,
    "plan" TEXT NOT NULL,
    "asset" TEXT NOT NULL,
    "usd_amount" DECIMAL TEXT NOT NULL,
    "minor_units" TEXT NOT NULL,
    "rate_usd" TEXT NOT NULL,
    "expires_at" DATETIME NOT NULL,
    "used_at" DATETIME,
    "created_at" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "premium_quotes_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users" ("id") ON DELETE RESTRICT ON UPDATE CASCADE
);

-- CreateTable
CREATE TABLE "chain_event_cursors" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "network" TEXT NOT NULL,
    "contract_address" TEXT NOT NULL,
    "last_block" BIGINT NOT NULL DEFAULT 0,
    "last_log_index" INTEGER NOT NULL DEFAULT -1,
    "updated_at" DATETIME NOT NULL,
    CONSTRAINT "chain_event_cursors_contract_format" CHECK ("contract_address" GLOB '0x[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]'),
    CONSTRAINT "chain_event_cursors_position" CHECK ("last_block" >= 0 AND "last_log_index" >= -1)
);

-- CreateIndex
CREATE UNIQUE INDEX "users_email_key" ON "users"("email");

-- CreateIndex
CREATE INDEX "users_role_status_idx" ON "users"("role", "status");

-- CreateIndex
CREATE UNIQUE INDEX "auth_sessions_jti_key" ON "auth_sessions"("jti");

-- CreateIndex
CREATE INDEX "auth_sessions_user_id_idx" ON "auth_sessions"("user_id");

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

-- CreateIndex
CREATE INDEX "chain_accounts_user_id_network_idx" ON "chain_accounts"("user_id", "network");

-- CreateIndex
CREATE INDEX "chain_accounts_status_idx" ON "chain_accounts"("status");

-- CreateIndex
CREATE UNIQUE INDEX "chain_accounts_network_address_key" ON "chain_accounts"("network", "address");

-- CreateIndex
CREATE UNIQUE INDEX "chain_link_nonces_nonce_key" ON "chain_link_nonces"("nonce");

-- CreateIndex
CREATE INDEX "chain_link_nonces_user_id_created_at_idx" ON "chain_link_nonces"("user_id", "created_at");

-- CreateIndex
CREATE UNIQUE INDEX "chain_operations_idempotency_key_key" ON "chain_operations"("idempotency_key");

-- CreateIndex
CREATE UNIQUE INDEX "chain_operations_ledger_transaction_id_key" ON "chain_operations"("ledger_transaction_id");

-- CreateIndex
CREATE UNIQUE INDEX "chain_operations_tx_hash_key" ON "chain_operations"("tx_hash");

-- CreateIndex
CREATE INDEX "chain_operations_user_id_created_at_idx" ON "chain_operations"("user_id", "created_at");

-- CreateIndex
CREATE INDEX "chain_operations_network_status_idx" ON "chain_operations"("network", "status");

-- CreateIndex
CREATE UNIQUE INDEX "premium_access_user_id_key" ON "premium_access"("user_id");

-- CreateIndex
CREATE UNIQUE INDEX "premium_access_tx_hash_key" ON "premium_access"("tx_hash");

-- CreateIndex
CREATE UNIQUE INDEX "premium_payments_tx_hash_key" ON "premium_payments"("tx_hash");

-- CreateIndex
CREATE INDEX "premium_payments_user_id_paid_at_idx" ON "premium_payments"("user_id", "paid_at");

-- CreateIndex
CREATE INDEX "premium_quotes_user_id_created_at_idx" ON "premium_quotes"("user_id", "created_at");

-- CreateIndex
CREATE UNIQUE INDEX "chain_event_cursors_network_contract_address_key" ON "chain_event_cursors"("network", "contract_address");


-- Ledger rows are append-only. Completed transactions cannot be edited or deleted.

CREATE TRIGGER "ledger_entries_no_update"
BEFORE UPDATE ON "ledger_entries"
FOR EACH ROW
BEGIN
  SELECT RAISE(ABORT, 'ledger_entries are append-only');
END;

CREATE TRIGGER "ledger_entries_no_delete"
BEFORE DELETE ON "ledger_entries"
FOR EACH ROW
BEGIN
  SELECT RAISE(ABORT, 'ledger_entries are append-only');
END;

CREATE TRIGGER "transactions_protect_completed_update"
BEFORE UPDATE ON "transactions"
FOR EACH ROW
WHEN OLD."status" = 'COMPLETED'
BEGIN
  SELECT RAISE(ABORT, 'completed transactions cannot be modified');
END;

CREATE TRIGGER "transactions_protect_completed_delete"
BEFORE DELETE ON "transactions"
FOR EACH ROW
WHEN OLD."status" = 'COMPLETED'
BEGIN
  SELECT RAISE(ABORT, 'completed transactions cannot be deleted');
END;
