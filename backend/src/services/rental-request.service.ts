import mongoose from "mongoose";
import {
  RentalRequestModel,
  RentalRequestStatus,
} from "../models/rental-request.model";
import { PROPERTY_TYPES } from "../models/property.model";
import { normalizeEthiopianPhone } from "../validators/auth.validator";
import {
  BadRequestError,
  ForbiddenError,
  NotFoundError,
} from "../utils/errors";
import { escapeRegex } from "../utils/regex";

const USER_FIELDS = "fullName phone email profileImage role isIdentityVerified";

function sanitizeRentalRequest(doc: any) {
  const plain = typeof doc.toJSON === "function" ? doc.toJSON() : { ...doc };
  if (!plain.id && plain._id) plain.id = plain._id.toString();
  delete plain._id;
  delete plain.__v;
  if (plain.user && typeof plain.user === "object") {
    if (!plain.user.id && plain.user._id) {
      plain.user.id = plain.user._id.toString();
    }
    delete plain.user._id;
    delete plain.user.password;
  }
  return plain;
}

export class RentalRequestService {
  async createRequest(
    userId: string,
    data: {
      title: string;
      description: string;
      propertyType?: string;
      city: string;
      subCity?: string;
      minBudget?: number;
      maxBudget: number;
      bedrooms?: number;
      moveInDate?: string;
      contactPhone: string;
    },
  ) {
    if (!data.title || data.title.trim().length < 3) {
      throw new BadRequestError("Title must be at least 3 characters.");
    }
    if (!data.description || data.description.trim().length < 5) {
      throw new BadRequestError("Description must be at least 5 characters.");
    }
    if (!data.city || data.city.trim().length < 2) {
      throw new BadRequestError("City is required.");
    }

    const maxBudget = Number(data.maxBudget);
    const minBudget = Number(data.minBudget || 0);
    if (!Number.isFinite(maxBudget) || maxBudget <= 0) {
      throw new BadRequestError("Maximum budget must be greater than 0.");
    }
    if (!Number.isFinite(minBudget) || minBudget < 0 || minBudget > maxBudget) {
      throw new BadRequestError("Invalid budget range.");
    }

    const normalizedPhone = normalizeEthiopianPhone(data.contactPhone);
    if (!normalizedPhone) {
      throw new BadRequestError(
        "A valid Ethiopian phone number is required.",
      );
    }

    const normalizedType = (data.propertyType || "APARTMENT")
      .toString()
      .toUpperCase();
    const safeType = PROPERTY_TYPES.includes(normalizedType as any)
      ? normalizedType
      : "APARTMENT";

    const created = await RentalRequestModel.create({
      user: new mongoose.Types.ObjectId(userId),
      title: data.title.trim(),
      description: data.description.trim(),
      propertyType: safeType,
      city: data.city.trim(),
      subCity: (data.subCity || "").trim(),
      minBudget,
      maxBudget,
      currency: "ETB",
      bedrooms: Math.max(0, Number(data.bedrooms || 0)),
      moveInDate: data.moveInDate ? new Date(data.moveInDate) : null,
      contactPhone: normalizedPhone,
      status: "ACTIVE",
    });

    await created.populate("user", USER_FIELDS);
    return sanitizeRentalRequest(created);
  }

  async getRequests(options: {
    page?: number;
    limit?: number;
    city?: string;
    propertyType?: string;
    maxBudget?: number;
    status?: string;
    search?: string;
    mine?: boolean;
    userId?: string;
  }) {
    const page = Math.max(1, options.page || 1);
    const limit = Math.min(50, Math.max(1, options.limit || 20));
    const skip = (page - 1) * limit;

    const filter: Record<string, any> = {};

    if (options.mine && options.userId) {
      filter.user = new mongoose.Types.ObjectId(options.userId);
      if (options.status) {
        filter.status = options.status.toUpperCase();
      }
    } else {
      filter.status = options.status
        ? options.status.toUpperCase()
        : "ACTIVE";
    }

    if (options.city?.trim()) {
      const re = { $regex: escapeRegex(options.city.trim()), $options: "i" };
      filter.$or = [{ city: re }, { subCity: re }];
    }

    if (options.propertyType?.trim()) {
      filter.propertyType = options.propertyType.trim().toUpperCase();
    }

    if (
      options.maxBudget !== undefined &&
      Number.isFinite(Number(options.maxBudget)) &&
      Number(options.maxBudget) > 0
    ) {
      filter.maxBudget = { $lte: Number(options.maxBudget) };
    }

    if (options.search?.trim()) {
      const re = { $regex: escapeRegex(options.search.trim()), $options: "i" };
      const searchCond = [
        { title: re },
        { description: re },
        { city: re },
        { subCity: re },
      ];
      if (filter.$or) {
        filter.$and = [{ $or: filter.$or }, { $or: searchCond }];
        delete filter.$or;
      } else {
        filter.$or = searchCond;
      }
    }

    const [requests, total] = await Promise.all([
      RentalRequestModel.find(filter)
        .populate("user", USER_FIELDS)
        .sort({ createdAt: -1 })
        .skip(skip)
        .limit(limit)
        .lean({ virtuals: true }),
      RentalRequestModel.countDocuments(filter),
    ]);

    return {
      requests: requests.map(sanitizeRentalRequest),
      page,
      limit,
      total,
      totalPages: Math.max(1, Math.ceil(total / limit)),
    };
  }

  async updateStatus(
    requestId: string,
    userId: string,
    userRole: string,
    status: string,
  ) {
    if (!mongoose.Types.ObjectId.isValid(requestId)) {
      throw new BadRequestError("Invalid rental request ID.");
    }

    const normalized = (status || "").toUpperCase() as RentalRequestStatus;
    if (!["ACTIVE", "FULFILLED", "CANCELLED"].includes(normalized)) {
      throw new BadRequestError(
        "Status must be ACTIVE, FULFILLED, or CANCELLED.",
      );
    }

    const doc = await RentalRequestModel.findById(requestId);
    if (!doc) throw new NotFoundError("Rental request not found.");

    if (
      doc.user.toString() !== userId &&
      (userRole || "").toUpperCase() !== "ADMIN"
    ) {
      throw new ForbiddenError(
        "You can only update your own rental requests.",
      );
    }

    doc.status = normalized;
    await doc.save();
    await doc.populate("user", USER_FIELDS);
    return sanitizeRentalRequest(doc);
  }

  async deleteRequest(requestId: string, userId: string, userRole: string) {
    if (!mongoose.Types.ObjectId.isValid(requestId)) {
      throw new BadRequestError("Invalid rental request ID.");
    }

    const doc = await RentalRequestModel.findById(requestId);
    if (!doc) throw new NotFoundError("Rental request not found.");

    if (
      doc.user.toString() !== userId &&
      (userRole || "").toUpperCase() !== "ADMIN"
    ) {
      throw new ForbiddenError(
        "You can only delete your own rental requests.",
      );
    }

    await RentalRequestModel.deleteOne({ _id: doc._id });
  }
}

export const rentalRequestService = new RentalRequestService();
