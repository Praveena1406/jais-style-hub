// CORE helper (working) - read the single settings row. Member 1 uses it for the default stock limit.
const db = require('../config/db');

exports.getSettings = async () => {
  const { rows } = await db.query('SELECT * FROM settings WHERE id = 1');
  return rows[0];
  // -> { defaultStockLimit, dobReminderDaysBefore, autoSendCustomerWishes, wishMessageTemplate }
};
