const router=require('express').Router();const auth=require('../middleware/auth.middleware');
router.use('/auth',require('../modules/auth/auth.routes'));
router.use(auth);
router.use('/dashboard',require('../modules/dashboard/dashboard.routes'));
router.use('/customers',require('../modules/billing/customer.routes')); // invoice-created customer lookup only
router.use('/products',require('../modules/products/product.routes'));
router.use('/stock',require('../modules/products/stock.routes'));
router.use('/invoices',require('../modules/billing/billing.routes'));
router.use('/birthdays',require('../modules/birthdays/birthday.routes'));
router.use('/notifications',require('../modules/notifications/notification.routes'));
router.use('/settings',require('../modules/settings/settings.routes'));
module.exports=router;
