import { Request, Response, NextFunction } from 'express';
import { locationService } from '../services/location.service';

export class LocationController {

  async getRegions(req: Request, res: Response, next: NextFunction) {
    try {
      const regions = await locationService.getRegions();
      res.json({ success: true, data: { regions } });
    } catch (err) { next(err); }
  }

  async getCities(req: Request, res: Response, next: NextFunction) {
    try {
      const region = req.query.region as string | undefined;
      const cities = await locationService.getCities(region);
      res.json({ success: true, data: { cities } });
    } catch (err) { next(err); }
  }

  async getSubCities(req: Request, res: Response, next: NextFunction) {
    try {
      const city = req.query.city as string | undefined;
      const subCities = await locationService.getSubCities(city);
      res.json({ success: true, data: { subCities } });
    } catch (err) { next(err); }
  }

  async getNeighborhoods(req: Request, res: Response, next: NextFunction) {
    try {
      const city = req.query.city as string | undefined;
      const subCity = req.query.subCity as string | undefined;
      const neighborhoods = await locationService.getNeighborhoods(city, subCity);
      res.json({ success: true, data: { neighborhoods } });
    } catch (err) { next(err); }
  }

  async getAmenities(req: Request, res: Response, next: NextFunction) {
    try {
      const category = req.query.category as string | undefined;
      const amenities = await locationService.getAmenities(category);
      res.json({ success: true, data: { amenities } });
    } catch (err) { next(err); }
  }
}

export const locationController = new LocationController();
