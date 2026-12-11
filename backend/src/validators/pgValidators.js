const { body, param, query } = require('express-validator');
const { handleValidation } = require('./validate');

const createOrUpdatePgValidator = [
  body('pgName')
    .optional()
    .trim()
    .isLength({ min: 2, max: 120 })
    .withMessage('PG name must be between 2 and 120 characters'),
  body('minRent')
    .optional()
    .isFloat({ min: 1000, max: 200000 })
    .withMessage('Minimum rent must be at least ₹1,000'),
  body('maxRent')
    .optional()
    .isFloat({ min: 1000, max: 200000 })
    .withMessage('Maximum rent must be at least ₹1,000'),
  body('securityDeposit')
    .optional({ values: 'null' })
    .isFloat({ min: 0, max: 500000 })
    .withMessage('Security deposit must be 0 or greater'),
  body('totalRooms')
    .optional({ values: 'null' })
    .isInt({ min: 0, max: 2000 })
    .withMessage('Total rooms must be a non-negative integer'),
  body('availableRooms')
    .optional({ values: 'null' })
    .isInt({ min: 0, max: 2000 })
    .withMessage('Available rooms must be a non-negative integer'),
  body('houseRules')
    .optional()
    .trim()
    .isLength({ max: 600 })
    .withMessage('House rules must be 600 characters or fewer'),
  body('genderCategory')
    .optional()
    .isIn(['Boys', 'Girls', 'Unisex'])
    .withMessage('Gender category must be Boys, Girls, or Unisex'),
  body('sharingTypes')
    .optional()
    .isArray({ min: 1 })
    .withMessage('At least one sharing type is required'),
  body('businessContact.phone')
    .optional()
    .trim()
    .matches(/^\d{10}$/)
    .withMessage('Business contact phone must be exactly 10 digits'),
  body('latitude')
    .optional()
    .isFloat({ min: -90, max: 90 })
    .withMessage('Valid latitude is required'),
  body('longitude')
    .optional()
    .isFloat({ min: -180, max: 180 })
    .withMessage('Valid longitude is required'),
  body('pincode')
    .optional({ values: 'falsy' })
    .trim()
    .matches(/^\d{6}$/)
    .withMessage('PIN code must be 6 digits'),
  body('status')
    .optional()
    .isIn(['published', 'draft', 'paused'])
    .withMessage('Status must be published, draft, or paused'),
  handleValidation,
];

const nearbyQueryValidator = [
  query('lat')
    .isFloat({ min: -90, max: 90 })
    .withMessage('Valid latitude (lat) is required'),
  query('lng')
    .isFloat({ min: -180, max: 180 })
    .withMessage('Valid longitude (lng) is required'),
  query('radiusKm')
    .optional()
    .isFloat({ min: 0.5, max: 100 })
    .withMessage('radiusKm must be between 0.5 and 100'),
  handleValidation,
];

const pgIdParamValidator = [
  param('id').isMongoId().withMessage('Invalid PG ID format'),
  handleValidation,
];

const favPgIdParamValidator = [
  param('pgId').isMongoId().withMessage('Invalid PG ID format'),
  handleValidation,
];

const compareValidator = [
  body('pgIds')
    .isArray({ min: 2, max: 6 })
    .withMessage('Provide between 2 and 6 PG IDs to compare'),
  body('pgIds.*').isMongoId().withMessage('Each PG ID must be valid'),
  handleValidation,
];

module.exports = {
  createOrUpdatePgValidator,
  nearbyQueryValidator,
  pgIdParamValidator,
  favPgIdParamValidator,
  compareValidator,
};
