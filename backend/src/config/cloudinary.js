const { v2: cloudinary } = require('cloudinary');
const env = require('./env');

let configured = false;

if (
  env.cloudinary.cloudName &&
  env.cloudinary.apiKey &&
  env.cloudinary.apiSecret
) {
  cloudinary.config({
    cloud_name: env.cloudinary.cloudName,
    api_key: env.cloudinary.apiKey,
    api_secret: env.cloudinary.apiSecret,
    secure: true,
  });
  configured = true;
}

function isCloudinaryConfigured() {
  return configured;
}

module.exports = {
  cloudinary,
  isCloudinaryConfigured,
};
