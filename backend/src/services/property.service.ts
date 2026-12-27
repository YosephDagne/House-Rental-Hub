import mongoose from "mongoose";
import {
  PropertyModel,
  PropertyStatus,
  IPropertyContactInfo,
  ListedByRole,
  FurnishingStatus,
  PROPERTY_TYPES,
  LISTING_TYPES,
} from "../models/property.model";
import { UserModel } from "../models/user.model";
import { ReportModel } from "../models/report.model";
import { imageService } from "./image.service";
import { escapeRegex } from "../utils/regex";
import {
  NotFoundError,
  ForbiddenError,
  BadRequestError,
  AppError,
} from "../utils/errors";

const OWNER_POPULATE =
  "fullName email phone profileImage role isVerified isIdentityVerified agencyName privacySettings socialLinks";

export function sanitizePropertyObject(
  property: any,
  includePrivateContact = false,
): any {
  const p = { ...property };
  const ownerData = p.owner || p.landlord;
  if (ownerData && typeof ownerData === "object") {
    const {
      password,
      passwordResetToken,
      passwordResetExpires,
      otpCodeHash,
      refreshTokens,
      __v,
      ...safeOwner
    } = ownerData;
    const privacySettings = safeOwner.privacySettings || {};
    if (!safeOwner.id && safeOwner._id) safeOwner.id = safeOwner._id.toString();
    delete safeOwner._id;
    delete safeOwner.privacySettings;
    if (
      !includePrivateContact &&
      privacySettings.showPhoneInListings === false
    ) {
      delete safeOwner.phone;
      delete safeOwner.phoneNumber;
      if (p.contactInfo) {
        p.contactInfo = {
          ...p.contactInfo,
          phoneNumber: "",
          alternativePhone: "",
        };
      }
    }
    if (
      !includePrivateContact &&
      privacySettings.showEmailInListings !== true
    ) {
      delete safeOwner.email;
    }
    safeOwner.phoneNumber = safeOwner.phone || safeOwner.phoneNumber || "";
    safeOwner.avatarUrl = safeOwner.profileImage || safeOwner.avatarUrl || null;
    p.owner = safeOwner;
    p.landlord = safeOwner;
  }
  if (!p.id && p._id) p.id = p._id.toString();
  p.monthlyRent = p.price?.amount ?? p.monthlyRent ?? 0;
  delete p._id;
  delete p.__v;
  return p;
}

export interface CreatePropertyDTO {
  ownerId: string;
  /** @deprecated use ownerId */
  landlordId?: string;
  title: string;
  description: string;
  propertyType: string;
  listingType?: string;
  price: {
    amount: number;
    currency?: string;
    priceType?: string;
    isNegotiable?: boolean;
    deposit?: number;
    advanceMonths?: number;
    additionalCosts?: number;
    additionalCostsNote?: string;
    commission?: number;
    commissionNote?: string;
  };
  /** @deprecated use price.amount */
  monthlyRent?: number;
  location: {
    region: string;
    city: string;
    subCity?: string;
    woreda?: string;
    neighborhood?: string;
    specificArea?: string;
    landmark?: string;
    address?: string;
    latitude?: number | null;
    longitude?: number | null;
  };
  bedrooms?: number;
  bathrooms?: number;
  kitchens?: number;
  livingRooms?: number;
  floorNumber?: number;
  totalFloors?: number;
  buildingAge?: number;
  area?: number;
  landSize?: number;
  amenities?: string[];
  isFurnished?: boolean;
  furnishingStatus?: FurnishingStatus;
  parkingAvailable?: boolean;
  images?: (
    | string
    | { url: string; publicId?: string; isCover?: boolean; order?: number }
  )[];
  videoUrl?: string;
  contactInfo?: IPropertyContactInfo;
  listedByRole?: ListedByRole;
  additionalNotes?: string;
  status?: "DRAFT" | "PENDING_REVIEW";
  isAvailable?: boolean;
}

export interface PropertyQueryOptions {
  page?: number;
  limit?: number;
  city?: string;
  region?: string;
  subCity?: string;
  propertyType?: string;
  listingType?: string;
  minPrice?: number;
  maxPrice?: number;
  /** @deprecated use minPrice */
  minRent?: number;
  /** @deprecated use maxPrice */
  maxRent?: number;
  bedrooms?: number;
  minBedrooms?: number;
  minBathrooms?: number;
  minBuildingAge?: number;
  maxBuildingAge?: number;
  parkingAvailable?: boolean;
  isFeatured?: boolean;
  isSponsored?: boolean;
  isAvailable?: boolean;
  ownerId?: string;
  /** @deprecated use ownerId */
  landlordId?: string;
  status?: string;
  search?: string;
  isFurnished?: boolean;
  amenities?: string[];
  latitude?: number;
  longitude?: number;
  radiusKm?: number;
  sortBy?: "newest" | "oldest" | "price_asc" | "price_desc" | "most_viewed";
  excludeId?: string;
}

