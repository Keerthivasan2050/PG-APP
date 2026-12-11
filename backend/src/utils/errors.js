const env = require('../config/env');

class AppError extends Error {
  constructor(message, statusCode = 500, errors = undefined, extras = undefined) {
    super(message);
    this.statusCode = statusCode;
    this.errors = errors;
    this.extras = extras;
    this.isOperational = true;
    Error.captureStackTrace(this, this.constructor);
  }
}

function notFoundHandler(req, res) {
  res.status(404).json({
    success: false,
    message: `Route not found: ${req.method} ${req.originalUrl}`,
  });
}

function errorHandler(err, _req, res, _next) {
  let statusCode = err.statusCode || 500;
  let message = err.message || 'Internal server error';
  let errors = err.errors;

  if (err.type === 'entity.parse.failed') {
    statusCode = 400;
    message = 'Invalid JSON payload';
  } else if (err.name === 'ValidationError') {
    statusCode = 400;
    message = 'Validation failed';
    errors = Object.values(err.errors).map((e) => ({
      field: e.path,
      message: e.message,
    }));
  } else if (err.name === 'CastError') {
    statusCode = 400;
    message = `Invalid ${err.path}: ${err.value}`;
  } else if (err.code === 11000) {
    statusCode = 409;
    const dupField = Object.keys(err.keyPattern || {})[0] || 'record';
    message = `${dupField} already exists`;
  } else if (err.name === 'MulterError') {
    statusCode = 400;
    if (err.code === 'LIMIT_FILE_SIZE') {
      message = `File size exceeds maximum limit of ${env.maxImageSizeMb}MB`;
    } else if (err.code === 'LIMIT_FILE_COUNT') {
      message = `Maximum ${env.maxImagesPerUpload} images allowed per upload`;
    } else {
      message = err.message;
    }
  } else if (err.name === 'JsonWebTokenError' || err.name === 'TokenExpiredError') {
    statusCode = 401;
    message =
      err.name === 'TokenExpiredError'
        ? 'Session expired. Please sign in again.'
        : 'Invalid authentication token.';
  }

  if (statusCode >= 500 && !err.isOperational) {
    if (env.nodeEnv !== 'test') {
      console.error('[Unhandled Server Error]', err.message);
    }
    if (env.isProd) {
      message = 'Internal server error';
      errors = undefined;
    }
  }

  const payload = {
    success: false,
    message,
    ...(err.extras && typeof err.extras === 'object' ? err.extras : {}),
  };
  if (errors) {
    payload.errors = errors;
  }
  if (!env.isProd && statusCode >= 500 && err.stack) {
    payload.debug = err.message;
  }

  res.status(statusCode).json(payload);
}

module.exports = {
  AppError,
  notFoundHandler,
  errorHandler,
};
