import { Prisma, PrismaClient } from "@prisma/client";
import bcrypt from "bcrypt";
import dotenv from "dotenv";
import path from "node:path";
import { fileURLToPath } from "node:url";

const rootEnv = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../.env");
dotenv.config({ path: rootEnv });

const prisma = new PrismaClient();

const ids = {
  admin: "seed_user_admin",
  operator: "seed_user_operator",
  customer: "seed_user_customer",
  kycAdmin: "seed_kyc_admin",
  kycOperator: "seed_kyc_operator",
  kycCustomer: "seed_kyc_customer",
  issuanceWallet: "seed_wallet_issuance",
  customerWallet: "seed_wallet_customer",
  token: "seed_token_gldx",
  reserve: "seed_reserve_primary",
  price: "seed_price_usd",
  purchase: "seed_tx_purchase",
  allocation: "seed_alloc_purchase",
  ledgerCredit: "seed_ledger_customer_credit",
  ledgerDebit: "seed_ledger_issuance_debit",
  notification: "seed_notification_purchase",
  audit: "seed_audit_purchase",
} as const;

const devPasswords = {
  admin: "GoldX-admin-1",
  operator: "GoldX-operator-1",
  customer: "GoldX-customer-1",
} as const;

function decimal(value: string): Prisma.Decimal {
  return new Prisma.Decimal(value);
}

