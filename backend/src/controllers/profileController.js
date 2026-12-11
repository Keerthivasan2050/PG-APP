const env = require('../config/env');
const User = require('../models/User');
const PgListing = require('../models/PgListing');
const Favourite = require('../models/Favourite');
const PgReport = require('../models/PgReport');
const DeviceToken = require('../models/DeviceToken');
const Notification = require('../models/Notification');
const { cleanupPgPhotos } = require('./pgController');
const { AppError } = require('../utils/errors');

function isPlainObject(value) {
  return Boolean(value && typeof value === 'object' && !Array.isArray(value));
}

function pickAllowedKeys(source, allowedKeys) {
  const out = {};
  for (const key of allowedKeys) {
    if (source[key] !== undefined) {
      out[key] = source[key];
    }
  }
  return out;
}

const ALLOWED_PREFERENCE_KEYS = [
  'budgetMin',
  'budgetMax',
  'preferredLocation',
  'preferredLatitude',
  'preferredLongitude',
  'preferredRoomType',
  'preferredFood',
  'preferredSharing',
  'preferredAmenities',
  'notificationsEnabled',
  'dailyQuoteEnabled',
  'newPgAlertsEnabled',
  'themeMode',
  'language',
];

const ALLOWED_PRIVACY_KEYS = [
  'showContactOnEnquiry',
  'allowLocationPersonalisation',
];

async function getUserProfile(req, res) {
  return res.status(200).json({
    success: true,
    profile: req.user.toJSON(),
  });
}

async function updateUserProfile(req, res, next) {
  try {
    const allowedFields = [
      'name',
      'dateOfBirth',
      'phone',
      'address',
      'gender',
      'occupation',
      'educationDetails',
      'employmentDetails',
      'preferences',
      'privacySettings',
    ];

    const updates = pickAllowedKeys(req.body || {}, allowedFields);

    if (updates.name !== undefined && typeof updates.name !== 'string') {
      return next(new AppError('Name must be a valid string', 400));
    }
    if (updates.address !== undefined && typeof updates.address !== 'string') {
      return next(new AppError('Address must be a valid string', 400));
    }

    if (updates.phone !== undefined) {
      if (typeof updates.phone !== 'string' || (updates.phone && !/^\d{10}$/.test(updates.phone))) {
        return next(new AppError('Phone number must contain exactly 10 digits', 400));
      }
    }

    if (updates.dateOfBirth !== undefined && updates.dateOfBirth !== null) {
      const dob = new Date(updates.dateOfBirth);
      if (Number.isNaN(dob.getTime()) || dob >= new Date()) {
        return next(new AppError('Invalid date of birth', 400));
      }
      updates.dateOfBirth = dob;
    }

    if (updates.educationDetails !== undefined) {
      if (!isPlainObject(updates.educationDetails)) {
        return next(new AppError('Invalid educationDetails format', 400));
      }
      updates.educationDetails = pickAllowedKeys(updates.educationDetails, [
        'institution',
        'course',
        'yearOfStudy',
      ]);
    }

    if (updates.employmentDetails !== undefined) {
      if (!isPlainObject(updates.employmentDetails)) {
        return next(new AppError('Invalid employmentDetails format', 400));
      }
      updates.employmentDetails = pickAllowedKeys(updates.employmentDetails, [
        'companyName',
        'yearsOfExperience',
      ]);
    }

    if (updates.preferences !== undefined) {
      if (!isPlainObject(updates.preferences)) {
        return next(new AppError('Invalid preferences format', 400));
      }
      const currentPrefs = req.user.preferences ? req.user.preferences.toObject() : {};
      updates.preferences = {
        ...currentPrefs,
        ...pickAllowedKeys(updates.preferences, ALLOWED_PREFERENCE_KEYS),
      };
    }

    if (updates.privacySettings !== undefined) {
      if (!isPlainObject(updates.privacySettings)) {
        return next(new AppError('Invalid privacySettings format', 400));
      }
      const currentPrivacy = req.user.privacySettings?.toObject
        ? req.user.privacySettings.toObject()
        : req.user.privacySettings || {};
      const nextPrivacy = {
        ...currentPrivacy,
        ...pickAllowedKeys(updates.privacySettings, ALLOWED_PRIVACY_KEYS),
      };
      const effectiveDob = updates.dateOfBirth || req.user.dateOfBirth;
      if (effectiveDob) {
        const dobDate = new Date(effectiveDob);
        const now = new Date();
        const cutoff18 = new Date(now.getFullYear() - 18, now.getMonth(), now.getDate());
        if (!Number.isNaN(dobDate.getTime()) && dobDate > cutoff18) {
          nextPrivacy.showContactOnEnquiry = false;
        }
      }
      updates.privacySettings = nextPrivacy;
    }

    const updated = await User.findByIdAndUpdate(
      req.user._id,
      { $set: updates },
      { returnDocument: 'after', runValidators: true }
    );

    return res.status(200).json({
      success: true,
      message: 'Profile updated successfully',
      profile: updated.toJSON(),
    });
  } catch (err) {
    return next(err);
  }
}

