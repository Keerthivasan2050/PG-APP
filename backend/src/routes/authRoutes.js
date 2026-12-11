const express = require('express');
const rateLimit = require('express-rate-limit');
const env = require('../config/env');
const authController = require('../controllers/authController');
const profileController = require('../controllers/profileController');
const { requireAuth } = require('../middleware/auth');
const {
  registerUserValidator,
  registerOwnerValidator,
  loginValidator,
  forgotPasswordValidator,
  verifyRecoveryCodeValidator,
  resetPasswordValidator,
} = require('../validators/authValidators');

const router = express.Router();

const authLimiter = rateLimit({
  windowMs: env.rateLimitWindowMs,
  max: env.nodeEnv === 'test' ? 1000 : env.authRateLimitMax,
  standardHeaders: true,
  legacyHeaders: false,
  message: {
    success: false,
    message: 'Too many authentication attempts. Please try again later.',
  },
});

const recoveryLimiter = rateLimit({
  windowMs: env.rateLimitWindowMs,
  max: env.nodeEnv === 'test' ? 1000 : 12,
  standardHeaders: true,
  legacyHeaders: false,
  message: {
    success: false,
    message: 'Too many password recovery attempts. Please try again later.',
  },
});

router.post('/register/user', authLimiter, registerUserValidator, authController.registerUser);
router.post('/register/owner', authLimiter, registerOwnerValidator, authController.registerOwner);
router.post('/login', authLimiter, loginValidator, authController.login);
router.post('/forgot-password', recoveryLimiter, forgotPasswordValidator, authController.forgotPassword);
router.post('/verify-recovery-code', recoveryLimiter, verifyRecoveryCodeValidator, authController.verifyRecoveryCode);
router.post('/reset-password', recoveryLimiter, resetPasswordValidator, authController.resetPassword);
router.get('/me', requireAuth, authController.getMe);
router.post('/logout', requireAuth, authController.logout);
router.delete('/account', requireAuth, profileController.deleteAccount);

module.exports = router;
