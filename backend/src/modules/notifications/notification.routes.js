// MEMBER 3
const router = require('express').Router();
const c = require('./notification.controller');

router.get('/', c.list);                    // ?page=&unread=true
router.get('/unread-count', c.unreadCount); // must stay ABOVE '/:id'
router.patch('/read-all', c.markAllRead);
router.delete('/', c.removeMany);
router.patch('/:id/read', c.markRead);
router.post('/device-token', c.saveDeviceToken); // { token, platform }

module.exports = router;
