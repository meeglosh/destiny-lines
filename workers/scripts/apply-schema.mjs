// Apply db/schema.sql to Neon. Stands in for `psql -f`, which is not installed on the
// owner's machine, and uses the same HTTP driver the Worker does.
//
//   DATABASE_URL=... node --experimental-strip-types scripts/apply-schema.mjs
//
// schema.sql is written to be idempotent (`create table if not exists`), so re-running
// it is safe. Statements are split on semicolons after line comments are stripped; that
// is only sound because the schema contains no functions or dollar-quoted bodies. If one
// is ever added, switch to a real parser or to psql.
import { readFileSync } from "node:fs";
import { neon } from "@neondatabase/serverless";

const url = process.env.DATABASE_URL;
if (!url) {
  console.error("DATABASE_URL is not set");
  process.exit(1);
}

const sql = neon(url);
const source = readFileSync(new URL("../../db/schema.sql", import.meta.url), "utf8");
const statements = source
  .split("\n")
  .map((line) => line.replace(/--.*$/, ""))
  .join("\n")
  .split(";")
  .map((s) => s.trim())
  .filter(Boolean);

console.log(`applying ${statements.length} statements`);
for (const statement of statements) {
  const label = statement.replace(/\s+/g, " ").slice(0, 68);
  try {
    await sql.query(statement);
    console.log(`  ok   ${label}`);
  } catch (error) {
    console.error(`  FAIL ${label}\n       ${error.message}`);
    process.exit(1);
  }
}

const tables = await sql.query(
  "select table_name from information_schema.tables where table_schema = 'public' order by 1",
);
console.log("\ntables:", tables.map((r) => r.table_name).join(", "));
