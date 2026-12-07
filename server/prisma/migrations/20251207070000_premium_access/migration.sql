CREATE TABLE "premium_access" (
    "id" TEXT NOT NULL,
    "user_id" TEXT NOT NULL,
    "network" "ChainNetwork" NOT NULL,
    "payer" VARCHAR(42) NOT NULL,
    "treasury" VARCHAR(42) NOT NULL,
    "value_wei" VARCHAR(78) NOT NULL,
    "tx_hash" VARCHAR(66) NOT NULL,
    "block_number" BIGINT NOT NULL,
    "paid_at" TIMESTAMP(3) NOT NULL,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "premium_access_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX "premium_access_user_id_key" ON "premium_access"("user_id");

CREATE UNIQUE INDEX "premium_access_tx_hash_key" ON "premium_access"("tx_hash");

ALTER TABLE "premium_access" ADD CONSTRAINT "premium_access_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
