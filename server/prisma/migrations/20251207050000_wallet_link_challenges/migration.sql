-- One-time wallet-link challenges. A used or expired row cannot verify an address.

CREATE TABLE "chain_link_challenges" (
    "id" TEXT NOT NULL,
    "user_id" TEXT NOT NULL,
    "network" "ChainNetwork" NOT NULL,
    "address" VARCHAR(42) NOT NULL,
    "nonce" VARCHAR(64) NOT NULL,
    "message" TEXT NOT NULL,
    "expires_at" TIMESTAMP(3) NOT NULL,
    "used_at" TIMESTAMP(3),
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "chain_link_challenges_pkey" PRIMARY KEY ("id")
);

CREATE INDEX "chain_link_challenges_user_id_created_at_idx" ON "chain_link_challenges"("user_id", "created_at");

ALTER TABLE "chain_link_challenges" ADD CONSTRAINT "chain_link_challenges_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE "chain_link_challenges" ADD CONSTRAINT "chain_link_challenges_address_format" CHECK (
    "address" ~ '^0x[0-9a-f]{40}$'
    AND "address" <> '0x0000000000000000000000000000000000000000'
);
ALTER TABLE "chain_link_challenges" ADD CONSTRAINT "chain_link_challenges_expiry" CHECK ("expires_at" > "created_at");