export class PropertyService {
  async backfillLegacyMapPoints(): Promise<number> {
    const result = await PropertyModel.collection.updateMany(
      {
        "location.latitude": { $type: "number" },
        "location.longitude": { $type: "number" },
        "location.point": { $exists: false },
      },
      [
        {
          $set: {
            "location.point": {
              type: "Point",
              coordinates: ["$location.longitude", "$location.latitude"],
            },
          },
        },
      ],
    );
    return result.modifiedCount;
  }

  async createProperty(data: CreatePropertyDTO): Promise<any> {
    const ownerId = data.ownerId || data.landlordId;
    if (!ownerId || !mongoose.Types.ObjectId.isValid(ownerId)) {
      throw new BadRequestError("Invalid owner ID.");
    }

    const processedImages = data.images
      ? await imageService.processImages(data.images)
      : [];

    // Support legacy monthlyRent field
    const priceAmount = data.price?.amount ?? data.monthlyRent ?? 0;
    const priceType =
      data.price?.priceType ??
      (data.listingType?.toUpperCase() === "SALE" ? "TOTAL" : "MONTHLY");
    // Never allow clients to bypass admin moderation; only DRAFT or PENDING_REVIEW on creation.
    const requestedStatus: PropertyStatus =
      data.status === "DRAFT" ? "DRAFT" : "PENDING_REVIEW";
    const furnishing =
      data.furnishingStatus ||
      (data.isFurnished ? "FULLY_FURNISHED" : "UNFURNISHED");

    const property = await (PropertyModel as any).create({
      owner: new mongoose.Types.ObjectId(ownerId),
      title: data.title.trim(),
      description: data.description.trim(),
      propertyType: data.propertyType.toUpperCase(),
      listingType: (data.listingType || "RENT").toUpperCase(),
      price: {
        amount: priceAmount,
        currency: data.price?.currency || "ETB",
        priceType,
        isNegotiable: data.price?.isNegotiable || false,
        deposit: data.price?.deposit || 0,
        advanceMonths: data.price?.advanceMonths ?? 1,
        additionalCosts: data.price?.additionalCosts || 0,
        additionalCostsNote: (data.price?.additionalCostsNote || "").trim(),
        commission: data.price?.commission || 0,
        commissionNote: data.price?.commissionNote || "",
      },
      location: {
        region: data.location.region.trim(),
        city: data.location.city.trim(),
        subCity: (data.location.subCity || "").trim(),
        woreda: (data.location.woreda || "").trim(),
        neighborhood: (data.location.neighborhood || "").trim(),
        specificArea: (data.location.specificArea || "").trim(),
        landmark: (data.location.landmark || "").trim(),
        address: (data.location.address || "").trim(),
        latitude: data.location.latitude ?? undefined,
        longitude: data.location.longitude ?? undefined,
        point:
          typeof data.location.latitude === "number" &&
          typeof data.location.longitude === "number"
            ? {
                type: "Point",
                coordinates: [data.location.longitude, data.location.latitude],
              }
            : undefined,
      },
      bedrooms: data.bedrooms || 0,
      bathrooms: data.bathrooms || 0,
      kitchens: data.kitchens || 0,
      livingRooms: data.livingRooms || 0,
      floorNumber: data.floorNumber ?? undefined,
      totalFloors: data.totalFloors ?? undefined,
      buildingAge: data.buildingAge ?? undefined,
      area: data.area || 0,
      landSize: data.landSize ?? undefined,
      amenities: data.amenities || [],
      isFurnished: data.isFurnished ?? furnishing !== "UNFURNISHED",
      furnishingStatus: furnishing,
      parkingAvailable: Boolean(data.parkingAvailable),
      images: processedImages,
      videoUrl: (data.videoUrl || "").trim(),
      contactInfo: data.contactInfo
        ? {
            fullName: (data.contactInfo.fullName || "").trim(),
            phoneNumber: (data.contactInfo.phoneNumber || "").trim(),
            alternativePhone: (data.contactInfo.alternativePhone || "").trim(),
            preferredContact: (
              data.contactInfo.preferredContact || "PHONE"
            ).toUpperCase() as "PHONE" | "TELEGRAM",
          }
        : undefined,
      listedByRole: (
        data.listedByRole || "OWNER"
      ).toUpperCase() as ListedByRole,
      additionalNotes: (data.additionalNotes || "").trim(),
      isAvailable: data.isAvailable !== undefined ? data.isAvailable : true,
      status: requestedStatus,
    });

    await (property as any).populate("owner", OWNER_POPULATE);
    await this.syncOwnerListingCount(ownerId);

    if (requestedStatus === "PENDING_REVIEW") {
      try {
        const { createNotification } = await import("../models/notification.model");
        await createNotification({
          userId: ownerId,
          type: "SYSTEM",
          title: "Property Submitted for Review",
          body: `Your property "${property.title}" has been submitted successfully and is awaiting admin approval.`,
          referenceId: property._id.toString(),
          referenceType: "Property",
        });
      } catch (err) {
        console.error("Failed to create submission notification:", err);
      }
    }

    return sanitizePropertyObject(
      (property as any).toJSON({ virtuals: true }),
      true,
    );
  }

