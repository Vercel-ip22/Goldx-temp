import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import EmbeddedPostgres from "embedded-postgres";

const serverDir = path.dirname(path.dirname(fileURLToPath(import.meta.url)));
const databaseDir = path.join(serverDir, ".pg-data");
const port = 5432;

const postgres = new EmbeddedPostgres({
  databaseDir,
  user: "goldx",
  password: "goldx",
  port,
  persistent: true,
  autoRehydrateSymlinks: true,
});

if (!fs.existsSync(path.join(databaseDir, "PG_VERSION"))) {
  await postgres.initialise();
}

await postgres.start();

const client = postgres.getPgClient();
await client.connect();
const existing = await client.query("SELECT 1 FROM pg_database WHERE datname = 'goldx'");

if (existing.rowCount === 0) {
  await client.query("CREATE DATABASE goldx");
}

await client.end();
console.log(`Embedded PostgreSQL listening on 127.0.0.1:${port}, database goldx`);
console.log("Stop it with Ctrl+C. This process is the database; closing it stops PostgreSQL.");

await new Promise<void>((resolve) => {
  const stop = () => {
    void postgres.stop().finally(() => resolve());
  };

  process.on("SIGINT", stop);
  process.on("SIGTERM", stop);
});
