const express = require('express');
const rateLimit = require('express-rate-limit');
const env = require('../config/env');
const otherController = require('../controllers/otherController');
const { requireAuth, optionalAuth, requireRole } = require('../middleware/auth');
const { upload } = require('../middleware/upload');

const router = express.Router();

const uploadLimiter = rateLimit({
  windowMs: env.rateLimitWindowMs,
  max: env.nodeEnv === 'test' ? 1000 : env.uploadRateLimitMax,
  standardHeaders: true,
  legacyHeaders: false,
  message: {
    success: false,
    message: 'Too many image upload requests. Please try again later.',
  },
});

router.post(
  '/uploads/images',
  uploadLimiter,
  optionalAuth,
  upload.array('images', env.maxImagesPerUpload),
  otherController.uploadImages
);
router.delete(
  '/uploads/images',
  requireAuth,
  requireRole('owner'),
  otherController.deleteUploadedImage
);
router.post('/recommendations/match', optionalAuth, otherController.getSmartMatchRecommendations);
router.post('/notifications/register-device', requireAuth, otherController.registerDeviceToken);
router.get('/notifications', requireAuth, otherController.getNotifications);
router.get('/quotes/today', otherController.getTodayQuote);
router.get('/locations/districts', otherController.getDistricts);
router.get('/locations/search', otherController.searchLocations);
router.get('/locations/reverse', otherController.reverseGeocodeLocation);
router.get('/health', otherController.getHealth);

module.exports = router;