  private async syncOwnerListingCount(ownerId: string): Promise<void> {
    if (!mongoose.Types.ObjectId.isValid(ownerId)) return;
    const count = await PropertyModel.countDocuments({
      owner: new mongoose.Types.ObjectId(ownerId),
      status: { $ne: "SUSPENDED" },
    });
    await UserModel.findByIdAndUpdate(ownerId, { totalListings: count });
  }

  async getProperties(options: PropertyQueryOptions = {}): Promise<{
    properties: any[];
    page: number;
    limit: number;
    total: number;
    totalPages: number;
  }> {
    const page = Math.max(1, options.page || 1);
    const limit = Math.min(50, Math.max(1, options.limit || 20));
    const skip = (page - 1) * limit;

    const filter: Record<string, any> = { status: "ACTIVE" };
    if (
      options.excludeId &&
      mongoose.Types.ObjectId.isValid(options.excludeId)
    ) {
      filter._id = { $ne: new mongoose.Types.ObjectId(options.excludeId) };
    }

    const andConditions: Record<string, any>[] = [];

    if (options.isAvailable !== undefined)
      filter.isAvailable = options.isAvailable;
    if (options.city?.trim()) {
      const cityRe = {
        $regex: escapeRegex(options.city.trim()),
        $options: "i",
      };
      andConditions.push({
        $or: [
          { "location.city": cityRe },
          { "location.subCity": cityRe },
          { "location.neighborhood": cityRe },
          { "location.specificArea": cityRe },
        ],
      });
    }
    if (options.region?.trim()) {
      filter["location.region"] = {
        $regex: escapeRegex(options.region.trim()),
        $options: "i",
      };
    }
    if (options.subCity?.trim()) {
      filter["location.subCity"] = {
        $regex: escapeRegex(options.subCity.trim()),
        $options: "i",
      };
    }
    if (
      options.propertyType &&
      PROPERTY_TYPES.includes(options.propertyType.toUpperCase() as any)
    ) {
      filter.propertyType = options.propertyType.toUpperCase();
    }
    if (
      options.listingType &&
      LISTING_TYPES.includes(options.listingType.toUpperCase() as any)
    ) {
      filter.listingType = options.listingType.toUpperCase();
    }
    if (options.bedrooms !== undefined && !isNaN(Number(options.bedrooms))) {
      filter.bedrooms = Number(options.bedrooms);
    }
    if (
      options.minBedrooms !== undefined &&
      !isNaN(Number(options.minBedrooms)) &&
      Number(options.minBedrooms) > 0
    ) {
      filter.bedrooms = { $gte: Number(options.minBedrooms) };
    }
    if (
      options.minBathrooms !== undefined &&
      !isNaN(Number(options.minBathrooms)) &&
      Number(options.minBathrooms) > 0
    ) {
      filter.bathrooms = { $gte: Number(options.minBathrooms) };
    }
    if (
      options.minBuildingAge !== undefined ||
      options.maxBuildingAge !== undefined
    ) {
      filter.buildingAge = {};
      if (
        options.minBuildingAge !== undefined &&
        !isNaN(Number(options.minBuildingAge)) &&
        Number(options.minBuildingAge) >= 0
      ) {
        filter.buildingAge.$gte = Number(options.minBuildingAge);
      }
      if (
        options.maxBuildingAge !== undefined &&
        !isNaN(Number(options.maxBuildingAge)) &&
        Number(options.maxBuildingAge) >= 0
      ) {
        filter.buildingAge.$lte = Number(options.maxBuildingAge);
      }
      if (Object.keys(filter.buildingAge).length === 0) {
        delete filter.buildingAge;
      }
    }
    if (options.parkingAvailable !== undefined) {
      filter.parkingAvailable = options.parkingAvailable;
    }
    if (options.isFeatured !== undefined) {
      filter.isFeatured = options.isFeatured;
    }
    if (options.isSponsored !== undefined) {
      filter.isSponsored = options.isSponsored;
    }
    if (options.isFurnished !== undefined)
      filter.isFurnished = options.isFurnished;
    if (options.amenities?.length) {
      filter.amenities = { $all: options.amenities };
    }

    if (
      options.latitude !== undefined ||
      options.longitude !== undefined ||
      options.radiusKm !== undefined
    ) {
      const { latitude, longitude, radiusKm } = options;
      if (
        latitude === undefined ||
        longitude === undefined ||
        radiusKm === undefined ||
        !Number.isFinite(latitude) ||
        !Number.isFinite(longitude) ||
        !Number.isFinite(radiusKm) ||
        latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180 ||
        radiusKm <= 0 ||
        radiusKm > 50
      ) {
        throw new BadRequestError(
          "Nearby search requires valid coordinates and a radius from 0 to 50 km.",
        );
      }
      filter["location.point"] = {
        $geoWithin: {
          $centerSphere: [[longitude, latitude], radiusKm / 6378.1],
        },
      };
    }

    // Support both new and legacy price filters
    const minP = options.minPrice ?? options.minRent;
    const maxP = options.maxPrice ?? options.maxRent;
    if (minP !== undefined || maxP !== undefined) {
      filter["price.amount"] = {};
      if (minP !== undefined && !isNaN(Number(minP)))
        filter["price.amount"].$gte = Number(minP);
      if (maxP !== undefined && !isNaN(Number(maxP)))
        filter["price.amount"].$lte = Number(maxP);
    }

    const ownerId = options.ownerId || options.landlordId;
    if (ownerId && mongoose.Types.ObjectId.isValid(ownerId)) {
      filter.owner = new mongoose.Types.ObjectId(ownerId);
    }

    // Search using the consolidated text index for area, city, and landmark discovery.
    if (options.search?.trim()) {
      filter.$text = { $search: options.search.trim() };
    }

    if (andConditions.length > 0) {
      filter.$and = andConditions;
    }

    // Sort
    let sortOpt: Record<string, any> = { createdAt: -1 };
    if (options.search?.trim() && !options.sortBy) {
      sortOpt = { score: { $meta: "textScore" }, createdAt: -1 };
    }
    switch (options.sortBy) {
      case "oldest":
        sortOpt = { createdAt: 1 };
        break;
      case "price_asc":
        sortOpt = { "price.amount": 1 };
        break;
      case "price_desc":
        sortOpt = { "price.amount": -1 };
        break;
      case "most_viewed":
        sortOpt = { viewCount: -1 };
        break;
    }

    const [properties, total] = await Promise.all([
      PropertyModel.find(filter)
        .populate("owner", OWNER_POPULATE)
        .sort(sortOpt)
        .skip(skip)
        .limit(limit)
        .lean({ virtuals: true }),
      PropertyModel.countDocuments(filter),
    ]);

    return {
      properties: properties.map((property) =>
        sanitizePropertyObject(property),
      ),
      page,
      limit,
      total,
      totalPages: Math.max(1, Math.ceil(total / limit)),
    };
  }

