const mongoose = require('mongoose');

const educationSchema = new mongoose.Schema(
  {
    institution: { type: String, trim: true, default: '' },
    course: { type: String, trim: true, default: '' },
    yearOfStudy: { type: String, trim: true, default: '' },
  },
  { _id: false }
);

const employmentSchema = new mongoose.Schema(
  {
    companyName: { type: String, trim: true, default: '' },
    yearsOfExperience: { type: Number, min: 0, max: 60, default: 0 },
  },
  { _id: false }
);

const preferencesSchema = new mongoose.Schema(
  {
    budgetMin: { type: Number, min: 0, default: 5000 },
    budgetMax: { type: Number, min: 0, default: 15000 },
    preferredLocation: { type: String, trim: true, default: '' },
    preferredLatitude: { type: Number, default: null },
    preferredLongitude: { type: Number, default: null },
    preferredRoomType: {
      type: String,
      enum: ['Any', 'AC', 'Non-AC'],
      default: 'Any',
    },
    preferredFood: { type: Boolean, default: null },
    preferredSharing: { type: [String], default: [] },
    preferredAmenities: { type: [String], default: [] },
    notificationsEnabled: { type: Boolean, default: true },
    dailyQuoteEnabled: { type: Boolean, default: true },
    newPgAlertsEnabled: { type: Boolean, default: true },
    themeMode: { type: String, enum: ['system', 'light', 'dark'], default: 'system' },
    language: { type: String, enum: ['en', 'ta'], default: 'en' },
  },
  { _id: false }
);

const userSchema = new mongoose.Schema(
  {
    role: {
      type: String,
      enum: ['user', 'owner'],
      required: true,
      index: true,
    },
    name: {
      type: String,
      required: [true, 'Name is required'],
      trim: true,
      minlength: [2, 'Name must be at least 2 characters'],
      maxlength: [100, 'Name cannot exceed 100 characters'],
    },
    email: {
      type: String,
      required: [true, 'Email is required'],
      unique: true,
      lowercase: true,
      trim: true,
      match: [/^[^\s@]+@[^\s@]+\.[^\s@]+$/, 'Please provide a valid email'],
    },
    passwordHash: {
      type: String,
      required: true,
      select: false,
    },
    tokenVersion: {
      type: Number,
      default: 0,
    },
    passwordChangedAt: {
      type: Date,
      default: null,
    },
    passwordRecovery: {
      otpHash: { type: String, default: null, select: false },
      expiresAt: { type: Date, default: null, select: false },
      attempts: { type: Number, default: 0, select: false },
      lastRequestedAt: { type: Date, default: null, select: false },
    },
    profileCompleted: {
      type: Boolean,
      default: true,
    },
    dateOfBirth: {
      type: Date,
      default: null,
    },
    phone: {
      type: String,
      trim: true,
      default: '',
      validate: {
        validator(val) {
          if (!val) return true;
          return /^\d{10}$/.test(val);
        },
        message: 'Phone number must be exactly 10 digits',
      },
    },
    address: {
      type: String,
      trim: true,
      default: '',
      maxlength: 300,
    },
    gender: {
      type: String,
      enum: ['Male', 'Female', 'Other', ''],
      default: '',
    },
    occupation: {
      type: String,
      enum: ['Studying', 'Employee', ''],
      default: '',
    },
    educationDetails: {
      type: educationSchema,
      default: () => ({}),
    },
    employmentDetails: {
      type: employmentSchema,
      default: () => ({}),
    },
    preferences: {
      type: preferencesSchema,
      default: () => ({}),
    },
    privacySettings: {
      showContactOnEnquiry: { type: Boolean, default: false },
      allowLocationPersonalisation: { type: Boolean, default: true },
    },
    isDemo: {
      type: Boolean,
      default: false,
    },
  },
  {
    timestamps: true,
    toJSON: {
      transform(_doc, ret) {
        ret.id = ret._id.toString();
        delete ret._id;
        delete ret.__v;
        delete ret.passwordHash;
        delete ret.passwordRecovery;
        delete ret.tokenVersion;
        return ret;
      },
    },
  }
);

userSchema.index({ role: 1, createdAt: -1 });

module.exports = mongoose.model('User', userSchema);
