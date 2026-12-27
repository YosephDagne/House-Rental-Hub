import { Router } from 'express';
import { locationController } from '../controllers/location.controller';

const router = Router();

// All public — no auth required

// GET /api/locations/regions
router.get('/regions', locationController.getRegions.bind(locationController));

// GET /api/locations/cities?region=Addis Ababa
router.get('/cities', locationController.getCities.bind(locationController));

// GET /api/locations/sub-cities?city=Addis Ababa
router.get('/sub-cities', locationController.getSubCities.bind(locationController));

// GET /api/locations/neighborhoods?city=Addis Ababa&subCity=Bole
router.get('/neighborhoods', locationController.getNeighborhoods.bind(locationController));

// GET /api/locations/amenities?category=utilities
router.get('/amenities', locationController.getAmenities.bind(locationController));

export default router;