  async getHomeSections(): Promise<{
    featured: any[];
    sponsored: any[];
    recent: any[];
  }> {
    const featured = await PropertyModel.find({
      status: "ACTIVE",
      isAvailable: true,
      isFeatured: true,
    })
      .populate("owner", OWNER_POPULATE)
      .sort({ createdAt: -1 })
      .limit(10)
      .lean({ virtuals: true });

    const featuredIds = featured.map((p: any) => p._id);

    const sponsored = await PropertyModel.find({
      status: "ACTIVE",
      isAvailable: true,
      isSponsored: true,
      ...(featuredIds.length > 0 ? { _id: { $nin: featuredIds } } : {}),
    })
      .populate("owner", OWNER_POPULATE)
      .sort({ createdAt: -1 })
      .limit(10)
      .lean({ virtuals: true });

    const recent = await PropertyModel.find({
      status: "ACTIVE",
      isAvailable: true,
    })
      .populate("owner", OWNER_POPULATE)
      .sort({ createdAt: -1 })
      .limit(20)
      .lean({ virtuals: true });

    return {
      featured: featured.map((p) => sanitizePropertyObject(p)),
      sponsored: sponsored.map((p) => sanitizePropertyObject(p)),
      recent: recent.map((p) => sanitizePropertyObject(p)),
    };
  }

