const bcrypt = require('bcryptjs');
const crypto = require('crypto');
const jwt = require('jsonwebtoken');
const env = require('../config/env');
const User = require('../models/User');
const PgListing = require('../models/PgListing');
const DeviceToken = require('../models/DeviceToken');
const { AppError } = require('../utils/errors');
const { notifyUsersOfNewPg } = require('../services/notificationService');
const {
  isEmailConfigured,
  sendPasswordRecoveryEmail,
} = require('../services/emailService');
const {
  findNearestTamilNaduLocation,
  normalizeDistrictName,
} = require('../data/tamilNaduLocations');

function isAllowedPhotoUrl(url) {
  if (typeof url !== 'string') return false;
  const trimmed = url.trim();
  if (!trimmed || trimmed.length > 2048) return false;
  if (trimmed.startsWith('/uploads/')) return true;
  try {
    const parsed = new URL(trimmed);
    return parsed.protocol === 'https:' || parsed.protocol === 'http:';
  } catch (_err) {
    return false;
  }
}

function normalizePhotosInput(photos) {
  if (!Array.isArray(photos)) return [];
  const maxPhotos = Math.max(env.maxImagesPerUpload, 12);
  return photos
    .filter((p) => p && (typeof p === 'string' || (typeof p === 'object' && typeof p.url === 'string')))
    .map((p, idx) => {
      if (typeof p === 'string') {
        const cleanUrl = p.trim();
        return isAllowedPhotoUrl(cleanUrl) ? { url: cleanUrl, order: idx } : null;
      }
      const cleanUrl = String(p.url || '').trim();
      if (!isAllowedPhotoUrl(cleanUrl)) return null;
      return {
        url: cleanUrl,
        thumbnailUrl:
          typeof p.thumbnailUrl === 'string' && isAllowedPhotoUrl(p.thumbnailUrl)
            ? p.thumbnailUrl.trim()
            : '',
        publicId: typeof p.publicId === 'string' ? p.publicId.trim().slice(0, 200) : '',
        caption: typeof p.caption === 'string' ? p.caption.trim().slice(0, 200) : '',
        order: typeof p.order === 'number' && Number.isFinite(p.order) ? p.order : idx,
      };
    })
    .filter(Boolean)
    .slice(0, maxPhotos);
}

function signToken(user) {
  return jwt.sign(
    {
      sub: user._id.toString(),
      role: user.role,
      email: user.email,
      tv: user.tokenVersion || 0,
    },
    env.jwtSecret,
    { expiresIn: env.jwtExpiresIn, algorithm: 'HS256' }
  );
}

function isUserUnder18(dateOfBirth) {
  if (!dateOfBirth) return false;
  const dob = new Date(dateOfBirth);
  if (Number.isNaN(dob.getTime())) return false;
  const now = new Date();
  const cutoff18 = new Date(now.getFullYear() - 18, now.getMonth(), now.getDate());
  return dob > cutoff18;
}

function hashRecoveryOtp(userId, email, otp) {
  return crypto
    .createHmac('sha256', `${env.jwtSecret}:pg-app-recovery`)
    .update(`${userId}:${email}:${otp}`)
    .digest('hex');
}

function constantTimeHexEquals(a, b) {
  if (typeof a !== 'string' || typeof b !== 'string' || a.length !== b.length) {
    return false;
  }
  return crypto.timingSafeEqual(Buffer.from(a, 'utf8'), Buffer.from(b, 'utf8'));
}

function normalizeRoomTypes(roomTypeInput, roomTypesInput) {
  if (Array.isArray(roomTypesInput) && roomTypesInput.length > 0) {
    return [...new Set(roomTypesInput.filter((r) => ['AC', 'Non-AC'].includes(r)))];
  }
  if (roomTypeInput === 'Both') return ['AC', 'Non-AC'];
  if (roomTypeInput === 'AC' || roomTypeInput === 'Non-AC') return [roomTypeInput];
  return ['Non-AC'];
}

