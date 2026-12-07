-- Simulated payment balances and revocable JWT sessions.

ALTER TABLE "wallets" ADD COLUMN "payment_balance" DECIMAL(20,2) NOT NULL DEFAULT 0;

ALTER TABLE "wallets" ADD CONSTRAINT "wallets_payment_balance_non_negative" CHECK (
  "payment_balance" >= 0
);

CREATE TABLE "auth_sessions" (
    "id" TEXT NOT NULL,
    "user_id" TEXT NOT NULL,
    "jti" TEXT NOT NULL,
    "expires_at" TIMESTAMP(3) NOT NULL,
    "revoked_at" TIMESTAMP(3),
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "auth_sessions_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX "auth_sessions_jti_key" ON "auth_sessions"("jti");

CREATE INDEX "auth_sessions_user_id_idx" ON "auth_sessions"("user_id");

ALTER TABLE "auth_sessions" ADD CONSTRAINT "auth_sessions_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;