  async getPropertyById(
    propertyId: string,
    incrementView = false,
    viewer?: { id?: string; role?: string },
  ): Promise<any> {
    if (!mongoose.Types.ObjectId.isValid(propertyId)) {
      throw new BadRequestError("Invalid property ID format.");
    }

    const property = await PropertyModel.findById(propertyId).populate(
      "owner",
      OWNER_POPULATE,
    );

    if (!property) throw new NotFoundError("Property not found.");

    if (property.status !== "ACTIVE") {
      const ownerId =
        (property.owner as any)?._id?.toString?.() ||
        (property.owner as any)?.id ||
        property.owner?.toString();
      const isOwner = Boolean(viewer?.id && ownerId === viewer.id);
      const isAdmin = viewer?.role?.toUpperCase() === "ADMIN";
      if (!isOwner && !isAdmin) {
        throw new NotFoundError("Property not found.");
      }
    }

    // Increment view count asynchronously for active public listings
    if (incrementView && property.status === "ACTIVE") {
      const incremented = await PropertyModel.findByIdAndUpdate(
        propertyId,
        { $inc: { viewCount: 1 } },
        { returnDocument: 'after', projection: { viewCount: 1 } },
      );
      if (incremented) property.viewCount = incremented.viewCount;
    }

    const ownerId =
      (property.owner as any)?._id?.toString?.() ||
      (property.owner as any)?.id ||
      property.owner?.toString();
    const canViewPrivateContact = Boolean(
      viewer?.id &&
      (ownerId === viewer.id || viewer.role?.toUpperCase() === "ADMIN"),
    );
    return sanitizePropertyObject(
      property.toJSON({ virtuals: true }),
      canViewPrivateContact,
    );
  }

  async recordContact(propertyId: string): Promise<{ contactCount: number }> {
    if (!mongoose.Types.ObjectId.isValid(propertyId)) {
      throw new BadRequestError("Invalid property ID format.");
    }
    const updated = await PropertyModel.findOneAndUpdate(
      { _id: propertyId, status: "ACTIVE", isAvailable: true },
      { $inc: { contactCount: 1 } },
      { returnDocument: 'after', projection: { contactCount: 1 } },
    );
    if (!updated) throw new NotFoundError("Available property not found.");
    return { contactCount: updated.contactCount || 0 };
  }

  async getSimilarProperties(propertyId: string, limit = 6): Promise<any[]> {
    if (!mongoose.Types.ObjectId.isValid(propertyId)) {
      throw new BadRequestError("Invalid property ID format.");
    }
    const property = await PropertyModel.findById(propertyId)
      .select("propertyType listingType location.city status")
      .lean();
    if (!property || property.status !== "ACTIVE") {
      throw new NotFoundError("Property not found.");
    }

    const options = {
      city: property.location?.city,
      listingType: property.listingType,
      propertyType: property.propertyType,
      excludeId: propertyId,
      page: 1,
      limit: Math.min(12, Math.max(1, limit)),
    };
    const exactMatches = await this.getProperties(options);
    if (exactMatches.properties.length >= limit) return exactMatches.properties;

    const broaderMatches = await this.getProperties({
      ...options,
      propertyType: undefined,
    });
    const combined = [...exactMatches.properties];
    const existingIds = new Set(combined.map((item) => item.id));
    for (const item of broaderMatches.properties) {
      if (!existingIds.has(item.id)) combined.push(item);
      if (combined.length >= limit) break;
    }
    return combined;
  }

  async reportProperty(
    propertyId: string,
    reporterId: string,
    reason: string,
    description = "",
  ): Promise<any> {
    if (!mongoose.Types.ObjectId.isValid(propertyId)) {
      throw new BadRequestError("Invalid property ID format.");
    }
    const property = await PropertyModel.findById(propertyId);
    if (!property) throw new NotFoundError("Property not found.");

    const normalizedReason = (reason || "OTHER")
      .toString()
      .trim()
      .toUpperCase();
    const report = await ReportModel.findOneAndUpdate(
      {
        reporter: new mongoose.Types.ObjectId(reporterId),
        property: new mongoose.Types.ObjectId(propertyId),
      },
      {
        reason: normalizedReason,
        description: description.trim(),
        status: "PENDING",
      },
      { upsert: true, returnDocument: 'after', runValidators: true },
    );
    return report.toJSON();
  }

  async getOwnerProperties(
    ownerId: string,
    options: PropertyQueryOptions = {},
  ): Promise<any> {
    if (!mongoose.Types.ObjectId.isValid(ownerId)) {
      throw new BadRequestError("Invalid owner ID.");
    }

    const page = Math.max(1, options.page || 1);
    const limit = Math.min(100, Math.max(1, options.limit || 50));
    const skip = (page - 1) * limit;

    const filter: Record<string, any> = {
      owner: new mongoose.Types.ObjectId(ownerId),
    };

    // Owners see their own non-deleted listings unless a specific status is requested
    if (options.status) {
      filter.status = options.status.toUpperCase();
    } else {
      filter.status = { $ne: "SUSPENDED" };
    }

    const [properties, total] = await Promise.all([
      PropertyModel.find(filter)
        .populate("owner", OWNER_POPULATE)
        .sort({ createdAt: -1 })
        .skip(skip)
        .limit(limit)
        .lean({ virtuals: true }),
      PropertyModel.countDocuments(filter),
    ]);

    return {
      properties: properties.map((property) =>
        sanitizePropertyObject(property, true),
      ),
      page,
      limit,
      total,
      totalPages: Math.max(1, Math.ceil(total / limit)),
    };
  }

