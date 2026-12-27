import { Router } from 'express';
import multer from 'multer';
import path from 'path';
import { requireAuth } from '../middleware/auth.middleware';
import { uploadLimiter } from '../middleware/rate-limit.middleware';
import { uploadController } from '../controllers/upload.controller';
import { BadRequestError } from '../utils/errors';

const router = Router();

const ALLOWED_IMAGE_MIME = new Set([
  'image/jpeg',
  'image/jpg',
  'image/png',
  'image/webp',
]);

const ALLOWED_IMAGE_EXT = new Set(['.jpg', '.jpeg', '.png', '.webp']);

const ALLOWED_VIDEO_MIME = new Set([
  'video/mp4',
  'video/quicktime',
  'video/x-msvideo',
  'video/x-matroska',
  'video/webm',
]);

const ALLOWED_VIDEO_EXT = new Set(['.mp4', '.mov', '.avi', '.mkv', '.webm']);

const ALLOWED_DOC_MIME = new Set([
  'image/jpeg',
  'image/jpg',
  'image/png',
  'image/webp',
  'application/pdf',
]);

const ALLOWED_DOC_EXT = new Set(['.jpg', '.jpeg', '.png', '.webp', '.pdf']);

const imageUpload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 5 * 1024 * 1024 }, // 5 MB max for images
  fileFilter: (_req, file, cb) => {
    const mime = (file.mimetype || '').toLowerCase();
    const ext = path.extname(file.originalname || '').toLowerCase();
    if (
      ALLOWED_IMAGE_MIME.has(mime) ||
      (mime === 'application/octet-stream' && ALLOWED_IMAGE_EXT.has(ext))
    ) {
      cb(null, true);
    } else {
      cb(new BadRequestError('Only PNG, JPG, JPEG, or WEBP image files are allowed.'));
    }
  },
});

const videoUpload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 15 * 1024 * 1024 }, // 15 MB max through Express; use /video/signature for larger direct-to-Cloudinary uploads
  fileFilter: (_req, file, cb) => {
    const mime = (file.mimetype || '').toLowerCase();
    const ext = path.extname(file.originalname || '').toLowerCase();
    if (
      ALLOWED_VIDEO_MIME.has(mime) ||
      (mime === 'application/octet-stream' && ALLOWED_VIDEO_EXT.has(ext))
    ) {
      cb(null, true);
    } else {
      cb(new BadRequestError('Only MP4, MOV, AVI, MKV, or WEBM videos are allowed.'));
    }
  },
});

const documentUpload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 5 * 1024 * 1024 }, // 5 MB max for identity documents
  fileFilter: (_req, file, cb) => {
    const mime = (file.mimetype || '').toLowerCase();
    const ext = path.extname(file.originalname || '').toLowerCase();
    if (
      ALLOWED_DOC_MIME.has(mime) ||
      (mime === 'application/octet-stream' && ALLOWED_DOC_EXT.has(ext))
    ) {
      cb(null, true);
    } else {
      cb(
        new BadRequestError(
          'Only PNG, JPG, JPEG, WEBP, or PDF identity documents are allowed.',
        ),
      );
    }
  },
});

// POST /api/upload/image — authenticated users only
router.post(
  '/image',
  requireAuth,
  uploadLimiter,
  imageUpload.single('image'),
  (req, res, next) => uploadController.uploadImage(req, res, next)
);

// POST /api/upload/video/signature — signed params for direct client-to-Cloudinary video upload
router.post(
  '/video/signature',
  requireAuth,
  uploadLimiter,
  (req, res, next) => uploadController.getVideoUploadSignature(req, res, next)
);

// POST /api/upload/video — authenticated users only (small videos <= 15 MB)
router.post(
  '/video',
  requireAuth,
  uploadLimiter,
  videoUpload.single('video'),
  (req, res, next) => uploadController.uploadVideo(req, res, next)
);

// POST /api/upload/document — private identity/license document upload (authenticated users only)
router.post(
  '/document',
  requireAuth,
  uploadLimiter,
  documentUpload.single('document'),
  (req, res, next) => uploadController.uploadIdentityDocument(req, res, next)
);

// Legacy POST /api/upload for backward compatibility (images)
router.post(
  '/',
  requireAuth,
  uploadLimiter,
  imageUpload.single('image'),
  (req, res, next) => uploadController.uploadImage(req, res, next)
);

export default router;
