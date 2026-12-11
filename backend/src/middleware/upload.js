const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const multer = require('multer');
const env = require('../config/env');
const { cloudinary, isCloudinaryConfigured } = require('../config/cloudinary');
const { AppError } = require('../utils/errors');

const ALLOWED_MIME_TYPES = new Set([
  'image/jpeg',
  'image/jpg',
  'image/png',
  'image/webp',
]);

const uploadDir = path.resolve(process.cwd(), 'uploads');

function hasValidImageSignature(buffer, mimetype) {
  if (!Buffer.isBuffer(buffer) || buffer.length < 12) {
    return false;
  }
  const mime = String(mimetype || '').toLowerCase();
  if (mime === 'image/jpeg' || mime === 'image/jpg') {
    return buffer[0] === 0xff && buffer[1] === 0xd8 && buffer[2] === 0xff;
  }
  if (mime === 'image/png') {
    return (
      buffer[0] === 0x89 &&
      buffer[1] === 0x50 &&
      buffer[2] === 0x4e &&
      buffer[3] === 0x47 &&
      buffer[4] === 0x0d &&
      buffer[5] === 0x0a &&
      buffer[6] === 0x1a &&
      buffer[7] === 0x0a
    );
  }
  if (mime === 'image/webp') {
    return (
      buffer.subarray(0, 4).toString('ascii') === 'RIFF' &&
      buffer.subarray(8, 12).toString('ascii') === 'WEBP'
    );
  }
  return false;
}

const upload = multer({
  storage: multer.memoryStorage(),
  limits: {
    fileSize: env.maxImageSizeMb * 1024 * 1024,
    files: env.maxImagesPerUpload,
  },
  fileFilter(_req, file, cb) {
    if (!ALLOWED_MIME_TYPES.has(String(file.mimetype || '').toLowerCase())) {
      return cb(
        new AppError(
          'Unsupported image format. Only JPEG, PNG, and WebP images are allowed.',
          400
        )
      );
    }
    return cb(null, true);
  },
});

function uploadBufferToCloudinary(buffer, originalName) {
  const safeName = path.basename(String(originalName || '')).slice(0, 120);
  return new Promise((resolve, reject) => {
    const stream = cloudinary.uploader.upload_stream(
      {
        folder: 'pg_app/listings',
        resource_type: 'image',
        public_id: `${Date.now()}-${crypto.randomBytes(6).toString('hex')}`,
        image_metadata: false,
        transformation: [{ width: 1440, crop: 'limit', quality: 'auto', fetch_format: 'auto' }],
      },
      (error, result) => {
        if (error) return reject(error);
        const thumbnailUrl = cloudinary.url(result.public_id, {
          secure: true,
          transformation: [
            { width: 480, height: 320, crop: 'fill', quality: 'auto', fetch_format: 'auto' },
          ],
        });
        return resolve({
          url: result.secure_url,
          thumbnailUrl,
          publicId: result.public_id,
          caption: safeName,
        });
      }
    );
    stream.end(buffer);
  });
}

async function persistUploadedFiles(files, baseUrl) {
  if (!files || files.length === 0) {
    return [];
  }

  for (const file of files) {
    if (!hasValidImageSignature(file.buffer, file.mimetype)) {
      throw new AppError(
        'Invalid image file content. Only valid JPEG, PNG, and WebP images are allowed.',
        400
      );
    }
  }

  if (isCloudinaryConfigured()) {
    const results = await Promise.all(
      files.map((file, idx) =>
        uploadBufferToCloudinary(file.buffer, file.originalname).then((res) => ({
          ...res,
          order: idx,
        }))
      )
    );
    return results;
  }

  if (!fs.existsSync(uploadDir)) {
    fs.mkdirSync(uploadDir, { recursive: true });
  }

  return files.map((file, idx) => {
    const ext =
      file.mimetype === 'image/png'
        ? '.png'
        : file.mimetype === 'image/webp'
        ? '.webp'
        : '.jpg';
    const filename = `${Date.now()}-${crypto.randomBytes(6).toString('hex')}${ext}`;
    const dest = path.join(uploadDir, filename);
    fs.writeFileSync(dest, file.buffer);
    const cleanBase = (baseUrl || '').replace(/\/$/, '');
    const safeName = path.basename(String(file.originalname || '')).slice(0, 120);
    return {
      url: `${cleanBase}/uploads/${filename}`,
      thumbnailUrl: `${cleanBase}/uploads/${filename}`,
      publicId: `local/${filename}`,
      caption: safeName,
      order: idx,
    };
  });
}

async function deleteUploadedAsset(publicId) {
  const cleanId = String(publicId || '').trim();
  if (!cleanId || cleanId.includes('..')) {
    throw new AppError('Invalid image publicId', 400);
  }
  if (cleanId.startsWith('local/')) {
    const filename = path.basename(cleanId.slice('local/'.length));
    if (!filename || filename !== cleanId.slice('local/'.length)) {
      throw new AppError('Invalid local image identifier', 400);
    }
    const targetPath = path.join(uploadDir, filename);
    if (targetPath.startsWith(uploadDir + path.sep) && fs.existsSync(targetPath)) {
      await fs.promises.unlink(targetPath);
      return { deleted: true, storage: 'local' };
    }
    return { deleted: false, storage: 'local' };
  }
  if (!cleanId.startsWith('pg_app/')) {
    throw new AppError('Unsupported cloud image identifier', 400);
  }
  if (!isCloudinaryConfigured()) {
    throw new AppError(
      'Cloudinary is not configured to delete cloud assets.',
      503,
      undefined,
      { code: 'CLOUD_STORAGE_UNCONFIGURED' }
    );
  }
  const result = await cloudinary.uploader.destroy(cleanId);
  return { deleted: result?.result === 'ok', storage: 'cloudinary' };
}

module.exports = {
  upload,
  persistUploadedFiles,
  deleteUploadedAsset,
  hasValidImageSignature,
  uploadDir,
};
