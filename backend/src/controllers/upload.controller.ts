import { Request, Response, NextFunction } from 'express';
import fs from 'fs/promises';
import path from 'path';
import crypto from 'crypto';
import cloudinary from '../config/cloudinary';
import { config } from '../config/env';
import { Readable } from 'stream';
import { AppError, BadRequestError } from '../utils/errors';
import {
  isValidImageBuffer,
  isValidVideoBuffer,
  isValidDocumentBuffer,
} from '../utils/file-signature';

function hasCloudinaryConfig(): boolean {
  return Boolean(
    config.cloudinary.cloudName &&
      config.cloudinary.apiKey &&
      config.cloudinary.apiSecret
  );
}

/** Helper: stream an in-memory buffer to Cloudinary */
function streamToCloudinary(
  buffer: Buffer,
  options: object
): Promise<{ secure_url: string; public_id: string }> {
  return new Promise((resolve, reject) => {
    const uploadStream = cloudinary.uploader.upload_stream(
      options,
      (error, result) => {
        if (error || !result) return reject(error ?? new Error('Upload failed'));
        resolve({ secure_url: result.secure_url, public_id: result.public_id });
      }
    );
    const readable = new Readable();
    readable.push(buffer);
    readable.push(null);
    readable.pipe(uploadStream);
  });
}

async function saveLocalUpload(
  req: Request,
  buffer: Buffer,
  originalName: string,
  subDir: 'images' | 'videos'
): Promise<{ url: string; publicId: string }> {
  const ext = path.extname(originalName).replace(/[^a-zA-Z0-9.]/g, '') || '.bin';
  const fileName = `${Date.now()}_${crypto.randomUUID()}${ext}`;
  const uploadDir = path.resolve(__dirname, `../../uploads/${subDir}`);
  await fs.mkdir(uploadDir, { recursive: true });
  await fs.writeFile(path.join(uploadDir, fileName), buffer);

  const protocol = req.protocol || 'http';
  const host = req.get('host') || `localhost:${config.port}`;
  return {
    url: `${protocol}://${host}/uploads/${subDir}/${fileName}`,
    publicId: `local_${subDir}_${fileName}`,
  };
}

