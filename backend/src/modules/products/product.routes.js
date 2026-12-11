// MEMBER 1 - route list is the agreed contract. Fill in the controller functions.
const router = require('express').Router();
const c = require('./product.controller');

router.get('/by-barcode', c.byBarcode);
router.get('/low-stock', c.lowStock);          // must stay ABOVE '/:id'
router.post('/bulk', c.bulkCreate);
router.get('/', c.list);                       // ?search=&page=&limit=&active=
router.post('/', c.create);
router.get('/:id', c.getOne);
router.put('/:id', c.update);
router.delete('/:id', c.remove);
router.post('/:id/stock-in', c.stockIn);       // { quantity, note }
router.post('/:id/stock-out', c.stockOut);     // manual stock out { quantity, note }
router.get('/:id/movements', c.productMovements);

module.exports = router;
