import { Request, Response, NextFunction } from "express";
import { propertyService } from "../services/property.service";
import { AuthenticatedRequest } from "../middleware/auth.middleware";

export class PropertyController {
  async createProperty(
    req: AuthenticatedRequest,
    res: Response,
    next: NextFunction,
  ): Promise<void> {
    try {
      const userId = req.user!.id;
      const {
        title,
        description,
        propertyType,
        listingType,
        price,
        monthlyRent,
        location,
        bedrooms,
        bathrooms,
        kitchens,
        livingRooms,
        floorNumber,
        totalFloors,
        buildingAge,
        area,
        landSize,
        amenities,
        isFurnished,
        furnishingStatus,
        parkingAvailable,
        images,
        videoUrl,
        contactInfo,
        listedByRole,
        additionalNotes,
        status,
        isAvailable,
      } = req.body;

      // Support both new price object and legacy monthlyRent
      const priceData = price
        ? {
            amount: price.amount ?? monthlyRent ?? 0,
            currency: price.currency || "ETB",
            priceType:
              price.priceType ||
              (listingType?.toUpperCase() === "SALE" ? "TOTAL" : "MONTHLY"),
            isNegotiable: Boolean(price.isNegotiable),
            deposit: price.deposit ?? 0,
            advanceMonths: price.advanceMonths ?? 1,
            additionalCosts: price.additionalCosts ?? 0,
            additionalCostsNote: price.additionalCostsNote ?? "",
            commission: price.commission ?? 0,
            commissionNote: price.commissionNote ?? "",
          }
        : {
            amount: monthlyRent || 0,
            currency: "ETB",
            priceType:
              listingType?.toUpperCase() === "SALE" ? "TOTAL" : "MONTHLY",
          };

      const property = await propertyService.createProperty({
        ownerId: userId,
        title,
        description,
        propertyType,
        listingType,
        price: priceData,
        monthlyRent,
        location,
        bedrooms,
        bathrooms,
        kitchens,
        livingRooms,
        floorNumber,
        totalFloors,
        buildingAge,
        area,
        landSize,
        amenities,
        isFurnished,
        furnishingStatus,
        parkingAvailable,
        images,
        videoUrl,
        contactInfo,
        listedByRole,
        additionalNotes,
        status,
        isAvailable,
      });

      res.status(201).json({
        success: true,
        message: "Property created successfully.",
        data: { property },
      });
    } catch (err) {
      next(err);
    }
  }

  async getProperties(
    req: Request,
    res: Response,
    next: NextFunction,
  ): Promise<void> {
    try {
      const q = req.query as Record<string, string>;

      const result = await propertyService.getProperties({
        page: q.page ? parseInt(q.page) : 1,
        limit: q.limit ? parseInt(q.limit) : 20,
        city: q.city,
        region: q.region,
        subCity: q.subCity,
        propertyType: q.propertyType,
        listingType: q.listingType,
        minPrice: q.minPrice
          ? parseFloat(q.minPrice)
          : q.minRent
            ? parseFloat(q.minRent)
            : undefined,
        maxPrice: q.maxPrice
          ? parseFloat(q.maxPrice)
          : q.maxRent
            ? parseFloat(q.maxRent)
            : undefined,
        bedrooms: q.bedrooms !== undefined ? parseInt(q.bedrooms) : undefined,
        minBedrooms:
          q.minBedrooms !== undefined ? parseInt(q.minBedrooms) : undefined,
        minBathrooms:
          q.minBathrooms !== undefined ? parseInt(q.minBathrooms) : undefined,
        minBuildingAge:
          q.minBuildingAge !== undefined
            ? parseInt(q.minBuildingAge)
            : q.maxYearBuilt !== undefined
              ? Math.max(0, new Date().getFullYear() - parseInt(q.maxYearBuilt))
              : undefined,
        maxBuildingAge:
          q.maxBuildingAge !== undefined
            ? parseInt(q.maxBuildingAge)
            : q.minYearBuilt !== undefined
              ? Math.max(0, new Date().getFullYear() - parseInt(q.minYearBuilt))
              : undefined,
        parkingAvailable:
          q.parkingAvailable !== undefined
            ? q.parkingAvailable === "true"
            : undefined,
        isFeatured:
          q.isFeatured !== undefined ? q.isFeatured === "true" : undefined,
        isSponsored:
          q.isSponsored !== undefined ? q.isSponsored === "true" : undefined,
        isAvailable:
          q.isAvailable !== undefined ? q.isAvailable === "true" : undefined,
        isFurnished:
          q.isFurnished !== undefined ? q.isFurnished === "true" : undefined,
        amenities: q.amenities
          ? q.amenities
              .split(",")
              .map((amenity) => amenity.trim())
              .filter(Boolean)
          : undefined,
        latitude: q.latitude !== undefined ? parseFloat(q.latitude) : undefined,
        longitude:
          q.longitude !== undefined ? parseFloat(q.longitude) : undefined,
        radiusKm: q.radiusKm !== undefined ? parseFloat(q.radiusKm) : undefined,
        search: q.search,
        sortBy: q.sortBy as any,
        status: q.status,
      });

      res.status(200).json({
        success: true,
        message: "Properties retrieved successfully.",
        data: result,
      });
    } catch (err) {
      next(err);
    }
  }

