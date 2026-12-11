// MEMBER 3
const router = require('express').Router();
const c = require('./settings.controller');

router.get('/', c.get);
router.put('/', c.update); // defaultStockLimit, dobReminderDaysBefore, autoSendCustomerWishes, wishMessageTemplate

module.exports = router;
