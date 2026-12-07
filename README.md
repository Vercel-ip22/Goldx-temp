# GoldX

GoldX is a local MVP foundation for a gold-backed digital asset platform. Users will register, complete simulated KYC, buy digital gold, view a portfolio, and request redemption. This repository contains the application shell, the API, and the database. It does not call payment, identity, custody, or market-data providers.

## Stack

- **Client:** React, TypeScript, Vite, Tailwind CSS, shadcn/ui, Lucide, Recharts, React Router, TanStack Query, React Hook Form
- **Server:** Node.js, Express, TypeScript, Prisma, PostgreSQL, JWT, bcrypt, Zod

## Prerequisites

- Node.js 18 or newer
- npm
- PostgreSQL from `npm run db:embedded`, on `127.0.0.1:5432`

## Run locally

From the repository root:

```bash
cp .env.example .env
npm install
npm run db:embedded
```

Leave that database process running, then in another terminal:

```bash
npm run db:migrate
npm run db:seed
npm run dev
```

- Client: http://localhost:5173
- API health: http://localhost:4000/api/health

`npm run dev` starts the API and the Vite client together. Use `npm run dev:server` or `npm run dev:client` to start one side.

The health check returns `200` when PostgreSQL answers and `503` when the API is up but the database is not. `?verbose=true` adds uptime, Node version, and the environment name. Any other `verbose` value is rejected by request validation.

## Scripts

| Command | Purpose |
| --- | --- |
| `npm run dev` | API and client |
| `npm run build` | Compile the server and build the client |
| `npm run typecheck` | Type-check both applications |
| `npm run db:embedded` | Start PostgreSQL on port 5432 |
| `npm run db:migrate` | Apply committed Prisma migrations |
| `npm run db:migrate:dev` | Create a new migration during development |
| `npm run db:seed` | Load development users, reserve, price, and one balanced purchase |
| `npm run db:validate` | Validate the Prisma schema |
| `npm run db:studio` | Open Prisma Studio |

## Environment

Copy `.env.example` to `.env` at the repository root. The API and Prisma CLI both read that file. Vite reads `VITE_*` values from the same file.

| Variable | Role |
| --- | --- |
| `PORT` | API port, default `4000` |
| `DATABASE_URL` | PostgreSQL connection string |
| `JWT_SECRET` | Signing secret for access tokens. Minimum 16 characters |
| `JWT_EXPIRES_IN` | Access-token lifetime, default `7d` |
| `BCRYPT_SALT_ROUNDS` | Password hash cost, default `12` |
| `CLIENT_ORIGIN` | Browser origin allowed by CORS |
| `VITE_API_URL` | API origin used by the client |

The local database user, password, and database name are `goldx`. The port is `5432`. These values are for local development.

## Layout

```text
client/                 React customer application
  src/components/       Layout, form controls, tables, and charts
  src/pages/            Sign-in, overview, buy, wallet, transactions, redemption, profile, settings
  src/lib/              API client, auth session, decimal formatting
server/
  prisma/               Schema and SQL migrations
  src/config/           Environment and CORS
  src/common/           Shared errors and async handler
  src/middleware/       Logging, validation, authentication, 404, errors
  src/lib/              Prisma, password hashing, JWT
  src/modules/          Auth, users, KYC, gold, wallet, transactions, admin, health
  src/routes/           API router
```

HTTP modules stay split into a router, a controller, and a service. Register new routes from `server/src/routes/index.ts`.

The customer app talks to the API with the bearer token from sign-in. Purchases send `Idempotency-Key`. Prices, fees, and balances are loaded from the API.

## Database

`npm run db:migrate` applies `server/prisma/migrations`. Then `npm run db:seed` loads local development rows.

The schema uses `Decimal` for gold quantities and money. Ledger rows are append-only, and a database trigger rejects deletes and edits of completed transactions. Financial application code should use `runInTransaction` in `server/src/lib/unitOfWork.ts`.

