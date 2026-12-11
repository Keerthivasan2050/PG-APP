const { body } = require('express-validator');
const { handleValidation } = require('./validate');

const registerUserValidator = [
  body('name')
    .trim()
    .isLength({ min: 2, max: 100 })
    .withMessage('Full name must be between 2 and 100 characters'),
  body('dateOfBirth')
    .notEmpty()
    .withMessage('Date of birth is required')
    .isISO8601()
    .withMessage('Date of birth must be a valid date')
    .custom((val) => {
      const dob = new Date(val);
      const now = new Date();
      if (dob >= now) {
        throw new Error('Date of birth must be in the past');
      }
      const minBirthYear = now.getFullYear() - 13;
      const cutoff = new Date(minBirthYear, now.getMonth(), now.getDate());
      if (dob > cutoff) {
        throw new Error('Minimum age for creating an account is 13 years');
      }
      return true;
    }),
  body('email')
    .trim()
    .toLowerCase()
    .isEmail()
    .withMessage('Valid email is required'),
  body('password')
    .isLength({ min: 8, max: 72 })
    .withMessage('Password must be at least 8 characters'),
  body('address')
    .trim()
    .isLength({ min: 4, max: 300 })
    .withMessage('Address is required (minimum 4 characters)'),
  body('phone')
    .trim()
    .matches(/^\d{10}$/)
    .withMessage('Phone number must contain exactly 10 digits'),
  body('gender')
    .isIn(['Male', 'Female', 'Other'])
    .withMessage('Gender must be Male, Female, or Other'),
  body('occupation')
    .isIn(['Studying', 'Employee'])
    .withMessage('Occupation must be Studying or Employee'),
  body('educationDetails.institution')
    .if(body('occupation').equals('Studying'))
    .trim()
    .notEmpty()
    .withMessage('School or college name is required for students'),
  body('educationDetails.course')
    .if(body('occupation').equals('Studying'))
    .trim()
    .notEmpty()
    .withMessage('Course or degree is required for students'),
  body('educationDetails.yearOfStudy')
    .if(body('occupation').equals('Studying'))
    .trim()
    .notEmpty()
    .withMessage('Year of study is required for students'),
  body('employmentDetails.companyName')
    .if(body('occupation').equals('Employee'))
    .trim()
    .notEmpty()
    .withMessage('Company name is required for employees'),
  body('employmentDetails.yearsOfExperience')
    .if(body('occupation').equals('Employee'))
    .isFloat({ min: 0, max: 60 })
    .withMessage('Years of experience must be 0 or greater'),
  handleValidation,
];

const registerOwnerValidator = [
  body('pgName')
    .trim()
    .isLength({ min: 2, max: 120 })
    .withMessage('PG name must be between 2 and 120 characters'),
  body('contactNumber')
    .trim()
    .matches(/^\d{10}$/)
    .withMessage('Contact number must contain exactly 10 digits'),
  body('email')
    .trim()
    .toLowerCase()
    .isEmail()
    .withMessage('Valid email is required'),
  body('password')
    .isLength({ min: 8, max: 72 })
    .withMessage('Password must be at least 8 characters'),
  body('pgAddress')
    .optional()
    .trim()
    .isLength({ min: 3, max: 350 })
    .withMessage('PG address must be at least 3 characters'),
  body('district')
    .optional()
    .trim()
    .isLength({ max: 80 })
    .withMessage('District cannot exceed 80 characters'),
  body('city')
    .optional()
    .trim()
    .isLength({ max: 80 })
    .withMessage('City cannot exceed 80 characters'),
  body('locality')
    .optional()
    .trim()
    .isLength({ max: 120 })
    .withMessage('Locality cannot exceed 120 characters'),
  body('pincode')
    .optional({ values: 'falsy' })
    .trim()
    .matches(/^\d{6}$/)
    .withMessage('PIN code must be 6 digits'),
  body('latitude')
    .isFloat({ min: -90, max: 90 })
    .withMessage('Valid latitude is required'),
  body('longitude')
    .isFloat({ min: -180, max: 180 })
    .withMessage('Valid longitude is required'),
  body('minRent')
    .isFloat({ min: 1000, max: 200000 })
    .withMessage('Minimum rent must be at least ₹1,000'),
  body('maxRent')
    .isFloat({ min: 1000, max: 200000 })
    .withMessage('Maximum rent must be at least ₹1,000')
    .custom((val, { req }) => {
      if (Number(val) < Number(req.body.minRent)) {
        throw new Error('Maximum rent must be greater than or equal to minimum rent');
      }
      return true;
    }),
  body('genderCategory')
    .isIn(['Boys', 'Girls', 'Unisex'])
    .withMessage('Gender category must be Boys, Girls, or Unisex'),
  body('sharingTypes')
    .isArray({ min: 1 })
    .withMessage('Select at least one sharing type'),
  body('foodAvailable')
    .optional()
    .isBoolean()
    .withMessage('Food availability must be true or false'),
  handleValidation,
];

const loginValidator = [
  body('email')
    .trim()
    .toLowerCase()
    .isEmail()
    .withMessage('Valid email is required'),
  body('password').notEmpty().withMessage('Password is required'),
  body('role')
    .optional()
    .isIn(['user', 'owner'])
    .withMessage('Role must be user or owner'),
  handleValidation,
];

const forgotPasswordValidator = [
  body('email')
    .trim()
    .toLowerCase()
    .isEmail()
    .withMessage('Valid email is required'),
  handleValidation,
];

const verifyRecoveryCodeValidator = [
  body('email')
    .trim()
    .toLowerCase()
    .isEmail()
    .withMessage('Valid email is required'),
  body('code')
    .trim()
    .matches(/^\d{6}$/)
    .withMessage('Verification code must be 6 digits'),
  handleValidation,
];

const resetPasswordValidator = [
  body('email')
    .trim()
    .toLowerCase()
    .isEmail()
    .withMessage('Valid email is required'),
  body('code')
    .trim()
    .matches(/^\d{6}$/)
    .withMessage('Verification code must be 6 digits'),
  body('newPassword')
    .isLength({ min: 8, max: 72 })
    .withMessage('New password must be between 8 and 72 characters'),
  handleValidation,
];

module.exports = {
  registerUserValidator,
  registerOwnerValidator,
  loginValidator,
  forgotPasswordValidator,
  verifyRecoveryCodeValidator,
  resetPasswordValidator,
};
