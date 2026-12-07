-- A customer may link more than one external address.
-- A signature nonce is required before an address is marked VERIFIED.

DROP INDEX "chain_accounts_user_id_network_key";

CREATE INDEX "chain_accounts_user_id_network_idx" ON "chain_accounts"("user_id", "network");

CREATE TABLE "chain_link_nonces" (
    "id" TEXT NOT NULL,
    "user_id" TEXT NOT NULL,
    "network" "ChainNetwork" NOT NULL,
    "address" VARCHAR(42) NOT NULL,
    "nonce" TEXT NOT NULL,
    "message" TEXT NOT NULL,
    "expires_at" TIMESTAMP(3) NOT NULL,
    "used_at" TIMESTAMP(3),
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "chain_link_nonces_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX "chain_link_nonces_nonce_key" ON "chain_link_nonces"("nonce");
CREATE INDEX "chain_link_nonces_user_id_created_at_idx" ON "chain_link_nonces"("user_id", "created_at");

ALTER TABLE "chain_link_nonces" ADD CONSTRAINT "chain_link_nonces_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE "chain_link_nonces" ADD CONSTRAINT "chain_link_nonces_address_format" CHECK (
    "address" ~ '^0x[0-9a-f]{40}$'
    AND "address" <> '0x0000000000000000000000000000000000000000'
);
