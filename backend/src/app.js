const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const morgan = require('morgan');
const rateLimit = require('express-rate-limit');
const env = require('./config/env');
const { sanitizeRequest } = require('./utils/sanitize');
const { AppError, notFoundHandler, errorHandler } = require('./utils/errors');
const { uploadDir } = require('./middleware/upload');

const authRoutes = require('./routes/authRoutes');
const userRoutes = require('./routes/userRoutes');
const ownerRoutes = require('./routes/ownerRoutes');
const pgRoutes = require('./routes/pgRoutes');
const favouriteRoutes = require('./routes/favouriteRoutes');
const otherRoutes = require('./routes/otherRoutes');

function createApp() {
  const app = express();

  app.disable('x-powered-by');
  app.set('trust proxy', 1);

  app.use(
    helmet({
      crossOriginResourcePolicy: { policy: 'cross-origin' },
      hsts: env.isProd
        ? { maxAge: 31536000, includeSubDomains: true }
        : false,
    })
  );

  const allowedOrigins =
    env.corsOrigin === '*'
      ? []
      : env.corsOrigin
          .split(',')
          .map((s) => s.trim())
          .filter(Boolean);

  app.use(
    cors({
      origin:
        env.corsOrigin === '*'
          ? '*'
          : (origin, callback) => {
              if (!origin || allowedOrigins.includes(origin)) {
                return callback(null, true);
              }
              return callback(new AppError('Origin not allowed by CORS policy', 403));
            },
      credentials: env.corsOrigin !== '*',
    })
  );

  if (env.nodeEnv !== 'test') {
    app.use(morgan(env.isProd ? 'short' : 'dev'));
  }

  app.use(
    rateLimit({
      windowMs: env.rateLimitWindowMs,
      max: env.nodeEnv === 'test' ? 5000 : env.rateLimitMax,
      standardHeaders: true,
      legacyHeaders: false,
      skip: (req) => req.path === '/api/health',
      message: {
        success: false,
        message: 'Too many requests from this IP. Please slow down.',
      },
    })
  );

  app.use(express.json({ limit: '2mb' }));
  app.use(express.urlencoded({ extended: true, limit: '2mb' }));
  app.use(sanitizeRequest);

  app.use('/uploads', express.static(uploadDir, { dotfiles: 'ignore', index: false }));

  app.get('/', (_req, res) => {
    res.json({
      success: true,
      name: env.appName,
      company: env.companyName,
      health: '/api/health',
    });
  });

  app.use('/api/auth', authRoutes);
  app.use('/api/users', userRoutes);
  app.use('/api/owners', ownerRoutes);
  app.use('/api/pgs', pgRoutes);
  app.use('/api/favourites', favouriteRoutes);
  app.use('/api', otherRoutes);

  app.use(notFoundHandler);
  app.use(errorHandler);

  return app;
}

module.exports = createApp;