function normalizeAmenities(input) {
  if (!input || typeof input !== 'object') return {};
  if (Array.isArray(input)) {
    const lower = input.map((i) => String(i).toLowerCase());
    return {
      wifi: lower.some((s) => s.includes('wi-fi') || s.includes('wifi')),
      washingMachine: lower.some((s) => s.includes('washing')),
      parking: lower.some((s) => s.includes('parking')),
      powerBackup: lower.some((s) => s.includes('power')),
      cctv: lower.some((s) => s.includes('cctv')),
      housekeeping: lower.some((s) => s.includes('housekeeping')),
      waterPurifier: lower.some((s) => s.includes('water') || s.includes('ro')),
      attachedBathroom: lower.some((s) => s.includes('attached')),
      gym: lower.some((s) => s.includes('gym')),
      studyRoom: lower.some((s) => s.includes('study')),
      others: input.filter(
        (item) =>
          ![
            'wi-fi',
            'wifi',
            'washing machine',
            'parking',
            'power backup',
            'cctv',
            'housekeeping',
            'ro water',
            'water purifier',
            'attached bath',
            'attached bathroom',
            'gym',
            'study room',
          ].includes(String(item).toLowerCase())
      ),
    };
  }
  return {
    wifi: Boolean(input.wifi),
    washingMachine: Boolean(input.washingMachine),
    parking: Boolean(input.parking),
    powerBackup: Boolean(input.powerBackup),
    cctv: Boolean(input.cctv),
    housekeeping: Boolean(input.housekeeping),
    waterPurifier: Boolean(input.waterPurifier),
    attachedBathroom: Boolean(input.attachedBathroom),
    gym: Boolean(input.gym),
    studyRoom: Boolean(input.studyRoom),
    others: Array.isArray(input.others) ? input.others.map(String) : [],
  };
}

function normalizeEmailValue(email) {
  return String(email || '').trim().toLowerCase();
}

function extractLocality(pgAddress, explicitLocality) {
  if (explicitLocality && explicitLocality.trim()) return explicitLocality.trim();
  const parts = String(pgAddress || '')
    .split(',')
    .map((s) => s.trim())
    .filter(Boolean);
  if (parts.length >= 2) {
    return parts[parts.length - 2];
  }
  return parts[0] || '';
}

async function registerUser(req, res, next) {
  try {
    const {
      name,
      dateOfBirth,
      email,
      password,
      address,
      phone,
      gender,
      occupation,
      educationDetails,
      employmentDetails,
    } = req.body;

    const normalizedEmail = normalizeEmailValue(email);
    const existing = await User.findOne({ email: normalizedEmail });
    if (existing) {
      return next(new AppError('An account with this email already exists', 409));
    }

    const passwordHash = await bcrypt.hash(password, 12);

    const dob = new Date(dateOfBirth);
    const isMinor = isUserUnder18(dob);
    const user = await User.create({
      role: 'user',
      name: String(name || '').trim(),
      dateOfBirth: dob,
      email: normalizedEmail,
      passwordHash,
      address,
      phone,
      gender,
      occupation,
      privacySettings: {
        showContactOnEnquiry: false,
        allowLocationPersonalisation: !isMinor,
      },
      educationDetails:
        occupation === 'Studying'
          ? {
              institution: educationDetails?.institution || '',
              course: educationDetails?.course || '',
              yearOfStudy: educationDetails?.yearOfStudy || '',
            }
          : {},
      employmentDetails:
        occupation === 'Employee'
          ? {
              companyName: employmentDetails?.companyName || '',
              yearsOfExperience: Number(employmentDetails?.yearsOfExperience || 0),
            }
          : {},
    });

    const token = signToken(user);

    return res.status(201).json({
      success: true,
      message: 'User account created successfully',
      token,
      user: user.toJSON(),
    });
  } catch (err) {
    return next(err);
  }
}

