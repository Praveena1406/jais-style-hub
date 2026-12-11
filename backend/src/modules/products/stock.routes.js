// MEMBER 1
const router = require('express').Router();
const c = require('./product.controller');

router.get('/movements', c.allMovements); // ?type=in|out&from=&to=&page=

module.exports = router;
