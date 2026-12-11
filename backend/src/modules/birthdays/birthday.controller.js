
const birthdayService = require('./birthday.service');
const settingsRepo = require('../../db/settingsRepo');

// GET /api/birthdays?range=2days|weekly|monthly
exports.list = async (req, res, next) => {
  try {
    const range = req.query.range || 'monthly';

    const birthdays = await birthdayService.getUpcoming(range);

    res.json({
      success: true,
      data: birthdays,
      message: 'Birthdays fetched successfully',
    });
  } catch (error) {
    if (error.message === 'Invalid birthday range') {
      return res.status(400).json({
        success: false,
        data: null,
        message: error.message,
      });
    }

    next(error);
  }
};

// POST /api/birthdays/:customerId/send-wish
exports.sendWish = async (req, res, next) => {
  try {
    const customerId = Number(req.params.customerId);

    if (!Number.isInteger(customerId) || customerId <= 0) {
      return res.status(400).json({
        success: false,
        data: null,
        message: 'Invalid customer ID',
      });
    }

    const birthdays = await birthdayService.getUpcoming('monthly');

    const customer = birthdays.find(
      (item) => item.customerId === customerId
    );

    if (!customer) {
      return res.status(404).json({
        success: false,
        data: null,
        message: 'Customer birthday not found',
      });
    }

    const settings = await settingsRepo.getSettings();

    const template =
      settings?.wishMessageTemplate ||
      "Happy Birthday {name}! Wishing you a wonderful year ahead. - Jai's Style Hub";

    const message = template.replaceAll('{name}', customer.name);

    const result = await birthdayService.sendCustomerMessage(
      customer.phone,
      message
    );

    res.json({
      success: true,
      data: {
        customerId,
        phone: customer.phone,
        message,
        sent: result.sent,
      },
      message: result.message,
    });
  } catch (error) {
    next(error);
  }
};
