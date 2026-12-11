const mongoose = require('mongoose');

const photoSchema = new mongoose.Schema(
  {
    url: { type: String, required: true, trim: true },
    thumbnailUrl: { type: String, trim: true, default: '' },
    publicId: { type: String, trim: true, default: '' },
    caption: { type: String, trim: true, default: '' },
    order: { type: Number, default: 0 },
  },
  { _id: false }
);

const amenitiesSchema = new mongoose.Schema(
  {
    wifi: { type: Boolean, default: false },
    washingMachine: { type: Boolean, default: false },
    parking: { type: Boolean, default: false },
    powerBackup: { type: Boolean, default: false },
    cctv: { type: Boolean, default: false },
    housekeeping: { type: Boolean, default: false },
    waterPurifier: { type: Boolean, default: false },
    attachedBathroom: { type: Boolean, default: false },
    gym: { type: Boolean, default: false },
    studyRoom: { type: Boolean, default: false },
    others: { type: [String], default: [] },
  },
  { _id: false }
);

const pgListingSchema = new mongoose.Schema(
  {
    ownerId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
      index: true,
    },
    pgName: {
      type: String,
      required: [true, 'PG name is required'],
      trim: true,
      minlength: 2,
      maxlength: 120,
    },
    description: {
      type: String,
      trim: true,
      default: '',
      maxlength: 1200,
    },
    businessContact: {
      phone: {
        type: String,
        required: [true, 'Business contact number is required'],
        match: [/^\d{10}$/, 'Contact number must be exactly 10 digits'],
      },
      email: {
        type: String,
        trim: true,
        lowercase: true,
        default: '',
      },
      enquiryHours: {
        type: String,
        trim: true,
        default: '9:00 AM – 8:00 PM',
      },
    },
    address: {
      line1: { type: String, trim: true, default: '' },
      locality: { type: String, required: true, trim: true, index: true },
      city: { type: String, trim: true, default: '', index: true },
      district: { type: String, trim: true, default: '', index: true },
      state: { type: String, trim: true, default: 'Tamil Nadu' },
      pincode: { type: String, trim: true, default: '', index: true },
      fullAddress: { type: String, required: true, trim: true },
    },
    location: {
      type: {
        type: String,
        enum: ['Point'],
        default: 'Point',
      },
      coordinates: {
        type: [Number],
        required: true,
        validate: {
          validator(coords) {
            return (
              Array.isArray(coords) &&
              coords.length === 2 &&
              coords[0] >= -180 &&
              coords[0] <= 180 &&
              coords[1] >= -90 &&
              coords[1] <= 90
            );
          },
          message: 'Location must be [longitude, latitude] within valid range',
        },
      },
    },
    minRent: {
      type: Number,
      required: true,
      min: [1000, 'Minimum rent must be at least ₹1,000'],
      index: true,
    },
    maxRent: {
      type: Number,
      required: true,
      validate: {
        validator(val) {
          return val >= this.minRent;
        },
        message: 'Maximum rent must be greater than or equal to minimum rent',
      },
    },
    securityDeposit: {
      type: Number,
      min: 0,
      default: null,
    },
    totalRooms: {
      type: Number,
      min: 0,
      default: null,
    },
    availableRooms: {
      type: Number,
      min: 0,
      default: null,
    },
    houseRules: {
      type: String,
      trim: true,
      default: '',
      maxlength: 600,
    },
    genderCategory: {
      type: String,
      enum: ['Boys', 'Girls', 'Unisex'],
      required: true,
      index: true,
    },
    sharingTypes: {
      type: [String],
      required: true,
      validate: {
        validator(arr) {
          return Array.isArray(arr) && arr.length > 0;
        },
        message: 'At least one sharing type is required',
      },
      index: true,
    },
    roomTypes: {
      type: [String],
      enum: ['AC', 'Non-AC'],
      required: true,
      validate: {
        validator(arr) {
          return Array.isArray(arr) && arr.length > 0;
        },
        message: 'Select AC and/or Non-AC room type',
      },
      index: true,
    },
    foodAvailable: {
      type: Boolean,
      default: false,
      index: true,
    },
    foodDetails: {
      type: String,
      trim: true,
      default: 'Homely South & North Indian meals',
    },
    amenities: {
      type: amenitiesSchema,
      default: () => ({}),
    },
    amenityTags: {
      type: [String],
      default: [],
      index: true,
    },
    photos: {
      type: [photoSchema],
      default: [],
    },
    favouriteCount: {
      type: Number,
      default: 0,
      min: 0,
    },
    status: {
      type: String,
      enum: ['published', 'draft', 'paused'],
      default: 'published',
      index: true,
    },
    isVerifiedListing: {
      type: Boolean,
      default: false,
    },
    isDemo: {
      type: Boolean,
      default: false,
    },
    listingSource: {
      type: String,
      enum: ['owner', 'demo', 'external'],
      default: 'owner',
      index: true,
    },
    externalAttribution: {
      provider: { type: String, trim: true, default: '' },
      placeId: { type: String, trim: true, default: '' },
      sourceUrl: { type: String, trim: true, default: '' },
    },
    newPgNotificationSent: {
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
        return ret;
      },
    },
  }
);

pgListingSchema.index({ location: '2dsphere' });
pgListingSchema.index({ status: 1, minRent: 1, genderCategory: 1, foodAvailable: 1 });
pgListingSchema.index({
  pgName: 'text',
  'address.locality': 'text',
  'address.fullAddress': 'text',
  description: 'text',
});

pgListingSchema.pre('save', async function syncAmenityTags() {
  const tags = [];
  const a = this.amenities || {};
  if (a.wifi) tags.push('Wi-Fi');
  if (a.washingMachine) tags.push('Washing Machine');
  if (a.parking) tags.push('Parking');
  if (a.powerBackup) tags.push('Power Backup');
  if (a.cctv) tags.push('CCTV');
  if (a.housekeeping) tags.push('Housekeeping');
  if (a.waterPurifier) tags.push('RO Water');
  if (a.attachedBathroom) tags.push('Attached Bath');
  if (a.gym) tags.push('Gym');
  if (a.studyRoom) tags.push('Study Room');
  if (Array.isArray(a.others)) {
    for (const item of a.others) {
      if (item && !tags.includes(item.trim())) {
        tags.push(item.trim());
      }
    }
  }
  this.amenityTags = tags;
});

module.exports = mongoose.model('PgListing', pgListingSchema);
