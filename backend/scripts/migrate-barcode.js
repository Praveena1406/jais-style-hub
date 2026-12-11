// Safe additive migration; run against the existing configured database.
require('dotenv').config();
const fs = require('fs');
const path = require('path');
const { pool } = require('../src/config/db');

(async () => {
  const client = await pool.connect();
  try {
    await client.query(fs.readFileSync(path.join(__dirname, '../db/migrations/001_product_barcode.sql'), 'utf8'));
    console.log('Product barcode migration complete.');
  } catch (error) {
    await client.query('ROLLBACK');
    throw error;
  } finally {
    client.release();
  }
})().catch(error => {
  console.error('Barcode migration failed:', error.message);
  process.exitCode = 1;
}).finally(() => pool.end());
