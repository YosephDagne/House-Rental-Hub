import { LocationModel } from '../models/location.model';
import { AmenityModel } from '../models/amenity.model';

export class LocationService {

  async getRegions(): Promise<any[]> {
    return LocationModel.find({ type: 'REGION', isActive: true })
      .sort({ order: 1, name: 1 })
      .lean({ virtuals: true });
  }

  async getCities(region?: string): Promise<any[]> {
    const filter: any = { type: 'CITY', isActive: true };
    if (region) filter.region = { $regex: region, $options: 'i' };
    return LocationModel.find(filter)
      .sort({ order: 1, name: 1 })
      .lean({ virtuals: true });
  }

  async getSubCities(city?: string): Promise<any[]> {
    const filter: any = { type: 'SUB_CITY', isActive: true };
    if (city) filter.city = { $regex: city, $options: 'i' };
    return LocationModel.find(filter)
      .sort({ order: 1, name: 1 })
      .lean({ virtuals: true });
  }

  async getNeighborhoods(city?: string, subCity?: string): Promise<any[]> {
    const filter: any = { type: 'NEIGHBORHOOD', isActive: true };
    if (city) filter.city = { $regex: city, $options: 'i' };
    if (subCity) filter.parentName = { $regex: subCity, $options: 'i' };
    return LocationModel.find(filter)
      .sort({ order: 1, name: 1 })
      .lean({ virtuals: true });
  }

  async getAmenities(category?: string): Promise<any[]> {
    const filter: any = { isActive: true };
    if (category) filter.category = category.toLowerCase();
    return AmenityModel.find(filter)
      .sort({ order: 1, name: 1 })
      .lean({ virtuals: true });
  }
}

export const locationService = new LocationService();
