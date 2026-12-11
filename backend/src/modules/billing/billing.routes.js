const router = require('express').Router();
const c = require('./billing.controller');

router.post('/', c.create);
router.get('/', c.list);
router.get('/:id/pdf', c.pdf);
router.post('/:id/send-whatsapp', c.sendWhatsApp);
router.get('/:id', c.getOne);

module.exports = router;
