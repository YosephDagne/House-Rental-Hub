import { Request, Response, NextFunction } from "express";
import { PROPERTY_TYPES, LISTING_TYPES } from "../models/property.model";

const ETHIOPIAN_PHONE_RE = /^(\+251|0)(9|7)\d{8}$/;

function isValidEthiopianPhone(value: unknown): boolean {
  if (typeof value !== "string") return false;
  const compact = value.replace(/[\s\-()]/g, "").trim();
  return ETHIOPIAN_PHONE_RE.test(compact);
}

export function validateCreateProperty(
  req: Request,
  res: Response,
  next: NextFunction,
): void {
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
    totalFloors,
    floorNumber,
    area,
    amenities,
    images,
    videoUrl,
    status,
    contactInfo,
  } = req.body;

  const requestedStatus = (status || "ACTIVE")
    .toString()
    .trim()
    .toUpperCase();
  const isDraft = requestedStatus === "DRAFT";

  if (
    !isDraft &&
    requestedStatus !== "ACTIVE" &&
    requestedStatus !== "PENDING_REVIEW"
  ) {
    res.status(400).json({
      success: false,
      message:
        "Status must be ACTIVE, PENDING_REVIEW, or DRAFT when creating a listing.",
      errors: ["Invalid status"],
    });
    return;
  }

  const minTitleLen = isDraft ? 3 : 5;
  if (
    !title ||
    typeof title !== "string" ||
    title.trim().length < minTitleLen
  ) {
    res.status(400).json({
      success: false,
      message: `Title is required and must be at least ${minTitleLen} characters.`,
      errors: ["Invalid title"],
    });
    return;
  }

  if (
    !isDraft &&
    (!description ||
      typeof description !== "string" ||
      description.trim().length < 10)
  ) {
    res.status(400).json({
      success: false,
      message: "Description is required and must be at least 10 characters.",
      errors: ["Invalid description"],
    });
    return;
  }

  const normalizedType = (propertyType || "").toString().trim().toUpperCase();
  if (!PROPERTY_TYPES.includes(normalizedType as any)) {
    res.status(400).json({
      success: false,
      message: `Property type must be one of: ${PROPERTY_TYPES.join(", ")}.`,
      errors: ["Invalid propertyType"],
    });
    return;
  }

  if (listingType) {
    const normalizedListing = (listingType || "")
      .toString()
      .trim()
      .toUpperCase();
    if (!LISTING_TYPES.includes(normalizedListing as any)) {
      res.status(400).json({
        success: false,
        message: `Listing type must be one of: ${LISTING_TYPES.join(", ")}.`,
        errors: ["Invalid listingType"],
      });
      return;
    }
    req.body.listingType = normalizedListing;
  }

  const rawAmount = price?.amount ?? monthlyRent ?? 0;
  const amount = Number(rawAmount);
  if (isNaN(amount) || (!isDraft && amount <= 0) || (isDraft && amount < 0)) {
    res.status(400).json({
      success: false,
      message: isDraft
        ? "Price cannot be negative."
        : "Price must be a number greater than 0.",
      errors: ["Invalid price"],
    });
    return;
  }

  if (price?.priceType !== undefined) {
    const priceType = String(price.priceType).toUpperCase();
    const allowed =
      listingType?.toUpperCase() === "SALE" ? ["TOTAL"] : ["MONTHLY", "YEARLY"];
    if (!allowed.includes(priceType)) {
      res
        .status(400)
        .json({
          success: false,
          message: "Invalid price period.",
          errors: ["Invalid priceType"],
        });
      return;
    }
  }

  if (
    price?.advanceMonths !== undefined &&
    (!Number.isInteger(Number(price.advanceMonths)) ||
      Number(price.advanceMonths) < 1 ||
      Number(price.advanceMonths) > 24)
  ) {
    res
      .status(400)
      .json({
        success: false,
        message: "Advance months must be between 1 and 24.",
        errors: ["Invalid advanceMonths"],
      });
    return;
  }

  if (!location || typeof location !== "object") {
    res
      .status(400)
      .json({
        success: false,
        message: "Location is required.",
        errors: ["Missing location"],
      });
    return;
  }

  if (
    !location.region ||
    typeof location.region !== "string" ||
    !location.region.trim()
  ) {
    res
      .status(400)
      .json({
        success: false,
        message: "Location region is required.",
        errors: ["Missing region"],
      });
    return;
  }

  if (
    !location.city ||
    typeof location.city !== "string" ||
    !location.city.trim()
  ) {
    res
      .status(400)
      .json({
        success: false,
        message: "Location city is required.",
        errors: ["Missing city"],
      });
    return;
  }

  const bedsNum = bedrooms !== undefined ? Number(bedrooms) : 0;
  if (isNaN(bedsNum) || bedsNum < 0) {
    res
      .status(400)
      .json({
        success: false,
        message: "Bedrooms must be 0 or more.",
        errors: ["Invalid bedrooms"],
      });
    return;
  }

  const bathsNum = bathrooms !== undefined ? Number(bathrooms) : 0;
  if (isNaN(bathsNum) || bathsNum < 0) {
    res
      .status(400)
      .json({
        success: false,
        message: "Bathrooms must be 0 or more.",
        errors: ["Invalid bathrooms"],
      });
    return;
  }

  const areaNum = area !== undefined ? Number(area) : 0;
  if (
    isNaN(areaNum) ||
    (!isDraft && areaNum <= 0) ||
    (isDraft && areaNum < 0)
  ) {
    res.status(400).json({
      success: false,
      message: isDraft
        ? "Area cannot be negative."
        : "Area must be greater than 0.",
      errors: ["Invalid area"],
    });
    return;
  }

  if (
    totalFloors !== undefined &&
    totalFloors !== null &&
    (isNaN(Number(totalFloors)) || Number(totalFloors) < 0)
  ) {
    res
      .status(400)
      .json({
        success: false,
        message: "Total floors must be 0 or more.",
        errors: ["Invalid totalFloors"],
      });
    return;
  }

  if (
    floorNumber !== undefined &&
    floorNumber !== null &&
    isNaN(Number(floorNumber))
  ) {
    res
      .status(400)
      .json({
        success: false,
        message: "Floor number must be a valid number.",
        errors: ["Invalid floorNumber"],
      });
    return;
  }

  if (contactInfo && typeof contactInfo === "object") {
    if (
      !isDraft &&
      contactInfo.phoneNumber &&
      !isValidEthiopianPhone(contactInfo.phoneNumber)
    ) {
      res.status(400).json({
        success: false,
        message:
          "Contact phone number must be a valid Ethiopian number (+2519... or 09...).",
        errors: ["Invalid contact phoneNumber"],
      });
      return;
    }
    if (
      contactInfo.alternativePhone &&
      String(contactInfo.alternativePhone).trim() !== "" &&
      !isValidEthiopianPhone(contactInfo.alternativePhone)
    ) {
      res.status(400).json({
        success: false,
        message:
          "Alternative phone number must be a valid Ethiopian number (+2519... or 09...).",
        errors: ["Invalid alternativePhone"],
      });
      return;
    }
  }

  if (amenities && !Array.isArray(amenities)) {
    res
      .status(400)
      .json({
        success: false,
        message: "Amenities must be an array.",
        errors: ["Invalid amenities"],
      });
    return;
  }

  if (images && !Array.isArray(images)) {
    res
      .status(400)
      .json({
        success: false,
        message: "Images must be an array.",
        errors: ["Invalid images"],
      });
    return;
  }
  if (Array.isArray(images) && images.length > 10) {
    res
      .status(400)
      .json({
        success: false,
        message: "A listing can include at most 10 images.",
        errors: ["Too many images"],
      });
    return;
  }

  // Normalize
  req.body.title = title.trim();
  req.body.description =
    typeof description === "string" ? description.trim() : "";
  req.body.propertyType = normalizedType;
  req.body.monthlyRent = amount;
  req.body.bedrooms = bedsNum;
  req.body.bathrooms = bathsNum;
  req.body.area = areaNum;
  req.body.status = requestedStatus;
  if (videoUrl !== undefined) {
    req.body.videoUrl = (videoUrl || "").toString().trim();
  }

  next();
}

