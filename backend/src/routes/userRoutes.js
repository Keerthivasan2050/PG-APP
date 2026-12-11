const express = require('express');
const profileController = require('../controllers/profileController');
const { requireAuth, requireRole } = require('../middleware/auth');

const router = express.Router();

router.get('/profile', requireAuth, requireRole('user'), profileController.getUserProfile);
router.patch('/profile', requireAuth, requireRole('user'), profileController.updateUserProfile);
router.delete('/profile', requireAuth, requireRole('user'), profileController.deleteAccount);

module.exports = router;
