import { Router } from 'express';
import { requireAuth } from '../middleware/auth.middleware';
import { favoriteController } from '../controllers/favorite.controller';

const router = Router();

// All favorite routes require authentication
router.use(requireAuth);

// GET  /api/favorites              — list saved properties
router.get('/', favoriteController.getFavorites.bind(favoriteController));

// POST   /api/favorites/:propertyId  — save a property
router.post('/:propertyId', favoriteController.addFavorite.bind(favoriteController));

// DELETE /api/favorites/:propertyId  — remove saved
router.delete('/:propertyId', favoriteController.removeFavorite.bind(favoriteController));

// GET    /api/favorites/:propertyId/check — check if saved
router.get('/:propertyId/check', favoriteController.checkFavorite.bind(favoriteController));

export default router;
