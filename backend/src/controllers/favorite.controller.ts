import { Response, NextFunction } from 'express';
import { AuthenticatedRequest } from '../middleware/auth.middleware';
import { favoriteService } from '../services/favorite.service';

export class FavoriteController {

  async getFavorites(req: AuthenticatedRequest, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const page = parseInt(req.query.page as string) || 1;
      const limit = parseInt(req.query.limit as string) || 20;
      const result = await favoriteService.getFavorites(userId, page, limit);
      res.json({ success: true, data: result });
    } catch (err) { next(err); }
  }

  async addFavorite(req: AuthenticatedRequest, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const { propertyId } = req.params;
      const result = await favoriteService.addFavorite(userId, propertyId);
      res.status(201).json({ success: true, data: result, message: 'Property saved to favorites.' });
    } catch (err) { next(err); }
  }

  async removeFavorite(req: AuthenticatedRequest, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const { propertyId } = req.params;
      const result = await favoriteService.removeFavorite(userId, propertyId);
      res.json({ success: true, data: result, message: 'Property removed from favorites.' });
    } catch (err) { next(err); }
  }

  async checkFavorite(req: AuthenticatedRequest, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const { propertyId } = req.params;
      const result = await favoriteService.checkFavorite(userId, propertyId);
      res.json({ success: true, data: result });
    } catch (err) { next(err); }
  }
}

export const favoriteController = new FavoriteController();