export function validateUpdateProperty(
  req: Request,
  res: Response,
  next: NextFunction,
): void {
  const {
    title,
    description,
    propertyType,
    listingType,
    price,
    monthlyRent,
    bedrooms,
    bathrooms,
    area,
    amenities,
    images,
    location,
    videoUrl,
    status,
    contactInfo,
  } = req.body;

  const isDraft = status?.toString().trim().toUpperCase() === "DRAFT";

  if (title !== undefined) {
    const minLen = isDraft ? 3 : 5;
    if (typeof title !== "string" || title.trim().length < minLen) {
      res
        .status(400)
        .json({
          success: false,
          message: `Title must be at least ${minLen} characters.`,
          errors: ["Invalid title"],
        });
      return;
    }
    req.body.title = title.trim();
  }

  if (description !== undefined && !isDraft) {
    if (typeof description !== "string" || description.trim().length < 10) {
      res
        .status(400)
        .json({
          success: false,
          message: "Description must be at least 10 characters.",
          errors: ["Invalid description"],
        });
      return;
    }
    req.body.description = description.trim();
  } else if (typeof description === "string") {
    req.body.description = description.trim();
  }

  if (propertyType !== undefined) {
    const normalizedType = (propertyType || "").toString().trim().toUpperCase();
    if (!PROPERTY_TYPES.includes(normalizedType as any)) {
      res
        .status(400)
        .json({
          success: false,
          message: `Property type must be one of: ${PROPERTY_TYPES.join(", ")}.`,
          errors: ["Invalid propertyType"],
        });
      return;
    }
    req.body.propertyType = normalizedType;
  }

  if (listingType !== undefined) {
    const normalizedListing = (listingType || "")
      .toString()
      .trim()
      .toUpperCase();
    if (!LISTING_TYPES.includes(normalizedListing as any)) {
      res
        .status(400)
        .json({
          success: false,
          message: `Listing type must be one of: ${LISTING_TYPES.join(", ")}.`,
          errors: ["Invalid listingType"],
        });
      return;
    }
    req.body.listingType = normalizedListing;
  }

  const rawAmount = price?.amount ?? monthlyRent;
  if (rawAmount !== undefined) {
    const amount = Number(rawAmount);
    if (isNaN(amount) || (!isDraft && amount <= 0) || (isDraft && amount < 0)) {
      res
        .status(400)
        .json({
          success: false,
          message: "Price must be a valid positive number.",
          errors: ["Invalid price"],
        });
      return;
    }
    req.body.monthlyRent = amount;
  }

  if (bedrooms !== undefined) {
    const bedsNum = Number(bedrooms);
    if (isNaN(bedsNum) || bedsNum < 0) {
      res
        .status(400)
        .json({
          success: false,
          message: "Bedrooms must be 0 or more.",
          errors: ["Invalid bedrooms"],
        });
      return;
    }
    req.body.bedrooms = bedsNum;
  }

  if (bathrooms !== undefined) {
    const bathsNum = Number(bathrooms);
    if (isNaN(bathsNum) || bathsNum < 0) {
      res
        .status(400)
        .json({
          success: false,
          message: "Bathrooms must be 0 or more.",
          errors: ["Invalid bathrooms"],
        });
      return;
    }
    req.body.bathrooms = bathsNum;
  }

  if (area !== undefined) {
    const areaNum = Number(area);
    if (
      isNaN(areaNum) ||
      (!isDraft && areaNum <= 0) ||
      (isDraft && areaNum < 0)
    ) {
      res
        .status(400)
        .json({
          success: false,
          message: "Area must be greater than 0.",
          errors: ["Invalid area"],
        });
      return;
    }
    req.body.area = areaNum;
  }

  if (contactInfo && typeof contactInfo === "object") {
    if (
      contactInfo.phoneNumber &&
      !isValidEthiopianPhone(contactInfo.phoneNumber)
    ) {
      res.status(400).json({
        success: false,
        message: "Contact phone number must be a valid Ethiopian number.",
        errors: ["Invalid contact phoneNumber"],
      });
      return;
    }
    if (
      contactInfo.alternativePhone &&
      String(contactInfo.alternativePhone).trim() !== "" &&
      !isValidEthiopianPhone(contactInfo.alternativePhone)
    ) {
      res.status(400).json({
        success: false,
        message: "Alternative phone number must be a valid Ethiopian number.",
        errors: ["Invalid alternativePhone"],
      });
      return;
    }
  }

  if (amenities !== undefined && !Array.isArray(amenities)) {
    res
      .status(400)
      .json({
        success: false,
        message: "Amenities must be an array.",
        errors: ["Invalid amenities"],
      });
    return;
  }

  if (images !== undefined && !Array.isArray(images)) {
    res
      .status(400)
      .json({
        success: false,
        message: "Images must be an array.",
        errors: ["Invalid images"],
      });
    return;
  }
  if (Array.isArray(images) && images.length > 10) {
    res
      .status(400)
      .json({
        success: false,
        message: "A listing can include at most 10 images.",
        errors: ["Too many images"],
      });
    return;
  }

  if (location !== undefined) {
    if (typeof location !== "object") {
      res
        .status(400)
        .json({
          success: false,
          message: "Location must be an object.",
          errors: ["Invalid location"],
        });
      return;
    }
    if (
      location.city !== undefined &&
      (!location.city || !location.city.trim())
    ) {
      res
        .status(400)
        .json({
          success: false,
          message: "City cannot be empty.",
          errors: ["Invalid city"],
        });
      return;
    }
    if (
      location.region !== undefined &&
      (!location.region || !location.region.trim())
    ) {
      res
        .status(400)
        .json({
          success: false,
          message: "Region cannot be empty.",
          errors: ["Invalid region"],
        });
      return;
    }
  }

  if (videoUrl !== undefined) {
    req.body.videoUrl = (videoUrl || "").toString().trim();
  }

  next();
}

const REPORT_REASONS = new Set([
  "FRAUD",
  "DUPLICATE_LISTING",
  "INCORRECT_INFO",
  "FAKE_PROPERTY",
  "INAPPROPRIATE_CONTENT",
  "WRONG_PRICE",
  "ALREADY_SOLD_RENTED",
  "OTHER",
]);

export function validateReportProperty(
  req: Request,
  res: Response,
  next: NextFunction,
): void {
  const { reason, description } = req.body;
  const normalizedReason = (reason || "").toString().trim().toUpperCase();

  if (!REPORT_REASONS.has(normalizedReason)) {
    res.status(400).json({
      success: false,
      message: "Please select a valid report reason.",
      errors: ["Invalid report reason"],
    });
    return;
  }

  if (description !== undefined && String(description).length > 1000) {
    res.status(400).json({
      success: false,
      message: "Report description must not exceed 1000 characters.",
      errors: ["Description too long"],
    });
    return;
  }

  req.body.reason = normalizedReason;
  req.body.description =
    typeof description === "string" ? description.trim() : "";
  next();
}