export const uploadController = {
  /**
   * POST /api/upload/image
   * Accepts a multipart/form-data file in the "image" field,
   * streams it to Cloudinary (or local dev storage when unconfigured),
   * and returns the secure URL.
   */
  async uploadImage(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      if (!req.file) {
        res.status(400).json({ success: false, message: 'No image file provided.' });
        return;
      }

      if (!isValidImageBuffer(req.file.buffer)) {
        throw new BadRequestError('Invalid or corrupted image file signature.');
      }

      if (hasCloudinaryConfig()) {
        const uploadResult = await streamToCloudinary(req.file.buffer, {
          folder: 'betora/properties/images',
          resource_type: 'image',
          allowed_formats: ['jpg', 'jpeg', 'png', 'webp'],
          transformation: [{ quality: 'auto', fetch_format: 'auto' }],
        });

        res.status(200).json({
          success: true,
          url: uploadResult.secure_url,
          publicId: uploadResult.public_id,
        });
        return;
      }

      if (config.isProduction) {
        throw new AppError(
          'Media storage is not configured on the production server.',
          503
        );
      }

      const localResult = await saveLocalUpload(
        req,
        req.file.buffer,
        req.file.originalname,
        'images'
      );
      res.status(200).json({
        success: true,
        url: localResult.url,
        publicId: localResult.publicId,
      });
    } catch (error) {
      next(error);
    }
  },

  /**
   * POST /api/upload/video
   * Accepts a multipart/form-data file in the "video" field,
   * streams it to Cloudinary (resource_type: video), and returns the secure URL.
   */
  async uploadVideo(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      if (!req.file) {
        res.status(400).json({ success: false, message: 'No video file provided.' });
        return;
      }

      if (!isValidVideoBuffer(req.file.buffer)) {
        throw new BadRequestError('Invalid or corrupted video file signature.');
      }

      if (hasCloudinaryConfig()) {
        const uploadResult = await streamToCloudinary(req.file.buffer, {
          folder: 'betora/properties/videos',
          resource_type: 'video',
          allowed_formats: ['mp4', 'mov', 'avi', 'mkv', 'webm'],
          transformation: [{ quality: 'auto' }],
        });

        res.status(200).json({
          success: true,
          url: uploadResult.secure_url,
          publicId: uploadResult.public_id,
        });
        return;
      }

      if (config.isProduction) {
        throw new AppError(
          'Media storage is not configured on the production server.',
          503
        );
      }

      const localResult = await saveLocalUpload(
        req,
        req.file.buffer,
        req.file.originalname,
        'videos'
      );
      res.status(200).json({
        success: true,
        url: localResult.url,
        publicId: localResult.publicId,
      });
    } catch (error) {
      next(error);
    }
  },

  /**
   * POST /api/upload/document
   * Private storage for identity/license documents.
   * Never returns a publicly accessible URL; returns a private reference ID.
   */
  async uploadIdentityDocument(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      if (!req.file) {
        res.status(400).json({ success: false, message: 'No document file provided.' });
        return;
      }

      if (!isValidDocumentBuffer(req.file.buffer)) {
        throw new BadRequestError('Invalid or corrupted identity document file signature.');
      }

      const ext = path.extname(req.file.originalname || '').replace(/[^a-zA-Z0-9.]/g, '').toLowerCase() || '.bin';
      const isPdf = ext === '.pdf' || req.file.mimetype === 'application/pdf';

      if (hasCloudinaryConfig()) {
        const uploadResult = await streamToCloudinary(req.file.buffer, {
          folder: 'betora/private/identity-docs',
          resource_type: isPdf ? 'raw' : 'image',
          type: 'authenticated',
          access_mode: 'authenticated',
        });

        res.status(200).json({
          success: true,
          documentRef: uploadResult.public_id,
          storage: 'cloudinary_authenticated',
          resourceType: isPdf ? 'raw' : 'image',
        });
        return;
      }

      if (config.isProduction) {
        throw new AppError(
          'Private document storage is not configured on the production server.',
          503,
        );
      }

      const fileName = `${Date.now()}_${crypto.randomUUID()}${ext}`;
      const privateDir = path.resolve(__dirname, '../../private_uploads/identity-docs');
      await fs.mkdir(privateDir, { recursive: true });
      await fs.writeFile(path.join(privateDir, fileName), req.file.buffer);

      res.status(200).json({
        success: true,
        documentRef: `local_doc_${fileName}`,
        storage: 'local_private',
        resourceType: isPdf ? 'raw' : 'image',
      });
    } catch (error) {
      next(error);
    }
  },

  /**
   * POST /api/upload/video/signature
   * Issues short-lived signed parameters for direct client-to-Cloudinary
   * video uploads so large videos never buffer through Express RAM.
   */
  async getVideoUploadSignature(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      if (!hasCloudinaryConfig()) {
        throw new AppError(
          'Direct video upload requires Cloudinary configuration on the server.',
          503,
        );
      }

      const timestamp = Math.round(Date.now() / 1000);
      const folder = 'betora/properties/videos';
      const paramsToSign = {
        folder,
        timestamp,
        allowed_formats: 'mp4,mov,avi,mkv,webm',
      };
      const signature = cloudinary.utils.api_sign_request(
        paramsToSign,
        config.cloudinary.apiSecret,
      );

      res.status(200).json({
        success: true,
        data: {
          uploadUrl: `https://api.cloudinary.com/v1_1/${config.cloudinary.cloudName}/video/upload`,
          apiKey: config.cloudinary.apiKey,
          cloudName: config.cloudinary.cloudName,
          timestamp,
          folder,
          allowedFormats: 'mp4,mov,avi,mkv,webm',
          signature,
          maxFileSizeBytes: 100 * 1024 * 1024,
        },
      });
    } catch (error) {
      next(error);
    }
  },
};
