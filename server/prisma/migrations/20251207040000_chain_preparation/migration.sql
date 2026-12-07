-- Prepared tables for a future Ethereum or Polygon ERC-20.
-- No contract is deployed and no signer is stored. Disabled mode does not write chain operations.

CREATE TYPE "ChainNetwork" AS ENUM ('ETHEREUM', 'POLYGON', 'SEPOLIA', 'AMOY');

CREATE TYPE "ChainAccountStatus" AS ENUM ('UNVERIFIED', 'VERIFIED', 'REVOKED');

CREATE TYPE "ChainOperationKind" AS ENUM ('MINT', 'BURN', 'TRANSFER');

CREATE TYPE "ChainOperationStatus" AS ENUM ('PREPARED', 'SUBMITTED', 'CONFIRMING', 'CONFIRMED', 'FAILED', 'REORGED');

CREATE TABLE "chain_accounts" (
    "id" TEXT NOT NULL,
    "user_id" TEXT NOT NULL,
    "network" "ChainNetwork" NOT NULL,
    "address" VARCHAR(42) NOT NULL,
    "status" "ChainAccountStatus" NOT NULL DEFAULT 'UNVERIFIED',
    "verified_at" TIMESTAMP(3),
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "chain_accounts_pkey" PRIMARY KEY ("id")
);

CREATE TABLE "chain_operations" (
    "id" TEXT NOT NULL,
    "user_id" TEXT NOT NULL,
    "network" "ChainNetwork" NOT NULL,
    "kind" "ChainOperationKind" NOT NULL,
    "status" "ChainOperationStatus" NOT NULL,
    "quantity_grams" DECIMAL(36,18) NOT NULL,
    "from_address" VARCHAR(42),
    "to_address" VARCHAR(42),
    "idempotency_key" TEXT NOT NULL,
    "ledger_transaction_id" TEXT,
    "tx_hash" VARCHAR(66),
    "block_number" BIGINT,
    "log_index" INTEGER,
    "failure_reason" VARCHAR(500),
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "chain_operations_pkey" PRIMARY KEY ("id")
);

CREATE TABLE "chain_event_cursors" (
    "id" TEXT NOT NULL,
    "network" "ChainNetwork" NOT NULL,
    "contract_address" VARCHAR(42) NOT NULL,
    "last_block" BIGINT NOT NULL DEFAULT 0,
    "last_log_index" INTEGER NOT NULL DEFAULT -1,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "chain_event_cursors_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX "chain_accounts_user_id_network_key" ON "chain_accounts"("user_id", "network");
CREATE UNIQUE INDEX "chain_accounts_network_address_key" ON "chain_accounts"("network", "address");
CREATE INDEX "chain_accounts_status_idx" ON "chain_accounts"("status");

CREATE UNIQUE INDEX "chain_operations_idempotency_key_key" ON "chain_operations"("idempotency_key");
CREATE UNIQUE INDEX "chain_operations_ledger_transaction_id_key" ON "chain_operations"("ledger_transaction_id");
CREATE UNIQUE INDEX "chain_operations_tx_hash_key" ON "chain_operations"("tx_hash");
CREATE INDEX "chain_operations_user_id_created_at_idx" ON "chain_operations"("user_id", "created_at");
CREATE INDEX "chain_operations_network_status_idx" ON "chain_operations"("network", "status");

CREATE UNIQUE INDEX "chain_event_cursors_network_contract_address_key" ON "chain_event_cursors"("network", "contract_address");

ALTER TABLE "chain_accounts" ADD CONSTRAINT "chain_accounts_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
ALTER TABLE "chain_operations" ADD CONSTRAINT "chain_operations_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
ALTER TABLE "chain_operations" ADD CONSTRAINT "chain_operations_ledger_transaction_id_fkey" FOREIGN KEY ("ledger_transaction_id") REFERENCES "transactions"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE "chain_accounts" ADD CONSTRAINT "chain_accounts_address_format" CHECK (
    "address" ~ '^0x[0-9a-f]{40}$'
    AND "address" <> '0x0000000000000000000000000000000000000000'
);
ALTER TABLE "chain_accounts" ADD CONSTRAINT "chain_accounts_verified_timestamp" CHECK (
    ("status" = 'VERIFIED') = ("verified_at" IS NOT NULL)
);
ALTER TABLE "chain_operations" ADD CONSTRAINT "chain_operations_quantity_positive" CHECK ("quantity_grams" > 0);
ALTER TABLE "chain_operations" ADD CONSTRAINT "chain_operations_tx_hash_format" CHECK (
    "tx_hash" IS NULL OR "tx_hash" ~ '^0x[0-9a-f]{64}$'
);
ALTER TABLE "chain_event_cursors" ADD CONSTRAINT "chain_event_cursors_contract_format" CHECK (
    "contract_address" ~ '^0x[0-9a-f]{40}$'
);
ALTER TABLE "chain_event_cursors" ADD CONSTRAINT "chain_event_cursors_position" CHECK (
    "last_block" >= 0 AND "last_log_index" >= -1
);