async function registerOwner(req, res, next) {
  let createdOwner = null;
  try {
    const {
      ownerName,
      pgName,
      contactNumber,
      email,
      password,
      pgAddress,
      line1,
      streetAddress,
      locality,
      city,
      district,
      state,
      pincode,
      latitude,
      longitude,
      minRent,
      maxRent,
      genderCategory,
      sharingTypes,
      roomType,
      roomTypes,
      foodAvailable,
      foodDetails,
      amenities,
      otherAmenities,
      photos,
      description,
    } = req.body;

    const normalizedEmail = normalizeEmailValue(email);
    const existing = await User.findOne({ email: normalizedEmail });
    if (existing) {
      return next(new AppError('An account with this email already exists', 409));
    }

    const latNum = Number(latitude);
    const lngNum = Number(longitude);
    const nearestTn =
      !Number.isNaN(latNum) && !Number.isNaN(lngNum)
        ? findNearestTamilNaduLocation(latNum, lngNum, 60)
        : null;

    const resolvedLocality = extractLocality(pgAddress, locality) || nearestTn?.name || '';
    const resolvedCity = (city && city.trim()) || nearestTn?.city || resolvedLocality;
    const resolvedDistrict =
      normalizeDistrictName(district) ||
      (district && district.trim()) ||
      nearestTn?.district ||
      '';
    const resolvedLine1 = (line1 || streetAddress || '').trim();
    const resolvedPincode = (pincode || '').trim();
    const resolvedState = (state && state.trim()) || 'Tamil Nadu';
    const resolvedFullAddress =
      (pgAddress && pgAddress.trim()) ||
      [resolvedLine1, resolvedLocality, resolvedCity, resolvedDistrict, resolvedState, resolvedPincode]
        .filter(Boolean)
        .join(', ');

    if (!resolvedFullAddress || resolvedFullAddress.length < 3 || !resolvedLocality) {
      return next(new AppError('PG locality and street/full address are required', 400));
    }

    const passwordHash = await bcrypt.hash(password, 12);
    createdOwner = await User.create({
      role: 'owner',
      name: (ownerName && ownerName.trim()) || `${pgName.trim()} Management`,
      email: normalizedEmail,
      passwordHash,
      phone: contactNumber,
      address: resolvedFullAddress,
    });

    const parsedAmenities = normalizeAmenities(amenities);
    if (Array.isArray(otherAmenities) && otherAmenities.length > 0) {
      parsedAmenities.others = [
        ...(parsedAmenities.others || []),
        ...otherAmenities.map(String),
      ];
    }

    const normalizedPhotos = normalizePhotosInput(photos);

    const pg = await PgListing.create({
      ownerId: createdOwner._id,
      pgName,
      description:
        description ||
        `${pgName} offers comfortable ${genderCategory.toLowerCase()} accommodation in ${resolvedLocality}${resolvedDistrict ? `, ${resolvedDistrict}` : ''}.`,
      businessContact: {
        phone: contactNumber,
        email: normalizedEmail,
      },
      address: {
        line1: resolvedLine1,
        locality: resolvedLocality,
        city: resolvedCity,
        district: resolvedDistrict,
        state: resolvedState,
        pincode: resolvedPincode,
        fullAddress: resolvedFullAddress,
      },
      location: {
        type: 'Point',
        coordinates: [lngNum, latNum],
      },
      minRent: Number(minRent),
      maxRent: Number(maxRent),
      genderCategory,
      sharingTypes,
      roomTypes: normalizeRoomTypes(roomType, roomTypes),
      foodAvailable: Boolean(foodAvailable),
      foodDetails: foodDetails || (foodAvailable ? 'Daily fresh meals included' : 'Self-catering'),
      amenities: parsedAmenities,
      photos: normalizedPhotos,
      status: 'published',
      isDemo: false,
      listingSource: 'owner',
    });

    notifyUsersOfNewPg(pg).catch((err) => {
      console.error('[Notify New PG Error]', err.message);
    });

    const token = signToken(createdOwner);

    return res.status(201).json({
      success: true,
      message: 'PG Owner account and listing created successfully',
      token,
      user: createdOwner.toJSON(),
      pg: pg.toJSON(),
    });
  } catch (err) {
    if (createdOwner) {
      await User.findByIdAndDelete(createdOwner._id).catch(() => {});
    }
    return next(err);
  }
}

