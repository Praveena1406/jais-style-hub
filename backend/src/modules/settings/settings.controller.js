
const db = require('../../config/db');
const { ok, fail } = require('../../utils/apiResponse');
const settingsRepo = require('../../db/settingsRepo');

exports.get = async (req, res, next) => {
  try {
    const settings = await settingsRepo.getSettings();

    if (!settings) {
      return fail(res, 'Settings not found', 404);
    }

    return ok(res, settings, 'Settings fetched successfully');
  } catch (e) {
    next(e);
  }
};

exports.update = async (req, res, next) => {
  try {
    const {
      defaultStockLimit,
      dobReminderDaysBefore,
      autoSendCustomerWishes,
      wishMessageTemplate,
    } = req.body;

    const fields = [];
    const values = [];

    const addField = (column, value) => {
      values.push(value);
      fields.push(`${column} = $${values.length}`);
    };

    // Validate default stock limit
    if (defaultStockLimit !== undefined) {
      const limit = Number(defaultStockLimit);

      if (!Number.isInteger(limit) || limit < 0 || limit > 100000) {
        return fail(
          res,
          'Default stock alert limit must be a whole number from 0 to 100000'
        );
      }

      addField('default_stock_limit', limit);
    }

    // Validate birthday reminder days
    if (dobReminderDaysBefore !== undefined) {
      const days = Number(dobReminderDaysBefore);

      if (!Number.isInteger(days) || days < 0 || days > 365) {
        return fail(res, 'Reminder days must be between 0 and 365');
      }

      addField('dob_reminder_days_before', days);
    }

    // Validate automatic birthday wishes
    if (autoSendCustomerWishes !== undefined) {
      if (typeof autoSendCustomerWishes !== 'boolean') {
        return fail(res, 'Auto-send setting must be true or false');
      }

      addField('auto_send_customer_wishes', autoSendCustomerWishes);
    }

    // Validate birthday message template
    if (wishMessageTemplate !== undefined) {
      if (
        typeof wishMessageTemplate !== 'string' ||
        !wishMessageTemplate.trim()
      ) {
        return fail(res, 'Valid wish message template is required');
      }

      addField('wish_message_template', wishMessageTemplate.trim());
    }

    if (fields.length === 0) {
      return fail(res, 'No settings provided to update');
    }

    fields.push('updated_at = NOW()');

    const { rows } = await db.query(
      `UPDATE settings
       SET ${fields.join(', ')}
       WHERE id = 1
       RETURNING *`,
      values
    );

    if (rows.length === 0) {
      return fail(res, 'Settings not found', 404);
    }

    return ok(res, rows[0], 'Settings saved');
  } catch (e) {
    next(e);
  }
};
