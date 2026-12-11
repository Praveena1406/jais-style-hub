const router = require('express').Router();
const c = require('./dashboard.controller');
router.get('/summary', c.summary);
module.exports = router;
