const router = require('express').Router();
const c = require('./customer.controller');

router.get('/', c.list);
router.post('/', c.create);
router.get('/search', c.searchByPhone);

module.exports = router;
