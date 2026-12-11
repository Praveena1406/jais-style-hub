// CORE - shared database helper (plain SQL with the `pg` library, no ORM).
const { Pool, types } = require('pg');

// Return numbers as JS numbers (pg returns NUMERIC/BIGINT as strings by default)
types.setTypeParser(1700, (v) => parseFloat(v)); // NUMERIC  (prices, totals)
types.setTypeParser(20, (v) => parseInt(v, 10)); // BIGINT   (COUNT(*) results)
// Keep DATE as 'YYYY-MM-DD' text so a birthday never shifts by a day because of time zones
types.setTypeParser(1082, (v) => v);

const pool = new Pool({
  connectionString: process.env.DATABASE_URL,
  ssl: process.env.DB_SSL === 'true' ? { rejectUnauthorized: false } : false,
});

// snake_case column  ->  camelCase key   (stock_quantity -> stockQuantity)
const camel = (s) => s.replace(/_([a-z])/g, (_, c) => c.toUpperCase());
const camelRow = (row) => Object.fromEntries(Object.entries(row).map(([k, v]) => [camel(k), v]));

/**
 * Run one SQL query.  Use $1, $2 ... for values (NEVER put user input directly into the SQL text).
 *   const { rows } = await db.query('SELECT * FROM products WHERE id = $1', [id]);
 * Rows come back with camelCase keys, so the API and the Flutter app use names like stockQuantity.
 * Pass `client` (from withTransaction) as the 3rd argument to run inside a transaction.
 */
async function query(text, params = [], client = null) {
  const res = await (client || pool).query(text, params);
  return { rows: res.rows.map(camelRow), rowCount: res.rowCount };
}

/**
 * Run several queries as ONE unit: if anything throws, everything is rolled back.
 *   await db.withTransaction(async (client) => {
 *     await db.query('INSERT ...', [...], client);
 *     await db.query('UPDATE ...', [...], client);
 *   });
 */
async function withTransaction(work) {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const result = await work(client);
    await client.query('COMMIT');
    return result;
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
  }
}

async function connectDB() {
  try {
    await pool.query('SELECT 1');
    console.log('PostgreSQL connected');
  } catch (err) {
    console.error('PostgreSQL connection failed:', err.message);
    process.exit(1);
  }
}

module.exports = { pool, query, withTransaction, connectDB };