One `GLDX` represents one gram of gold. Wallet balance is ledger credits minus ledger debits. The seeded issuance wallet is negative by the 10 grams credited to the customer. The development reserve is marked verified so the local purchase API can allocate it, and the customer wallet starts with a simulated payment balance of 10000.00 USD. Neither the reserve flag nor the payment balance represents a live vault audit or a bank account.

Development seed sign-in, for the local API:

| Email | Password | Role |
| --- | --- | --- |
| `admin@goldx.local` | `GoldX-admin-1` | ADMIN |
| `operator@goldx.local` | `GoldX-operator-1` | OPERATOR |
| `customer@goldx.local` | `GoldX-customer-1` | CUSTOMER |

These passwords are for the local database seed only.

## API

Interactive docs: http://localhost:4000/api/docs

OpenAPI document: http://localhost:4000/api/openapi.json

`npm test` runs the decimal business-rule checks and a PostgreSQL integration test. The integration test starts its own database, applies the migrations, and exercises registration, login, authorization, simulated KYC review, purchase, reserve allocation, idempotency, insufficient reserve and payment, redemption, token burning, reserve release, audit logs, rate limiting, and the development seed. It does not use the database on port 5432. Money and gram math uses Prisma `Decimal`. Purchases and redemptions commit inside `runInTransaction`. Send `Idempotency-Key` on `POST /api/gold/purchase`. The development gold price is the mock provider unless `GOLD_PRICE_PROVIDER=manual`.

Customer routes require a bearer token and the `CUSTOMER` role for purchases, redemptions, and KYC submission. Admin and operator routes are under `/api/admin`. The administration desk is at http://localhost:5173/admin. Administrators can register reserves. Operators can review them, along with KYC and redemptions. Customers receive 403 on `/api/admin`. Reserve registration is rejected for operators as well.

## What is functional

Against a migrated PostgreSQL database, these behaviors are enforced by the API, not only by the React screens:

- Registration, bcrypt password checks, and JWT sessions stored in `auth_sessions`. Logout revokes the session. Protected routes read the role from that database session.
- Simulated KYC status changes, including administrator approval and rejection. A customer cannot review their own record.
- Mock or manually stored gold prices, purchase quotes, and purchases. A purchase allocates verified reserve grams, debits the simulated payment balance, credits GLDX, and writes balanced ledger rows in one serializable transaction.
- Redemption requests lock grams until an administrator approves or rejects them. Approval burns GLDX and releases allocated reserve grams once. A second approval does not burn again.
- Idempotency keys stop a completed purchase from being applied twice. Failed purchases leave balances and reserves unchanged.
- Administrator and operator authorization, reserve registration limited to administrators, and an audit row for each KYC review, redemption review, and reserve registration.
- The customer desk and the administration desk both call these APIs.

## What is simulated

- KYC does not collect or verify identity documents.
- The payment balance is a database number. There is no bank or card charge.
- The gold price comes from the mock provider or a row in `gold_prices`. It is not a live market feed.
- `VAULT_PICKUP` and `INSURED_DELIVERY` are status labels. No vault releases gold and no shipment is created.
- Password recovery validates the email and explains that no reset message is sent.
- There is no custody API or email provider.
- Blockchain broadcasting is disabled. A customer can connect a browser wallet on Settings. GoldX checks the selected network, a one-time server message, and that the signature recovers to that address. The link does not read an ERC-20 balance or send a transaction. Staff still see on-chain supply as not observed. The migration plan is in [docs/blockchain-migration.md](docs/blockchain-migration.md).

## Production boundary

Access tokens are HS256 JWTs. Passwords are bcrypt hashes and are not returned by the API. Requests are validated with Zod. Prisma parameterizes queries, including the row locks. The client renders text through React. State-changing requests require an `Authorization` bearer header, so a cookie submitted by another site is not accepted. Authentication attempts are rate limited. `.env` is gitignored; `.env.example` contains local development values only. Unexpected errors return a generic message, and invalid tokens return 401.
