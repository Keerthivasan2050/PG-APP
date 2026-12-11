const env = require('../config/env');
const PgListing = require('../models/PgListing');
const DeviceToken = require('../models/DeviceToken');
const Notification = require('../models/Notification');
const User = require('../models/User');
const { getDbStatus } = require('../config/db');
const { isCloudinaryConfigured } = require('../config/cloudinary');
const { getFirebaseStatus } = require('../config/firebase');
const { persistUploadedFiles, deleteUploadedAsset } = require('../middleware/upload');
const { calculateSmartMatch } = require('../services/smartMatchService');
const { getExternalProviderStatus } = require('../services/externalPlacesService');
const { getEmailStatus } = require('../services/emailService');
const {
  TAMIL_NADU_DISTRICTS,
  searchTamilNaduLocations,
  findNearestTamilNaduLocation,
} = require('../data/tamilNaduLocations');
const { getQuoteForDate } = require('../utils/quotes');
const { AppError } = require('../utils/errors');

function resolveUploadBaseUrl(req) {
  if (env.publicBaseUrl) {
    return env.publicBaseUrl;
  }
  const rawHost = String(req.get('host') || '').trim();
  const safeHost = /^[a-zA-Z0-9.-]+(:\d{1,5})?$/.test(rawHost) ? rawHost : '';
  if (!safeHost) {
    return '';
  }
  const protocol = req.secure || req.get('x-forwarded-proto') === 'https' ? 'https' : req.protocol;
  return `${protocol}://${safeHost}`;
}

async function uploadImages(req, res, next) {
  try {
    if (req.user && req.user.role !== 'owner') {
      return next(new AppError('Only PG Owner accounts can upload property images.', 403));
    }
    if (env.isProd && !isCloudinaryConfigured()) {
      return next(
        new AppError(
          'Permanent cloud image storage (Cloudinary) is not configured on this server. Configure CLOUDINARY_CLOUD_NAME, CLOUDINARY_API_KEY, and CLOUDINARY_API_SECRET to enable persistent property image uploads.',
          503,
          undefined,
          { code: 'CLOUD_STORAGE_UNCONFIGURED', persistentStorage: false }
        )
      );
    }
    if (!req.files || req.files.length === 0) {
      return next(new AppError('Please attach at least one image file', 400));
    }
    const baseUrl = resolveUploadBaseUrl(req);
    const photos = await persistUploadedFiles(req.files, baseUrl);
    return res.status(201).json({
      success: true,
      storage: isCloudinaryConfigured() ? 'cloudinary' : 'local',
      persistentStorage: isCloudinaryConfigured(),
      count: photos.length,
      photos,
    });
  } catch (err) {
    return next(err);
  }
}

