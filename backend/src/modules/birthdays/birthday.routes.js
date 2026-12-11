// MEMBER 3
const router = require('express').Router();
const c = require('./birthday.controller');

router.get('/', c.list);                         // ?range=today|weekly|monthly
router.post('/:customerId/send-wish', c.sendWish); // manual "send message to customer"

module.exports = router;