  async getHomeSections(
    _req: Request,
    res: Response,
    next: NextFunction,
  ): Promise<void> {
    try {
      const sections = await propertyService.getHomeSections();
      res.status(200).json({
        success: true,
        message: "Home sections retrieved successfully.",
        data: sections,
      });
    } catch (err) {
      next(err);
    }
  }

  async getMyProperties(
    req: AuthenticatedRequest,
    res: Response,
    next: NextFunction,
  ): Promise<void> {
    try {
      const userId = req.user!.id;
      const q = req.query as Record<string, string>;

      const result = await propertyService.getOwnerProperties(userId, {
        page: q.page ? parseInt(q.page) : 1,
        limit: q.limit ? parseInt(q.limit) : 50,
        status: q.status,
      });

      res.status(200).json({
        success: true,
        message: "Your properties retrieved successfully.",
        data: result,
      });
    } catch (err) {
      next(err);
    }
  }

  async getPropertyById(
    req: AuthenticatedRequest,
    res: Response,
    next: NextFunction,
  ): Promise<void> {
    try {
      const { id } = req.params;
      const property = await propertyService.getPropertyById(
        id,
        true,
        req.user,
      ); // increment view

      res.status(200).json({
        success: true,
        message: "Property retrieved successfully.",
        data: { property },
      });
    } catch (err) {
      next(err);
    }
  }

  async reportProperty(
    req: AuthenticatedRequest,
    res: Response,
    next: NextFunction,
  ): Promise<void> {
    try {
      const propertyId = req.params.propertyId || req.params.id;
      const userId = req.user!.id;
      const { reason, description } = req.body;

      const report = await propertyService.reportProperty(
        propertyId,
        userId,
        reason,
        description || "",
      );

      res.status(201).json({
        success: true,
        message:
          "Report submitted successfully. Our moderation team will review it.",
        data: { report },
      });
    } catch (err) {
      next(err);
    }
  }

  async updateProperty(
    req: AuthenticatedRequest,
    res: Response,
    next: NextFunction,
  ): Promise<void> {
    try {
      const { id } = req.params;
      const userId = req.user!.id;
      const userRole = req.user!.role;

      // Strip ownership fields — service also does this but belt-and-suspenders
      delete req.body.owner;
      delete req.body.landlord;
      delete req.body.ownerId;
      delete req.body.landlordId;

      const updated = await propertyService.updateProperty(
        id,
        userId,
        userRole,
        req.body,
      );

      res.status(200).json({
        success: true,
        message: "Property updated successfully.",
        data: { property: updated },
      });
    } catch (err) {
      next(err);
    }
  }

  async deleteProperty(
    req: AuthenticatedRequest,
    res: Response,
    next: NextFunction,
  ): Promise<void> {
    try {
      const { id } = req.params;
      const userId = req.user!.id;
      const userRole = req.user!.role;

      await propertyService.deleteProperty(id, userId, userRole);

      res.status(200).json({
        success: true,
        message: "Property deleted successfully.",
        data: {},
      });
    } catch (err) {
      next(err);
    }
  }

  async updateAvailability(
    req: AuthenticatedRequest,
    res: Response,
    next: NextFunction,
  ): Promise<void> {
    try {
      const { id } = req.params;
      const userId = req.user!.id;
      const userRole = req.user!.role;
      const { isAvailable } = req.body;

      if (typeof isAvailable !== "boolean") {
        res.status(400).json({
          success: false,
          message: "isAvailable must be a boolean (true or false).",
        });
        return;
      }

      const updated = await propertyService.updateAvailability(
        id,
        userId,
        userRole,
        isAvailable,
      );

      res.status(200).json({
        success: true,
        message: `Property marked as ${isAvailable ? "available" : "unavailable"}.`,
        data: { property: updated },
      });
    } catch (err) {
      next(err);
    }
  }

  async updateStatus(
    req: AuthenticatedRequest,
    res: Response,
    next: NextFunction,
  ): Promise<void> {
    try {
      if (typeof req.body?.status !== "string") {
        res.status(400).json({
          success: false,
          message: "A valid property status is required.",
        });
        return;
      }
      const property = await propertyService.updateOwnerStatus(
        req.params.id,
        req.user!.id,
        req.user!.role,
        req.body.status,
      );
      res.status(200).json({
        success: true,
        message: "Property status updated successfully.",
        data: { property },
      });
    } catch (err) {
      next(err);
    }
  }

  async recordContact(
    req: Request,
    res: Response,
    next: NextFunction,
  ): Promise<void> {
    try {
      const channel = String(req.body?.channel || "").toUpperCase();
      if (!["CALL", "SMS", "TELEGRAM", "WHATSAPP"].includes(channel)) {
        res
          .status(400)
          .json({ success: false, message: "Unsupported contact channel." });
        return;
      }
      const result = await propertyService.recordContact(req.params.id);
      res.status(200).json({ success: true, data: result });
    } catch (err) {
      next(err);
    }
  }

  async getSimilarProperties(
    req: Request,
    res: Response,
    next: NextFunction,
  ): Promise<void> {
    try {
      const properties = await propertyService.getSimilarProperties(
        req.params.id,
      );
      res.status(200).json({ success: true, data: { properties } });
    } catch (err) {
      next(err);
    }
  }
}

export const propertyController = new PropertyController();