async function login(req, res, next) {
  try {
    const { email, password, role } = req.body;

    const normalizedEmail = normalizeEmailValue(email);
    const user = await User.findOne({ email: normalizedEmail }).select('+passwordHash');
    if (!user) {
      return next(new AppError('Invalid email or password', 401));
    }

    if (env.isProd && user.isDemo) {
      return next(
        new AppError('Demo account authentication is disabled in production.', 403)
      );
    }

    if (!user.passwordHash) {
      return next(
        new AppError(
          'Password is not yet set for this legacy account. Tap Forgot Password? to verify your email and set a password.',
          401,
          undefined,
          { code: 'PASSWORD_SETUP_REQUIRED' }
        )
      );
    }

    const isMatch = await bcrypt.compare(password, user.passwordHash);
    if (!isMatch) {
      return next(new AppError('Invalid email or password', 401));
    }

    if (role && user.role !== role) {
      const actualLabel = user.role === 'owner' ? 'PG Owner' : 'User';
      return next(
        new AppError(
          `Role mismatch: this account is registered as a ${actualLabel}. Please select ${actualLabel}.`,
          403
        )
      );
    }

    const requiresOwnerSetup =
      user.role === 'owner' && !(await PgListing.exists({ ownerId: user._id }));
    const token = signToken(user);

    return res.status(200).json({
      success: true,
      message: 'Signed in successfully',
      token,
      user: user.toJSON(),
      requiresOwnerSetup,
    });
  } catch (err) {
    return next(err);
  }
}

async function forgotPassword(req, res, next) {
  try {
    if (!isEmailConfigured()) {
      return next(
        new AppError(
          'Password recovery email service is not configured on this server. Configure SMTP credentials to enable email verification codes.',
          503,
          undefined,
          { code: 'RECOVERY_EMAIL_UNCONFIGURED' }
        )
      );
    }

    const normalizedEmail = normalizeEmailValue(req.body.email);
    const ttlMinutes = env.email.recoveryTtlMinutes;
    const cooldownSeconds = env.email.recoveryCooldownSeconds;
    const genericResponse = {
      success: true,
      cooldownSeconds,
      expiresInMinutes: ttlMinutes,
      message:
        'If an account is registered with that email address, a 6-digit verification code has been sent.',
    };

    const user = await User.findOne({ email: normalizedEmail }).select(
      '+passwordHash +passwordRecovery.otpHash +passwordRecovery.expiresAt +passwordRecovery.attempts +passwordRecovery.lastRequestedAt'
    );

    if (!user || (env.isProd && user.isDemo)) {
      // Normalized dummy digest keeps timing comparable when account is absent
      hashRecoveryOtp('000000000000000000000000', normalizedEmail, '000000');
      return res.status(200).json(genericResponse);
    }

    const now = Date.now();
    const lastReq = user.passwordRecovery?.lastRequestedAt
      ? new Date(user.passwordRecovery.lastRequestedAt).getTime()
      : 0;
    if (lastReq && now - lastReq < cooldownSeconds * 1000) {
      return res.status(200).json(genericResponse);
    }

    const otp = String(crypto.randomInt(100000, 1000000));
    const otpHash = hashRecoveryOtp(user._id.toString(), normalizedEmail, otp);
    const expiresAt = new Date(now + ttlMinutes * 60 * 1000);
    const isLegacySetup = !user.passwordHash;

    const prevRecovery = {
      otpHash: user.passwordRecovery?.otpHash || null,
      expiresAt: user.passwordRecovery?.expiresAt || null,
      attempts: user.passwordRecovery?.attempts || 0,
      lastRequestedAt: user.passwordRecovery?.lastRequestedAt || null,
    };

    await User.updateOne(
      { _id: user._id },
      {
        $set: {
          'passwordRecovery.otpHash': otpHash,
          'passwordRecovery.expiresAt': expiresAt,
          'passwordRecovery.attempts': 0,
          'passwordRecovery.lastRequestedAt': new Date(now),
        },
      }
    );

    try {
      await sendPasswordRecoveryEmail({
        to: normalizedEmail,
        name: user.name,
        role: user.role,
        otp,
        expiresInMinutes: ttlMinutes,
        isLegacySetup,
      });
    } catch (mailErr) {
      await User.updateOne(
        { _id: user._id },
        {
          $set: {
            'passwordRecovery.otpHash': prevRecovery.otpHash,
            'passwordRecovery.expiresAt': prevRecovery.expiresAt,
            'passwordRecovery.attempts': prevRecovery.attempts,
            'passwordRecovery.lastRequestedAt': prevRecovery.lastRequestedAt,
          },
        }
      ).catch(() => {});
      return next(
        mailErr.statusCode
          ? mailErr
          : new AppError('Unable to deliver recovery email right now. Please try again later.', 503)
      );
    }

    return res.status(200).json(genericResponse);
  } catch (err) {
    return next(err);
  }
}