async function getSmartMatchRecommendations(req, res, next) {
  try {
    const incomingPrefs = req.body && typeof req.body === 'object' ? req.body : {};
    const savedPrefs = req.user?.preferences
      ? req.user.preferences.toObject()
      : {};

    const preferences = {
      budgetMin: incomingPrefs.budgetMin ?? savedPrefs.budgetMin ?? 5000,
      budgetMax: incomingPrefs.budgetMax ?? savedPrefs.budgetMax ?? 15000,
      preferredLocation:
        typeof incomingPrefs.preferredLocation === 'string'
          ? incomingPrefs.preferredLocation
          : savedPrefs.preferredLocation ?? '',
      preferredLatitude:
        incomingPrefs.preferredLatitude ?? savedPrefs.preferredLatitude ?? null,
      preferredLongitude:
        incomingPrefs.preferredLongitude ?? savedPrefs.preferredLongitude ?? null,
      preferredRoomType:
        ['Any', 'AC', 'Non-AC'].includes(incomingPrefs.preferredRoomType)
          ? incomingPrefs.preferredRoomType
          : savedPrefs.preferredRoomType ?? 'Any',
      preferredFood:
        incomingPrefs.preferredFood !== undefined
          ? incomingPrefs.preferredFood
          : savedPrefs.preferredFood ?? null,
      preferredSharing: Array.isArray(incomingPrefs.preferredSharing)
        ? incomingPrefs.preferredSharing.map(String)
        : savedPrefs.preferredSharing ?? [],
      preferredAmenities: Array.isArray(incomingPrefs.preferredAmenities)
        ? incomingPrefs.preferredAmenities.map(String)
        : savedPrefs.preferredAmenities ?? [],
    };

    if (incomingPrefs.savePreferences && req.user) {
      await User.findByIdAndUpdate(
        req.user._id,
        {
          $set: {
            'preferences.budgetMin': Number(preferences.budgetMin) || 0,
            'preferences.budgetMax': Number(preferences.budgetMax) || 0,
            'preferences.preferredLocation': String(preferences.preferredLocation || ''),
            'preferences.preferredLatitude':
              preferences.preferredLatitude !== null && preferences.preferredLatitude !== undefined
                ? Number(preferences.preferredLatitude)
                : null,
            'preferences.preferredLongitude':
              preferences.preferredLongitude !== null && preferences.preferredLongitude !== undefined
                ? Number(preferences.preferredLongitude)
                : null,
            'preferences.preferredRoomType': preferences.preferredRoomType,
            'preferences.preferredFood':
              preferences.preferredFood === null || preferences.preferredFood === undefined
                ? null
                : Boolean(preferences.preferredFood),
            'preferences.preferredSharing': preferences.preferredSharing,
            'preferences.preferredAmenities': preferences.preferredAmenities,
          },
        },
        { runValidators: true }
      );
    }

    const filter = { status: 'published' };
    if (env.isProd) {
      filter.isDemo = false;
    }
    if (
      incomingPrefs.genderCategory &&
      ['Boys', 'Girls', 'Unisex'].includes(incomingPrefs.genderCategory)
    ) {
      filter.genderCategory = incomingPrefs.genderCategory;
    }

    const listings = await PgListing.find(filter).limit(500);

    const scored = listings
      .map((pg) => {
        const json = pg.toJSON();
        const smartMatch = calculateSmartMatch(json, preferences);
        return {
          ...json,
          smartMatch,
        };
      })
      .sort((a, b) => b.smartMatch.score - a.smartMatch.score);

    const parsedLimit = parseInt(incomingPrefs.limit || '20', 10);
    const limit = Math.min(50, Math.max(1, Number.isFinite(parsedLimit) ? parsedLimit : 20));

    return res.status(200).json({
      success: true,
      preferencesUsed: preferences,
      count: Math.min(scored.length, limit),
      recommendations: scored.slice(0, limit),
    });
  } catch (err) {
    return next(err);
  }
}

async function registerDeviceToken(req, res, next) {
  try {
    const { token, platform } = req.body || {};
    if (
      !token ||
      typeof token !== 'string' ||
      token.trim().length < 8 ||
      token.trim().length > 512
    ) {
      return next(new AppError('Valid device registration token is required', 400));
    }

    const record = await DeviceToken.findOneAndUpdate(
      { token: token.trim() },
      {
        $set: {
          userId: req.user._id,
          role: req.user.role,
          platform: ['android', 'ios', 'web'].includes(platform) ? platform : 'android',
          active: true,
          lastSeenAt: new Date(),
        },
      },
      { upsert: true, returnDocument: 'after' }
    );

    return res.status(200).json({
      success: true,
      message: 'Device registered for push notifications',
      device: record.toJSON(),
    });
  } catch (err) {
    return next(err);
  }
}

async function getNotifications(req, res, next) {
  try {
    const parsedLimit = parseInt(req.query.limit || '25', 10);
    const limit = Math.min(50, Math.max(1, Number.isFinite(parsedLimit) ? parsedLimit : 25));
    const notifications = await Notification.find({
      $or: [
        { recipientId: req.user._id },
        { recipientId: null, targetRole: { $in: [req.user.role, 'all'] } },
      ],
    })
      .sort({ createdAt: -1 })
      .limit(limit);

    return res.status(200).json({
      success: true,
      count: notifications.length,
      notifications: notifications.map((n) => n.toJSON()),
    });
  } catch (err) {
    return next(err);
  }
}

async function getTodayQuote(req, res) {
  const quote = getQuoteForDate(req.query.date);
  return res.status(200).json({
    success: true,
    quote,
  });
}

async function getDistricts(_req, res) {
  return res.status(200).json({
    success: true,
    state: 'Tamil Nadu',
    count: TAMIL_NADU_DISTRICTS.length,
    districts: TAMIL_NADU_DISTRICTS,
  });
}