  async updateProperty(
    propertyId: string,
    requestUserId: string,
    requestUserRole: string,
    updates: Record<string, any>,
  ): Promise<any> {
    if (!mongoose.Types.ObjectId.isValid(propertyId)) {
      throw new BadRequestError("Invalid property ID format.");
    }

    const property = await PropertyModel.findById(propertyId);
    if (!property) throw new NotFoundError("Property not found.");

    const ownerId =
      (property.owner as any)?.toString?.() || property.owner?.toString();
    const isOwner = ownerId === requestUserId;
    const isAdmin = requestUserRole.toUpperCase() === "ADMIN";

    if (!isOwner && !isAdmin) {
      throw new ForbiddenError(
        "You are not authorized to update this property.",
      );
    }

    // Strict allowlist of mutable fields â€” prevents Mass Assignment & IDOR
    const safePatch: Record<string, any> = {};

    if (updates.title !== undefined)
      safePatch.title = String(updates.title).trim();
    if (updates.description !== undefined)
      safePatch.description = String(updates.description).trim();
    if (updates.propertyType !== undefined) {
      safePatch.propertyType = String(updates.propertyType)
        .trim()
        .toUpperCase();
    }
    if (updates.listingType !== undefined) {
      safePatch.listingType = String(updates.listingType).trim().toUpperCase();
    }
    if (updates.bedrooms !== undefined)
      safePatch.bedrooms = Number(updates.bedrooms);
    if (updates.bathrooms !== undefined)
      safePatch.bathrooms = Number(updates.bathrooms);
    if (updates.kitchens !== undefined)
      safePatch.kitchens = Number(updates.kitchens);
    if (updates.livingRooms !== undefined)
      safePatch.livingRooms = Number(updates.livingRooms);
    if (updates.floorNumber !== undefined)
      safePatch.floorNumber = Number(updates.floorNumber);
    if (updates.totalFloors !== undefined)
      safePatch.totalFloors = Number(updates.totalFloors);
    if (updates.buildingAge !== undefined)
      safePatch.buildingAge = Number(updates.buildingAge);
    if (updates.area !== undefined) safePatch.area = Number(updates.area);
    if (updates.landSize !== undefined)
      safePatch.landSize = Number(updates.landSize);
    if (Array.isArray(updates.amenities)) {
      safePatch.amenities = updates.amenities
        .map((a: any) => String(a).trim())
        .filter(Boolean);
    }
    if (updates.isFurnished !== undefined)
      safePatch.isFurnished = Boolean(updates.isFurnished);
    if (updates.furnishingStatus !== undefined) {
      const fsVal = String(updates.furnishingStatus).trim().toUpperCase();
      if (
        ["UNFURNISHED", "SEMI_FURNISHED", "FULLY_FURNISHED"].includes(fsVal)
      ) {
        safePatch.furnishingStatus = fsVal;
        if (updates.isFurnished === undefined) {
          safePatch.isFurnished = fsVal !== "UNFURNISHED";
        }
      }
    }
    if (updates.parkingAvailable !== undefined) {
      safePatch.parkingAvailable = Boolean(updates.parkingAvailable);
    }
    if (updates.videoUrl !== undefined)
      safePatch.videoUrl = String(updates.videoUrl).trim();
    if (updates.isAvailable !== undefined)
      safePatch.isAvailable = Boolean(updates.isAvailable);
    if (updates.additionalNotes !== undefined) {
      safePatch.additionalNotes = String(updates.additionalNotes).trim();
    }
    if (updates.listedByRole !== undefined) {
      const roleVal = String(updates.listedByRole).trim().toUpperCase();
      if (roleVal === "OWNER" || roleVal === "AGENT") {
        safePatch.listedByRole = roleVal;
      }
    }

    if (updates.location && typeof updates.location === "object") {
      const loc = updates.location;
      if (loc.region !== undefined)
        safePatch["location.region"] = String(loc.region).trim();
      if (loc.city !== undefined)
        safePatch["location.city"] = String(loc.city).trim();
      if (loc.subCity !== undefined)
        safePatch["location.subCity"] = String(loc.subCity).trim();
      if (loc.woreda !== undefined)
        safePatch["location.woreda"] = String(loc.woreda).trim();
      if (loc.neighborhood !== undefined)
        safePatch["location.neighborhood"] = String(loc.neighborhood).trim();
      if (loc.specificArea !== undefined)
        safePatch["location.specificArea"] = String(loc.specificArea).trim();
      if (loc.landmark !== undefined)
        safePatch["location.landmark"] = String(loc.landmark).trim();
      if (loc.address !== undefined)
        safePatch["location.address"] = String(loc.address).trim();
      if (loc.latitude !== undefined)
        safePatch["location.latitude"] =
          loc.latitude === null ? null : Number(loc.latitude);
      if (loc.longitude !== undefined)
        safePatch["location.longitude"] =
          loc.longitude === null ? null : Number(loc.longitude);
      if (loc.latitude !== undefined || loc.longitude !== undefined) {
        const latitude =
          loc.latitude === undefined
            ? property.location.latitude
            : loc.latitude;
        const longitude =
          loc.longitude === undefined
            ? property.location.longitude
            : loc.longitude;
        safePatch["location.point"] =
          latitude == null || longitude == null
            ? null
            : {
                type: "Point",
                coordinates: [Number(longitude), Number(latitude)],
              };
      }
    }

    if (updates.price && typeof updates.price === "object") {
      const pr = updates.price;
      if (pr.amount !== undefined)
        safePatch["price.amount"] = Number(pr.amount);
      if (pr.priceType !== undefined) {
        const pt = String(pr.priceType).trim().toUpperCase();
        if (["MONTHLY", "YEARLY", "DAILY", "TOTAL"].includes(pt))
          safePatch["price.priceType"] = pt;
      }
      if (pr.isNegotiable !== undefined)
        safePatch["price.isNegotiable"] = Boolean(pr.isNegotiable);
      if (pr.deposit !== undefined)
        safePatch["price.deposit"] = Number(pr.deposit);
      if (pr.advanceMonths !== undefined)
        safePatch["price.advanceMonths"] = Number(pr.advanceMonths);
      if (pr.additionalCosts !== undefined)
        safePatch["price.additionalCosts"] = Number(pr.additionalCosts);
      if (pr.additionalCostsNote !== undefined)
        safePatch["price.additionalCostsNote"] = String(
          pr.additionalCostsNote,
        ).trim();
    } else if (updates.monthlyRent !== undefined) {
      safePatch["price.amount"] = Number(updates.monthlyRent);
    }

    if (updates.contactInfo && typeof updates.contactInfo === "object") {
      const ci = updates.contactInfo;
      if (ci.fullName !== undefined)
        safePatch["contactInfo.fullName"] = String(ci.fullName).trim();
      if (ci.phoneNumber !== undefined)
        safePatch["contactInfo.phoneNumber"] = String(ci.phoneNumber).trim();
      if (ci.alternativePhone !== undefined)
        safePatch["contactInfo.alternativePhone"] = String(
          ci.alternativePhone,
        ).trim();
      if (ci.preferredContact !== undefined) {
        const pc = String(ci.preferredContact).trim().toUpperCase();
        if (pc === "PHONE" || pc === "TELEGRAM") {
          safePatch["contactInfo.preferredContact"] = pc;
        }
      }
    }

    // Owners can save drafts or submit for review; only admins can publish.
    if (updates.status !== undefined) {
      const requestedStatus = String(updates.status).trim().toUpperCase();
      if (isAdmin) {
        safePatch.status = requestedStatus;
      } else if (
        requestedStatus === "DRAFT" ||
        requestedStatus === "PENDING_REVIEW"
      ) {
        safePatch.status = requestedStatus;
      }
    }

    // Re-moderate when an owner edits core details of an already-approved (ACTIVE) listing
    const CORE_FIELDS = [
      "title",
      "description",
      "propertyType",
      "listingType",
      "images",
      "price.amount",
      "location.region",
      "location.city",
      "location.subCity",
    ];
    if (
      !isAdmin &&
      property.status === "ACTIVE" &&
      CORE_FIELDS.some((k) => k in safePatch)
    ) {
      safePatch.status = "PENDING_REVIEW";
      safePatch.verifiedBy = null;
      safePatch.verifiedAt = null;
      safePatch.verificationNote = "";
    }

    // Process new images if provided
    if (Array.isArray(updates.images)) {
      safePatch.images = await imageService.processImages(updates.images);
    }

    const updated = await PropertyModel.findByIdAndUpdate(
      propertyId,
      { $set: safePatch },
      { returnDocument: 'after', runValidators: true },
    ).populate("owner", OWNER_POPULATE);

    if (!updated) throw new AppError("Failed to update property.");

    return sanitizePropertyObject(updated.toJSON({ virtuals: true }), true);
  }