async function getOwnerProfile(req, res) {
  return res.status(200).json({
    success: true,
    profile: req.user.toJSON(),
  });
}

async function updateOwnerProfile(req, res, next) {
  try {
    const allowedFields = ['name', 'phone', 'address', 'preferences'];
    const updates = pickAllowedKeys(req.body || {}, allowedFields);

    if (updates.name !== undefined && typeof updates.name !== 'string') {
      return next(new AppError('Name must be a valid string', 400));
    }
    if (updates.address !== undefined && typeof updates.address !== 'string') {
      return next(new AppError('Address must be a valid string', 400));
    }

    if (updates.phone !== undefined) {
      if (typeof updates.phone !== 'string' || (updates.phone && !/^\d{10}$/.test(updates.phone))) {
        return next(new AppError('Phone number must contain exactly 10 digits', 400));
      }
    }

    if (updates.preferences !== undefined) {
      if (!isPlainObject(updates.preferences)) {
        return next(new AppError('Invalid preferences format', 400));
      }
      const currentPrefs = req.user.preferences ? req.user.preferences.toObject() : {};
      updates.preferences = {
        ...currentPrefs,
        ...pickAllowedKeys(updates.preferences, ALLOWED_PREFERENCE_KEYS),
      };
    }

    const updated = await User.findByIdAndUpdate(
      req.user._id,
      { $set: updates },
      { returnDocument: 'after', runValidators: true }
    );

    return res.status(200).json({
      success: true,
      message: 'Owner profile updated successfully',
      profile: updated.toJSON(),
    });
  } catch (err) {
    return next(err);
  }
}

async function deleteAccount(req, res, next) {
  try {
    if (env.isProd && req.user.isDemo) {
      return next(
        new AppError('Demo accounts cannot be modified in production.', 403)
      );
    }

    const userId = req.user._id;
    await Promise.all([
      DeviceToken.deleteMany({ userId }),
      Notification.deleteMany({ recipientId: userId }),
    ]);

    if (req.user.role === 'user') {
      const userFavs = await Favourite.find({ userId }).select('pgId').lean();
      const favPgIds = userFavs.map((f) => f.pgId);
      if (favPgIds.length > 0) {
        await PgListing.updateMany(
          { _id: { $in: favPgIds }, favouriteCount: { $gt: 0 } },
          { $inc: { favouriteCount: -1 } }
        );
      }
      await Favourite.deleteMany({ userId });
    } else if (req.user.role === 'owner') {
      const ownedPgs = await PgListing.find({ ownerId: userId });
      const ownedPgIds = ownedPgs.map((p) => p._id);
      const allPhotos = ownedPgs.flatMap((p) =>
        Array.isArray(p.photos) ? p.photos : []
      );
      if (ownedPgIds.length > 0) {
        await Promise.all([
          Favourite.deleteMany({ pgId: { $in: ownedPgIds } }),
          PgReport.deleteMany({ pgId: { $in: ownedPgIds } }),
        ]);
      }
      await PgListing.deleteMany({ ownerId: userId });
      await cleanupPgPhotos(allPhotos);
    }

    await User.findByIdAndDelete(userId);

    return res.status(200).json({
      success: true,
      message: 'Account and associated data deleted successfully',
    });
  } catch (err) {
    return next(err);
  }
}

module.exports = {
  getUserProfile,
  updateUserProfile,
  getOwnerProfile,
  updateOwnerProfile,
  deleteAccount,
};
