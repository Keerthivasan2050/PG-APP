const path = require('path');
const dotenv = require('dotenv');

dotenv.config({ path: path.resolve(process.cwd(), '.env') });

const nodeEnv = process.env.NODE_ENV || 'development';
const isProd = nodeEnv === 'production';
const isTest = nodeEnv === 'test';

const WEAK_SECRET_PATTERNS = [
  /replace-with/i,
  /change-in-production/i,
  /your-secret/i,
  /dev-jwt-secret/i,
  /pg-finder-dev/i,
  /pg-app-dev/i,
];

function parsePositiveInt(value, fallback) {
  const parsed = parseInt(String(value || ''), 10);
  return Number.isFinite(parsed) && parsed > 0 ? parsed : fallback;
}

function validateProductionConfig(config) {
  const secret = String(config.jwtSecret || '').trim();
  if (!secret || secret.length < 32) {
    throw new Error('JWT_SECRET must be defined and at least 32 characters in production.');
  }
  if (WEAK_SECRET_PATTERNS.some((pattern) => pattern.test(secret))) {
    throw new Error('JWT_SECRET cannot use a placeholder or development fallback in production.');
  }

  const uri = String(config.mongodbUri || '').trim();
  if (!uri) {
    throw new Error('MONGODB_URI must be defined in production.');
  }
  if (!/^mongodb(\+srv)?:\/\//i.test(uri)) {
    throw new Error('MONGODB_URI must be a valid mongodb:// or mongodb+srv:// connection string.');
  }
  if (/<username>|<password>|<cluster>/i.test(uri)) {
    throw new Error('MONGODB_URI cannot contain placeholder values in production.');
  }
}

const env = {
  nodeEnv,
  isProd,
  port: parsePositiveInt(process.env.PORT, 5050),
  host: isProd ? '0.0.0.0' : (process.env.HOST || '0.0.0.0'),
  appName: process.env.APP_NAME || 'PG App',
  companyName: process.env.COMPANY_NAME || 'Plant Green Inertia Private Limited (PGI)',
  publicBaseUrl: (process.env.PUBLIC_BASE_URL || '').trim().replace(/\/$/, ''),
  mongodbUri: isProd
    ? (process.env.MONGODB_URI || '').trim()
    : (process.env.MONGODB_URI || 'mongodb://127.0.0.1:27017/pg_finder').trim(),
  jwtSecret: isProd
    ? (process.env.JWT_SECRET || '').trim()
    : (process.env.JWT_SECRET || 'pg-app-dev-jwt-secret-local-only').trim(),
  jwtExpiresIn: process.env.JWT_EXPIRES_IN || '7d',
  corsOrigin: process.env.CORS_ORIGIN || '*',
  rateLimitWindowMs: parsePositiveInt(process.env.RATE_LIMIT_WINDOW_MS, 900000),
  rateLimitMax: parsePositiveInt(process.env.RATE_LIMIT_MAX, 300),
  authRateLimitMax: parsePositiveInt(process.env.AUTH_RATE_LIMIT_MAX, 30),
  uploadRateLimitMax: parsePositiveInt(process.env.UPLOAD_RATE_LIMIT_MAX, 20),
  cloudinary: {
    cloudName: (process.env.CLOUDINARY_CLOUD_NAME || '').trim(),
    apiKey: (process.env.CLOUDINARY_API_KEY || '').trim(),
    apiSecret: (process.env.CLOUDINARY_API_SECRET || '').trim(),
  },
  firebase: {
    serviceAccountPath: (process.env.FIREBASE_SERVICE_ACCOUNT_PATH || '').trim(),
    projectId: (process.env.FIREBASE_PROJECT_ID || '').trim(),
    clientEmail: (process.env.FIREBASE_CLIENT_EMAIL || '').trim(),
    privateKey: process.env.FIREBASE_PRIVATE_KEY
      ? process.env.FIREBASE_PRIVATE_KEY.replace(/\\n/g, '\n')
      : '',
  },
  maxImageSizeMb: parsePositiveInt(process.env.MAX_IMAGE_SIZE_MB, 5),
  maxImagesPerUpload: parsePositiveInt(process.env.MAX_IMAGES_PER_UPLOAD, 8),
  enableDemoSeed: !isProd && process.env.ENABLE_DEMO_SEED !== 'false',
  externalPlaces: {
    enabled:
      process.env.ENABLE_EXTERNAL_PLACES !== undefined
        ? process.env.ENABLE_EXTERNAL_PLACES === 'true'
        : !isTest,
    provider: process.env.EXTERNAL_PLACES_PROVIDER || 'osm_overpass',
    googlePlacesApiKey: (process.env.GOOGLE_PLACES_API_KEY || '').trim(),
  },
  email: {
    host: (process.env.SMTP_HOST || '').trim(),
    port: parsePositiveInt(process.env.SMTP_PORT, 587),
    secure: process.env.SMTP_SECURE === 'true',
    user: (process.env.SMTP_USER || '').trim(),
    pass: (process.env.SMTP_PASS || '').trim(),
    from: (process.env.SMTP_FROM || process.env.SMTP_USER || '').trim(),
    recoveryTtlMinutes: parsePositiveInt(process.env.PASSWORD_RECOVERY_TTL_MINUTES, 10),
    recoveryMaxAttempts: 5,
    recoveryCooldownSeconds: 60,
  },
};

if (isProd) {
  validateProductionConfig(env);
}

module.exports = env;
module.exports.validateProductionConfig = validateProductionConfig;
