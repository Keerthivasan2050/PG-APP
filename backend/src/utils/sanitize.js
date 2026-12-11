const DANGEROUS_KEYS = new Set(['__proto__', 'constructor', 'prototype']);

function sanitizeValue(value) {
  if (Array.isArray(value)) {
    for (let i = 0; i < value.length; i += 1) {
      value[i] = sanitizeValue(value[i]);
    }
    return value;
  }
  if (value && typeof value === 'object') {
    for (const key of Object.keys(value)) {
      if (DANGEROUS_KEYS.has(key) || key.startsWith('$') || key.includes('.')) {
        delete value[key];
      } else {
        value[key] = sanitizeValue(value[key]);
      }
    }
    return value;
  }
  if (typeof value === 'string') {
    return value.replace(/\0/g, '').trim();
  }
  return value;
}

function sanitizeRequest(req, _res, next) {
  if (req.body && typeof req.body === 'object') {
    sanitizeValue(req.body);
  }
  if (req.params && typeof req.params === 'object') {
    sanitizeValue(req.params);
  }
  if (req.query && typeof req.query === 'object') {
    sanitizeValue(req.query);
  }
  next();
}

module.exports = {
  sanitizeValue,
  sanitizeRequest,
};
