import { v2 as cloudinary } from 'cloudinary';
import { config } from '../config/env';

// Configure once on import
cloudinary.config({
  cloud_name: config.cloudinary.cloudName,
  api_key: config.cloudinary.apiKey,
  api_secret: config.cloudinary.apiSecret,
});

export interface IUploadedImage {
  url: string;
  publicId: string;
  isCover?: boolean;
  order?: number;
}

export interface IImageStorageProvider {
  upload(imageInput: string, folder?: string): Promise<IUploadedImage>;
  delete(publicId: string): Promise<boolean>;
}

/**
 * Real Cloudinary image provider.
 * Falls back gracefully if credentials are absent (development without cloud config).
 */
class CloudinaryImageProvider implements IImageStorageProvider {
  private get isConfigured(): boolean {
    return Boolean(
      config.cloudinary.cloudName &&
        config.cloudinary.apiKey &&
        config.cloudinary.apiSecret
    );
  }

  async upload(imageInput: string, folder = 'renthub_ethiopia/properties'): Promise<IUploadedImage> {
    if (!this.isConfigured) {
      // Return the URL as-is in dev when Cloudinary isn't configured
      const pseudoId = `local_${Date.now()}_${Math.random().toString(36).substring(2, 9)}`;
      return {
        url: imageInput.startsWith('http')
          ? imageInput
          : `https://placehold.co/800x600?text=No+Image`,
        publicId: pseudoId,
      };
    }

    // Only upload if it's a data URI or local path (not already a hosted URL)
    if (imageInput.startsWith('http://') || imageInput.startsWith('https://')) {
      // Already a hosted URL — store as-is (the upload endpoint handles actual binary uploads)
      const pseudoId = `hosted_${Date.now()}_${Math.random().toString(36).substring(2, 9)}`;
      return { url: imageInput, publicId: pseudoId };
    }

    const result = await cloudinary.uploader.upload(imageInput, {
      folder,
      resource_type: 'image',
      quality: 'auto',
      fetch_format: 'auto',
    });

    return {
      url: result.secure_url,
      publicId: result.public_id,
    };
  }

  async delete(publicId: string): Promise<boolean> {
    if (!this.isConfigured || !publicId || publicId.startsWith('local_') || publicId.startsWith('hosted_')) {
      return true;
    }
    try {
      await cloudinary.uploader.destroy(publicId);
      return true;
    } catch {
      return false;
    }
  }
}

export class ImageService {
  private provider: IImageStorageProvider;

  constructor(provider?: IImageStorageProvider) {
    this.provider = provider || new CloudinaryImageProvider();
  }

  async processImages(
    rawImages: (string | { url: string; publicId?: string; isCover?: boolean; order?: number })[],
    folder?: string
  ): Promise<IUploadedImage[]> {
    if (!Array.isArray(rawImages)) return [];

    const processed: IUploadedImage[] = [];
    for (let i = 0; i < rawImages.length; i++) {
      const item = rawImages[i];
      if (typeof item === 'string' && item.trim()) {
        const uploaded = await this.provider.upload(item, folder);
        processed.push({ ...uploaded, isCover: i === 0, order: i });
      } else if (item && typeof item === 'object' && item.url) {
        processed.push({
          url: item.url,
          publicId:
            item.publicId ||
            `img_${Date.now()}_${Math.random().toString(36).substring(2, 7)}`,
          isCover: Boolean(item.isCover),
          order: typeof item.order === 'number' ? item.order : i,
        });
      }
    }
    if (processed.length > 0 && !processed.some((img) => img.isCover)) {
      processed[0].isCover = true;
    }
    return processed;
  }

  async deleteImage(publicId: string): Promise<boolean> {
    return this.provider.delete(publicId);
  }
}

export const imageService = new ImageService();
