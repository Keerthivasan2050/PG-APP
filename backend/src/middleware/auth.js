const jwt = require('jsonwebtoken');
const env = require('../config/env');
const User = require('../models/User');
const { AppError } = require('../utils/errors');

function extractBearerToken(req) {
  const header = req.headers.authorization || '';
  if (header.startsWith('Bearer ')) {
    return header.slice(7).trim();
  }
  return null;
}

async function requireAuth(req, _res, next) {
  try {
    const token = extractBearerToken(req);
    if (!token) {
      return next(new AppError('Authentication required. Please sign in.', 401));
    }
    const decoded = jwt.verify(token, env.jwtSecret, { algorithms: ['HS256'] });
    const user = await User.findById(decoded.sub);
    if (!user) {
      return next(new AppError('Account no longer exists.', 401));
    }
    if (env.isProd && user.isDemo) {
      return next(new AppError('Demo account authentication is disabled in production.', 403));
    }
    if (decoded.role && decoded.role !== user.role) {
      return next(new AppError('Account role mismatch. Please sign in again.', 403));
    }
    const tokenVersion = Number(decoded.tv ?? 0);
    const currentVersion = Number(user.tokenVersion ?? 0);
    if (tokenVersion !== currentVersion) {
      return next(new AppError('Session invalidated due to password update. Please sign in again.', 401));
    }
    req.user = user;
    req.auth = decoded;
    return next();
  } catch (err) {
    return next(err);
  }
}

async function optionalAuth(req, _res, next) {
  try {
    const token = extractBearerToken(req);
    if (!token) {
      return next();
    }
    const decoded = jwt.verify(token, env.jwtSecret, { algorithms: ['HS256'] });
    const user = await User.findById(decoded.sub);
    if (
      user &&
      !(env.isProd && user.isDemo) &&
      (!decoded.role || decoded.role === user.role) &&
      Number(decoded.tv ?? 0) === Number(user.tokenVersion ?? 0)
    ) {
      req.user = user;
      req.auth = decoded;
    }
    return next();
  } catch (_err) {
    return next();
  }
}

function requireRole(...allowedRoles) {
  return (req, _res, next) => {
    if (!req.user) {
      return next(new AppError('Authentication required.', 401));
    }
    if (!allowedRoles.includes(req.user.role)) {
      return next(
        new AppError(
          `Access denied. This action requires ${allowedRoles.join(' or ')} role.`,
          403
        )
      );
    }
    return next();
  };
}

module.exports = {
  requireAuth,
  optionalAuth,
  requireRole,
};
