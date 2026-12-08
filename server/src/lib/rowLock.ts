import type { Db } from "../common/money.js";

// SQLite locks the database file on the first write. A same-value update reserves
// that lock for the rest of the transaction.

export function lockGoldReserve(id: string, db: Db) {
  return db.$executeRaw`UPDATE "gold_reserves" SET "id" = "id" WHERE "id" = ${id}`;
}

export function lockWallet(id: string, db: Db) {
  return db.$executeRaw`UPDATE "wallets" SET "id" = "id" WHERE "id" = ${id}`;
}

export function lockRedemption(id: string, db: Db) {
  return db.$executeRaw`UPDATE "redemption_requests" SET "id" = "id" WHERE "id" = ${id}`;
}
