import mongoose from 'mongoose';
import { FavoriteModel } from '../models/favorite.model';
import { PropertyModel } from '../models/property.model';
import { sanitizePropertyObject } from './property.service';
import { NotFoundError, BadRequestError } from '../utils/errors';

export class FavoriteService {
  async getFavorites(userId: string, page = 1, limit = 20): Promise<any> {
    const safePage = Math.max(1, page);
    const safeLimit = Math.min(50, Math.max(1, limit));
    const skip = (safePage - 1) * safeLimit;

    const [favorites, total] = await Promise.all([
      FavoriteModel.find({ user: userId })
        .populate({
          path: 'property',
          populate: {
            path: 'owner',
            select: 'fullName email phone profileImage isVerified',
          },
        })
        .sort({ createdAt: -1 })
        .skip(skip)
        .limit(safeLimit)
        .lean({ virtuals: true }),
      FavoriteModel.countDocuments({ user: userId }),
    ]);

    const normalized = favorites
      .map((f: any) => f.property)
      .filter((p: any) => p && p.status !== 'SUSPENDED')
      .map((p: any) => sanitizePropertyObject(p));

    return {
      favorites: normalized,
      properties: normalized,
      total,
      page: safePage,
      limit: safeLimit,
      totalPages: Math.max(1, Math.ceil(total / safeLimit)),
    };
  }

  async addFavorite(
    userId: string,
    propertyId: string
  ): Promise<{ isFavorited: boolean }> {
    if (!mongoose.Types.ObjectId.isValid(propertyId)) {
      throw new BadRequestError('Invalid property ID.');
    }

    const property = await PropertyModel.findById(propertyId).select('status');
    if (!property || property.status === 'SUSPENDED') {
      throw new NotFoundError('Property not found.');
    }

    const alreadyExists = await FavoriteModel.exists({
      user: userId,
      property: propertyId,
    });

    if (!alreadyExists) {
      await FavoriteModel.create({ user: userId, property: propertyId });
      await PropertyModel.findByIdAndUpdate(propertyId, {
        $inc: { favoriteCount: 1 },
      });
    }

    return { isFavorited: true };
  }

  async removeFavorite(
    userId: string,
    propertyId: string
  ): Promise<{ isFavorited: boolean }> {
    if (!mongoose.Types.ObjectId.isValid(propertyId)) {
      throw new BadRequestError('Invalid property ID.');
    }

    const deleted = await FavoriteModel.findOneAndDelete({
      user: userId,
      property: propertyId,
    });

    if (deleted) {
      await PropertyModel.findByIdAndUpdate(propertyId, {
        $inc: { favoriteCount: -1 },
      });
      await PropertyModel.updateOne(
        { _id: propertyId, favoriteCount: { $lt: 0 } },
        { $set: { favoriteCount: 0 } }
      );
    }

    return { isFavorited: false };
  }

  async checkFavorite(
    userId: string,
    propertyId: string
  ): Promise<{ isFavorited: boolean }> {
    if (!mongoose.Types.ObjectId.isValid(propertyId)) {
      return { isFavorited: false };
    }
    const exists = await FavoriteModel.exists({
      user: userId,
      property: propertyId,
    });
    return { isFavorited: !!exists };
  }
}

export const favoriteService = new FavoriteService();