  async deleteProperty(
    propertyId: string,
    requestUserId: string,
    requestUserRole: string,
  ): Promise<void> {
    if (!mongoose.Types.ObjectId.isValid(propertyId)) {
      throw new BadRequestError("Invalid property ID format.");
    }

    const property = await PropertyModel.findById(propertyId);
    if (!property) throw new NotFoundError("Property not found.");

    const ownerId =
      (property.owner as any)?.toString?.() || property.owner?.toString();
    const isOwner = ownerId === requestUserId;
    const isAdmin = requestUserRole.toUpperCase() === "ADMIN";

    if (!isOwner && !isAdmin) {
      throw new ForbiddenError(
        "You are not authorized to delete this property.",
      );
    }

    // Soft delete â€” preserve history
    await PropertyModel.findByIdAndUpdate(propertyId, {
      status: "SUSPENDED",
      isAvailable: false,
    });
    await this.syncOwnerListingCount(ownerId);
  }

  async updateAvailability(
    propertyId: string,
    requestUserId: string,
    requestUserRole: string,
    isAvailable: boolean,
  ): Promise<any> {
    if (!mongoose.Types.ObjectId.isValid(propertyId)) {
      throw new BadRequestError("Invalid property ID format.");
    }

    const property = await PropertyModel.findById(propertyId);
    if (!property) throw new NotFoundError("Property not found.");

    if (property.status !== "ACTIVE") {
      throw new BadRequestError(
        "Only active listings can be paused or renewed.",
      );
    }

    const ownerId =
      (property.owner as any)?.toString?.() || property.owner?.toString();
    const isOwner = ownerId === requestUserId;
    const isAdmin = requestUserRole.toUpperCase() === "ADMIN";

    if (!isOwner && !isAdmin) {
      throw new ForbiddenError(
        "You are not authorized to change this property's availability.",
      );
    }

    const updates: Record<string, any> = { isAvailable };
    if (isAvailable) {
      updates.expiresAt = new Date(Date.now() + 30 * 24 * 60 * 60 * 1000);
      updates.availabilityReminderSentAt = null;
    }
    const updated = await PropertyModel.findByIdAndUpdate(propertyId, updates, {
      returnDocument: 'after',
    }).populate("owner", OWNER_POPULATE);

    return sanitizePropertyObject(updated!.toJSON({ virtuals: true }));
  }