async function main() {
  const quantity = decimal("10");
  const pricePerGram = decimal("75.25");
  const amount = quantity.mul(pricePerGram);
  const reserveTotal = decimal("1000");
  const reserveAllocated = quantity;
  const reserveAvailable = reserveTotal.minus(reserveAllocated);

  if (!amount.equals(decimal("752.50")) || !reserveAvailable.equals(decimal("990"))) {
    throw new Error("Seed quantities are not exact decimal values");
  }

  const [adminPassword, operatorPassword, customerPassword] = await Promise.all([
    bcrypt.hash(devPasswords.admin, 12),
    bcrypt.hash(devPasswords.operator, 12),
    bcrypt.hash(devPasswords.customer, 12),
  ]);

  const reviewedAt = new Date("2026-12-07T00:00:00.000Z");

  await prisma.$transaction(
    async (tx) => {
      await tx.user.upsert({
        where: { id: ids.admin },
        update: { passwordHash: adminPassword, role: "ADMIN", status: "ACTIVE" },
        create: {
          id: ids.admin,
          email: "admin@goldx.local",
          passwordHash: adminPassword,
          firstName: "Local",
          lastName: "Admin",
          role: "ADMIN",
          status: "ACTIVE",
        },
      });

      await tx.user.upsert({
        where: { id: ids.operator },
        update: { passwordHash: operatorPassword, role: "OPERATOR", status: "ACTIVE" },
        create: {
          id: ids.operator,
          email: "operator@goldx.local",
          passwordHash: operatorPassword,
          firstName: "Local",
          lastName: "Operator",
          role: "OPERATOR",
          status: "ACTIVE",
        },
      });

      await tx.user.upsert({
        where: { id: ids.customer },
        update: { passwordHash: customerPassword, role: "CUSTOMER", status: "ACTIVE" },
        create: {
          id: ids.customer,
          email: "customer@goldx.local",
          passwordHash: customerPassword,
          firstName: "Local",
          lastName: "Customer",
          role: "CUSTOMER",
          status: "ACTIVE",
        },
      });

      await tx.kyc.upsert({
        where: { id: ids.kycAdmin },
        update: { status: "APPROVED", reviewedBy: ids.operator, reviewedAt, submittedAt: reviewedAt },
        create: {
          id: ids.kycAdmin,
          userId: ids.admin,
          status: "APPROVED",
          verificationMethod: "MANUAL_REVIEW",
          reviewedBy: ids.operator,
          reviewedAt,
          submittedAt: reviewedAt,
        },
      });

      await tx.kyc.upsert({
        where: { id: ids.kycOperator },
        update: { status: "APPROVED", reviewedBy: ids.admin, reviewedAt, submittedAt: reviewedAt },
        create: {
          id: ids.kycOperator,
          userId: ids.operator,
          status: "APPROVED",
          verificationMethod: "MANUAL_REVIEW",
          reviewedBy: ids.admin,
          reviewedAt,
          submittedAt: reviewedAt,
        },
      });

      await tx.kyc.upsert({
        where: { id: ids.kycCustomer },
        update: { status: "APPROVED", reviewedBy: ids.admin, reviewedAt, submittedAt: reviewedAt },
        create: {
          id: ids.kycCustomer,
          userId: ids.customer,
          status: "APPROVED",
          verificationMethod: "SIMULATED_DOCUMENT",
          reviewedBy: ids.admin,
          reviewedAt,
          submittedAt: reviewedAt,
        },
      });

      await tx.wallet.upsert({
        where: { id: ids.issuanceWallet },
        update: { goldBalance: quantity.neg(), paymentBalance: decimal("0.00") },
        create: {
          id: ids.issuanceWallet,
          userId: ids.operator,
          address: "gldx:issuance",
          goldBalance: quantity.neg(),
          paymentBalance: decimal("0.00"),
          currency: "USD",
        },
      });

      await tx.wallet.upsert({
        where: { id: ids.customerWallet },
        update: { goldBalance: quantity, paymentBalance: decimal("10000.00") },
        create: {
          id: ids.customerWallet,
          userId: ids.customer,
          address: "gldx:customer:seed",
          goldBalance: quantity,
          paymentBalance: decimal("10000.00"),
          currency: "USD",
        },
      });

      await tx.token.upsert({
        where: { id: ids.token },
        update: {},
        create: {
          id: ids.token,
          symbol: "GLDX",
          name: "GoldX Gold Token",
          decimals: 18,
          backingUnit: "GRAM",
        },
      });

      await tx.goldReserve.upsert({
        where: { id: ids.reserve },
        update: {
          totalGoldGrams: reserveTotal,
          allocatedGoldGrams: reserveAllocated,
          availableGoldGrams: reserveAvailable,
          verificationStatus: "VERIFIED",
          lastVerifiedAt: reviewedAt,
        },
        create: {
          id: ids.reserve,
          custodianName: "Local development custodian",
          vaultReference: "DEV-VAULT-001",
          totalGoldGrams: reserveTotal,
          allocatedGoldGrams: reserveAllocated,
          availableGoldGrams: reserveAvailable,
          verificationStatus: "VERIFIED",
          lastVerifiedAt: reviewedAt,
        },
      });

      await tx.goldPrice.upsert({
        where: { id: ids.price },
        update: { pricePerGram, effectiveAt: reviewedAt },
        create: {
          id: ids.price,
          pricePerGram,
          currency: "USD",
          source: "manual",
          effectiveAt: reviewedAt,
        },
      });

      const purchase = await tx.transaction.findUnique({ where: { id: ids.purchase } });
      if (!purchase) {
        await tx.transaction.create({
          data: {
            id: ids.purchase,
            userId: ids.customer,
            type: "PURCHASE",
            status: "COMPLETED",
            quantityGrams: quantity,
            goldPricePerGram: pricePerGram,
            amount,
            currency: "USD",
            fee: decimal("0.00"),
            idempotencyKey: "seed-purchase-10g",
            reference: "GX-SEED-PUR-0001",
          },
        });
      }

      const allocation = await tx.goldAllocation.findUnique({ where: { id: ids.allocation } });
      if (!allocation) {
        await tx.goldAllocation.create({
          data: {
            id: ids.allocation,
            userId: ids.customer,
            transactionId: ids.purchase,
            allocatedGrams: quantity,
            status: "ALLOCATED",
          },
        });
      }

      const ledgerCredit = await tx.ledgerEntry.findUnique({ where: { id: ids.ledgerCredit } });
      if (!ledgerCredit) {
        await tx.ledgerEntry.create({
          data: {
            id: ids.ledgerCredit,
            transactionId: ids.purchase,
            accountId: ids.customerWallet,
            debitAmount: decimal("0"),
            creditAmount: quantity,
            assetType: "GLDX",
            description: "GLDX credited for the development seed purchase",
            createdAt: reviewedAt,
          },
        });
      }

      const ledgerDebit = await tx.ledgerEntry.findUnique({ where: { id: ids.ledgerDebit } });
      if (!ledgerDebit) {
        await tx.ledgerEntry.create({
          data: {
            id: ids.ledgerDebit,
            transactionId: ids.purchase,
            accountId: ids.issuanceWallet,
            debitAmount: quantity,
            creditAmount: decimal("0"),
            assetType: "GLDX",
            description: "GLDX debited from the issuance account for the development seed purchase",
            createdAt: reviewedAt,
          },
        });
      }

      await tx.notification.upsert({
        where: { id: ids.notification },
        update: {},
        create: {
          id: ids.notification,
          userId: ids.customer,
          type: "TRANSACTION_UPDATE",
          title: "Development purchase recorded",
          body: "10 GLDX were credited to your wallet in the local seed data.",
        },
      });

      const audit = await tx.auditLog.findUnique({ where: { id: ids.audit } });
      if (!audit) {
        await tx.auditLog.create({
          data: {
            id: ids.audit,
            actorId: ids.admin,
            action: "SEED_PURCHASE",
            entityType: "Transaction",
            entityId: ids.purchase,
            newValues: {
              reference: "GX-SEED-PUR-0001",
              quantityGrams: quantity.toFixed(18),
              amount: amount.toFixed(2),
              currency: "USD",
            },
            ipAddress: "127.0.0.1",
            createdAt: reviewedAt,
          },
        });
      }
    },
    { isolationLevel: Prisma.TransactionIsolationLevel.Serializable },
  );
}

main()
  .then(async () => {
    await prisma.$disconnect();
  })
  .catch(async (error: unknown) => {
    console.error(error);
    await prisma.$disconnect();
    process.exit(1);
  });