async function searchLocations(req, res) {
  const q = typeof req.query.q === 'string' ? req.query.q.trim().slice(0, 120) : '';
  const district =
    typeof req.query.district === 'string' ? req.query.district.trim().slice(0, 80) : '';
  const results = searchTamilNaduLocations(q, district).map((loc) => ({
    ...loc,
    state: 'Tamil Nadu',
    source: 'dataset',
  }));
  return res.status(200).json({
    success: true,
    count: results.length,
    locations: results,
  });
}

async function reverseGeocodeLocation(req, res, next) {
  const lat = Number(req.query.lat);
  const lng = Number(req.query.lng);
  if (Number.isNaN(lat) || Number.isNaN(lng) || lat < -90 || lat > 90 || lng < -180 || lng > 180) {
    return next(new AppError('Valid lat and lng query parameters are required', 400));
  }

  const nearest = findNearestTamilNaduLocation(lat, lng, 60);
  if (nearest) {
    return res.status(200).json({
      success: true,
      location: {
        latitude: lat,
        longitude: lng,
        locality: nearest.name,
        city: nearest.city,
        district: nearest.district,
        state: 'Tamil Nadu',
        pincode: nearest.pincode,
        label:
          nearest.name.toLowerCase() === nearest.city.toLowerCase()
            ? `${nearest.city}, ${nearest.district}`
            : `${nearest.name}, ${nearest.city}`,
        distanceToCenterKm: nearest.distanceKm,
      },
    });
  }

  return res.status(200).json({
    success: true,
    location: {
      latitude: lat,
      longitude: lng,
      locality: '',
      city: '',
      district: '',
      state: '',
      pincode: '',
      label: `${lat.toFixed(4)}, ${lng.toFixed(4)}`,
      distanceToCenterKm: null,
    },
  });
}

async function deleteUploadedImage(req, res, next) {
  try {
    if (req.user && req.user.role !== 'owner') {
      return next(new AppError('Only PG Owner accounts can delete property images.', 403));
    }
    const rawId = req.body?.publicId || req.query?.publicId || '';
    const publicId = String(rawId).trim();
    if (!publicId) {
      return next(new AppError('Image publicId is required', 400));
    }

    const referencingListings = await PgListing.find({ 'photos.publicId': publicId }).select('ownerId');
    const ownedByOther = referencingListings.some(
      (pg) => pg.ownerId.toString() !== req.user._id.toString()
    );
    if (ownedByOther) {
      return next(
        new AppError('Forbidden: you cannot delete an image belonging to another owner.', 403)
      );
    }

    const result = await deleteUploadedAsset(publicId);
    if (referencingListings.length > 0) {
      await PgListing.updateMany(
        { ownerId: req.user._id, 'photos.publicId': publicId },
        { $pull: { photos: { publicId } } }
      );
    }

    return res.status(200).json({
      success: true,
      deletedPublicId: publicId,
      ...result,
    });
  } catch (err) {
    return next(err);
  }
}

async function getHealth(_req, res) {
  const db = getDbStatus();
  const firebase = getFirebaseStatus();
  const externalPlaces = getExternalProviderStatus();
  const emailRecovery = getEmailStatus();
  const cloudinaryConfigured = isCloudinaryConfigured();
  const statusCode = db.connected ? 200 : 503;
  return res.status(statusCode).json({
    success: db.connected,
    service: `${env.appName} API`,
    company: env.companyName,
    environment: env.nodeEnv,
    timestamp: new Date().toISOString(),
    uptimeSeconds: Math.round(process.uptime()),
    database: db,
    integrations: {
      cloudinaryConfigured,
      imageStorage: cloudinaryConfigured ? 'cloudinary' : 'local_ephemeral',
      persistentImageStorage: cloudinaryConfigured,
      firebase,
      externalPlaces,
      emailRecovery,
      demoSeedEnabled: env.enableDemoSeed,
    },
  });
}

module.exports = {
  uploadImages,
  deleteUploadedImage,
  getSmartMatchRecommendations,
  registerDeviceToken,
  getNotifications,
  getTodayQuote,
  getDistricts,
  searchLocations,
  reverseGeocodeLocation,
  getHealth,
};