async function verifyRecoveryOtpRecord(normalizedEmail, code) {
  const user = await User.findOne({ email: normalizedEmail }).select(
    '+passwordHash +passwordRecovery.otpHash +passwordRecovery.expiresAt +passwordRecovery.attempts'
  );
  if (!user || (env.isProd && user.isDemo)) {
    throw new AppError('Invalid or expired verification code', 400);
  }

  const recovery = user.passwordRecovery || {};
  const now = Date.now();
  const expiresMs = recovery.expiresAt ? new Date(recovery.expiresAt).getTime() : 0;
  if (
    !recovery.otpHash ||
    !expiresMs ||
    expiresMs <= now ||
    (recovery.attempts || 0) >= env.email.recoveryMaxAttempts
  ) {
    throw new AppError('Invalid or expired verification code', 400);
  }

  const candidateHash = hashRecoveryOtp(user._id.toString(), normalizedEmail, String(code || '').trim());
  const matches = constantTimeHexEquals(recovery.otpHash, candidateHash);
  if (!matches) {
    const nextAttempts = (recovery.attempts || 0) + 1;
    const exhausted = nextAttempts >= env.email.recoveryMaxAttempts;
    await User.updateOne(
      { _id: user._id },
      {
        $set: {
          'passwordRecovery.attempts': nextAttempts,
          ...(exhausted
            ? {
                'passwordRecovery.otpHash': null,
                'passwordRecovery.expiresAt': null,
              }
            : {}),
        },
      }
    );
    throw new AppError(
      exhausted
        ? 'Too many incorrect attempts. Request a new verification code.'
        : 'Invalid or expired verification code',
      400
    );
  }

  return user;
}

async function verifyRecoveryCode(req, res, next) {
  try {
    const normalizedEmail = normalizeEmailValue(req.body.email);
    const { code } = req.body;
    await verifyRecoveryOtpRecord(normalizedEmail, code);
    return res.status(200).json({
      success: true,
      message: 'Verification code confirmed. Enter a new password to complete recovery.',
    });
  } catch (err) {
    return next(err);
  }
}

async function resetPassword(req, res, next) {
  try {
    const normalizedEmail = normalizeEmailValue(req.body.email);
    const { code, newPassword } = req.body;
    const user = await verifyRecoveryOtpRecord(normalizedEmail, code);
    const wasLegacyPasswordless = !user.passwordHash;
    const nextHash = await bcrypt.hash(newPassword, 12);

    await User.updateOne(
      { _id: user._id },
      {
        $set: {
          passwordHash: nextHash,
          passwordChangedAt: new Date(),
          'passwordRecovery.otpHash': null,
          'passwordRecovery.expiresAt': null,
          'passwordRecovery.attempts': 0,
        },
        $inc: { tokenVersion: 1 },
      }
    );

    return res.status(200).json({
      success: true,
      accountRecovered: wasLegacyPasswordless,
      message: wasLegacyPasswordless
        ? 'Password configured for your existing account. Please sign in with your email and new password.'
        : 'Password reset successfully. Please sign in with your new password.',
    });
  } catch (err) {
    return next(err);
  }
}

async function getMe(req, res) {
  const requiresOwnerSetup =
    req.user.role === 'owner' && !(await PgListing.exists({ ownerId: req.user._id }));
  return res.status(200).json({
    success: true,
    user: req.user.toJSON(),
    requiresOwnerSetup,
  });
}

async function logout(req, res, next) {
  try {
    const { deviceToken } = req.body || {};
    if (deviceToken && req.user) {
      await DeviceToken.updateOne(
        { token: deviceToken, userId: req.user._id },
        { $set: { active: false } }
      );
    }
    return res.status(200).json({
      success: true,
      message: 'Logged out successfully',
    });
  } catch (err) {
    return next(err);
  }
}

module.exports = {
  registerUser,
  registerOwner,
  login,
  forgotPassword,
  verifyRecoveryCode,
  resetPassword,
  getMe,
  logout,
  normalizeRoomTypes,
  normalizeAmenities,
  normalizePhotosInput,
};