  async updateOwnerStatus(
    propertyId: string,
    requestUserId: string,
    requestUserRole: string,
    status: string,
  ): Promise<any> {
    if (!mongoose.Types.ObjectId.isValid(propertyId)) {
      throw new BadRequestError("Invalid property ID format.");
    }

    const normalizedStatus = status.trim().toUpperCase();
    if (
      !["DRAFT", "PENDING_REVIEW", "RENTED", "SOLD"].includes(normalizedStatus)
    ) {
      throw new BadRequestError(
        "Status must be DRAFT, PENDING_REVIEW, RENTED, or SOLD.",
      );
    }

    const property = await PropertyModel.findById(propertyId);
    if (!property) throw new NotFoundError("Property not found.");
    const ownerId = property.owner?.toString?.() || "";
    const isOwner = ownerId === requestUserId;
    const isAdmin = requestUserRole.toUpperCase() === "ADMIN";
    if (!isOwner && !isAdmin) {
      throw new ForbiddenError(
        "You are not authorized to change this property's status.",
      );
    }

    const updated = await PropertyModel.findByIdAndUpdate(
      propertyId,
      {
        status: normalizedStatus,
        ...(normalizedStatus === "RENTED" || normalizedStatus === "SOLD"
          ? { isAvailable: false }
          : {}),
        ...(normalizedStatus === "PENDING_REVIEW"
          ? { verifiedBy: null, verifiedAt: null, verificationNote: "" }
          : {}),
      },
      { returnDocument: 'after', runValidators: true },
    ).populate("owner", OWNER_POPULATE);

    if (!updated) throw new NotFoundError("Property not found.");
    return sanitizePropertyObject(updated.toJSON({ virtuals: true }), true);
  }

  async processListingLifecycle(now = new Date()): Promise<void> {
    await PropertyModel.updateMany(
      { status: "ACTIVE", expiresAt: { $lte: now } },
      { status: "EXPIRED", isAvailable: false },
    );

    const reminderCutoff = new Date(now.getTime() + 5 * 24 * 60 * 60 * 1000);
    const dueListings = await PropertyModel.find({
      status: "ACTIVE",
      isAvailable: true,
      expiresAt: { $gt: now, $lte: reminderCutoff },
      availabilityReminderSentAt: null,
    })
      .select("_id owner title expiresAt")
      .lean();

    const { createNotification } = await import("../models/notification.model");
    for (const listing of dueListings) {
      const claimed = await PropertyModel.updateOne(
        { _id: listing._id, availabilityReminderSentAt: null },
        { availabilityReminderSentAt: now },
      );
      if (claimed.modifiedCount === 0) continue;
      await createNotification({
        userId: listing.owner,
        type: "SYSTEM",
        title: "Is your listing still available?",
        body: `Please confirm whether "${listing.title}" is still available before it expires.`,
        referenceId: listing._id.toString(),
        referenceType: "Property",
      });
    }
  }
}

export const propertyService = new PropertyService();
