// Removes composite/unsupported size rows from the configured database.
require('dotenv').config();
const fs = require('fs');
const path = require('path');
const { pool } = require('../src/config/db');

(async () => {
  const client = await pool.connect();
  try {
    await client.query(
      fs.readFileSync(
        path.join(__dirname, '../db/migrations/002_product_sizes.sql'),
        'utf8'
      )
    );
    console.log('Product size migration complete.');
  } catch (error) {
    await client.query('ROLLBACK');
    throw error;
  } finally {
    client.release();
  }
})()
  .catch(error => {
    console.error('Product size migration failed:', error.message);
    process.exitCode = 1;
  })
  .finally(() => pool.end());
