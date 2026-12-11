// MEMBER 3 owns this file. A minimal working version is provided so Member 1 can call it from day 1.
const db = require('../../config/db');

/**
 * PUBLIC - used by Member 1 (low stock) and Member 3's birthday job.
 * @param {{type:'low_stock'|'birthday'|'system', title:string, body?:string, data?:object}} payload
 */
exports.notifyAdmin = async ({ type, title, body = null, data = null }) => {
  const { rows } = await db.query(
    'INSERT INTO notifications (type, title, body, data) VALUES ($1, $2, $3, $4) RETURNING *',
    [type, title, body, data ? JSON.stringify(data) : null]
  );
  // TODO Member 3: also send a phone push (Firebase Cloud Messaging) to every row of device_tokens.
  //                Failure to push must never break the caller - wrap in try/catch.
  return rows[0];
};
