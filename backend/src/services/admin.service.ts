import mongoose from "mongoose";
import { UserModel, USER_ROLES } from "../models/user.model";
import { PropertyModel } from "../models/property.model";
import { ReportModel } from "../models/report.model";
import { InquiryModel, INQUIRY_STATUSES } from "../models/inquiry.model";
import { RentalRequestModel } from "../models/rental-request.model";
import { AgentApplicationModel } from "../models/agent-application.model";
import { AdminAuditLogModel } from "../models/admin-audit-log.model";
import { LocationModel } from "../models/location.model";
import { AmenityModel } from "../models/amenity.model";
import { NotificationModel, createNotification } from "../models/notification.model";
import { NotFoundError, BadRequestError, ConflictError } from "../utils/errors";
import { escapeRegex } from "../utils/regex";
import { agentApplicationService } from "./agent-application.service";

export class AdminService {
  async getDashboardStats(): Promise<any> {
    const [
      totalUsers,
      totalProperties,
      activeProperties,
      pendingProperties,
      rejectedProperties,
      totalInquiries,
      totalReports,
      pendingReports,
      totalAgentApplications,
      pendingAgentApplications,
      totalRentalRequests,
      activeRentalRequests,
      usersByRole,
      propertiesByType,
      propertiesByCity,
      recentActivities,
    ] = await Promise.all([
      UserModel.countDocuments({ isActive: true }),
      PropertyModel.countDocuments(),
      PropertyModel.countDocuments({ status: "ACTIVE" }),
      PropertyModel.countDocuments({ status: "PENDING_REVIEW" }),
      PropertyModel.countDocuments({ status: "REJECTED" }),
      InquiryModel.countDocuments(),
      ReportModel.countDocuments(),
      ReportModel.countDocuments({ status: "PENDING" }),
      AgentApplicationModel.countDocuments(),
      AgentApplicationModel.countDocuments({ status: "PENDING" }),
      RentalRequestModel.countDocuments(),
      RentalRequestModel.countDocuments({ status: "ACTIVE" }),
      UserModel.aggregate([
        { $group: { _id: "$role", count: { $sum: 1 } } },
        { $sort: { _id: 1 } },
      ]),
      PropertyModel.aggregate([
        { $match: { status: "ACTIVE" } },
        { $group: { _id: "$propertyType", count: { $sum: 1 } } },
        { $sort: { count: -1 } },
        { $limit: 8 },
      ]),
      PropertyModel.aggregate([
        { $match: { status: "ACTIVE" } },
        { $group: { _id: "$location.city", count: { $sum: 1 } } },
        { $sort: { count: -1 } },
        { $limit: 10 },
      ]),
      AdminAuditLogModel.find()
        .sort({ createdAt: -1 })
        .limit(8)
        .populate("adminId", "fullName role")
        .lean(),
    ]);

    return {
      users: {
        total: totalUsers,
        byRole: usersByRole.reduce((acc: any, r: any) => {
          acc[r._id] = r.count;
          return acc;
        }, {}),
      },
      properties: {
        total: totalProperties,
        active: activeProperties,
        pendingReview: pendingProperties,
        rejected: rejectedProperties,
        byType: propertiesByType,
        topCities: propertiesByCity,
      },
      agentApplications: {
        total: totalAgentApplications,
        pending: pendingAgentApplications,
      },
      rentalRequests: {
        total: totalRentalRequests,
        active: activeRentalRequests,
      },
      inquiries: { total: totalInquiries },
      reports: { total: totalReports, pending: pendingReports },
      recentActivities,
    };
  }

  async getUsers(
    options: {
      page?: number;
      limit?: number;
      role?: string;
      search?: string;
      isActive?: boolean;
    } = {},
  ): Promise<any> {
    const page = Math.max(1, options.page || 1);
    const limit = Math.min(100, Math.max(1, options.limit || 20));
    const skip = (page - 1) * limit;

    const filter: any = {};
    if (options.role) filter.role = options.role.toUpperCase();
    if (options.isActive !== undefined) filter.isActive = options.isActive;
    if (options.search?.trim()) {
      const searchRe = {
        $regex: escapeRegex(options.search.trim()),
        $options: "i",
      };
      filter.$or = [
        { fullName: searchRe },
        { email: searchRe },
        { phone: searchRe },
      ];
    }

    const [users, total] = await Promise.all([
      UserModel.find(filter)
        .select("-password -passwordResetToken -passwordResetExpires")
        .sort({ createdAt: -1 })
        .skip(skip)
        .limit(limit)
        .lean({ virtuals: true }),
      UserModel.countDocuments(filter),
    ]);

    return { users, total, page, limit, totalPages: Math.ceil(total / limit) };
  }

  async updateUser(
    adminId: string,
    targetUserId: string,
    updates: {
      isActive?: boolean;
      isVerified?: boolean;
      isIdentityVerified?: boolean;
      role?: string;
    },
  ): Promise<any> {
    if (!mongoose.Types.ObjectId.isValid(targetUserId)) {
      throw new BadRequestError("Invalid user ID.");
    }

    const user = await UserModel.findById(targetUserId);
    if (!user) throw new NotFoundError("User not found.");

    if (targetUserId === adminId && updates.isActive === false) {
      throw new BadRequestError(
        "Administrators cannot deactivate their own account.",
      );
    }

    const patch: any = {};
    if (updates.isActive !== undefined)
      patch.isActive = Boolean(updates.isActive);
    if (updates.isVerified !== undefined)
      patch.isVerified = Boolean(updates.isVerified);
    if (updates.isIdentityVerified !== undefined) {
      patch.isIdentityVerified = Boolean(updates.isIdentityVerified);
    }
    if (updates.role !== undefined) {
      const normalizedRole = updates.role.toString().trim().toUpperCase();
      if (!USER_ROLES.includes(normalizedRole as any)) {
        throw new BadRequestError(
          `Role must be one of: ${USER_ROLES.join(", ")}.`,
        );
      }
      if (targetUserId === adminId && normalizedRole !== "ADMIN") {
        throw new BadRequestError(
          "You cannot remove your own ADMIN privileges.",
        );
      }
      patch.role = normalizedRole;
    }

    const updated = await UserModel.findByIdAndUpdate(targetUserId, patch, {
      returnDocument: 'after',
    }).select("-password");

    if (updates.isVerified === true) {
      await createNotification({
        userId: targetUserId,
        type: "ACCOUNT_VERIFIED",
        title: "Account Verified",
        body: "Your account has been verified by our team.",
        referenceType: "User",
      });
    }

    return updated;
  }

  async verifyProperty(
    adminId: string,
    propertyId: string,
    action: "APPROVE" | "REJECT",
    note?: string,
  ): Promise<any> {
    if (!mongoose.Types.ObjectId.isValid(propertyId)) {
      throw new BadRequestError("Invalid property ID.");
    }

    const property = await PropertyModel.findById(propertyId);
    if (!property) throw new NotFoundError("Property not found.");

    const trimmedNote = (note || "").trim();
    if (action === "REJECT" && !trimmedNote) {
      throw new BadRequestError("A rejection reason is required.");
    }

    const newStatus = action === "APPROVE" ? "ACTIVE" : "REJECTED";
    const statusChanged = property.status !== newStatus;
    const ownerId =
      (property.owner as any)?.toString?.() || property.owner?.toString();

    const updated = await PropertyModel.findByIdAndUpdate(
      propertyId,
      {
        status: newStatus,
        verificationNote: action === "REJECT" ? trimmedNote : trimmedNote || "",
        verifiedBy: adminId,
        verifiedAt: new Date(),
        expiresAt:
          action === "APPROVE"
            ? new Date(Date.now() + 30 * 24 * 60 * 60 * 1000)
            : null,
        availabilityReminderSentAt: null,
      },
      { returnDocument: 'after' },
    );

    // Avoid duplicate notifications if admin repeats the same action
    if (statusChanged) {
      await createNotification({
        userId: ownerId,
        type: action === "APPROVE" ? "PROPERTY_APPROVED" : "PROPERTY_REJECTED",
        title: action === "APPROVE" ? "Property Approved" : "Property Rejected",
        body:
          action === "APPROVE"
            ? `Your property "${property.title}" has been approved and is now live.`
            : `Your property "${property.title}" was not approved. Reason: ${trimmedNote}`,
        referenceId: propertyId,
        referenceType: "Property",
      });
    }

    return updated;
  }

  async getAllProperties(
    options: {
      page?: number;
      limit?: number;
      status?: string;
      city?: string;
      search?: string;
    } = {},
  ): Promise<any> {
    const page = Math.max(1, options.page || 1);
    const limit = Math.min(100, Math.max(1, options.limit || 20));
    const skip = (page - 1) * limit;

    const filter: any = {};
    if (options.status) filter.status = options.status.toUpperCase();
    if (options.city?.trim()) {
      filter["location.city"] = {
        $regex: escapeRegex(options.city.trim()),
        $options: "i",
      };
    }
    if (options.search?.trim()) {
      const re = { $regex: escapeRegex(options.search.trim()), $options: "i" };
      filter.$or = [{ title: re }, { description: re }, { "location.city": re }, { "location.subCity": re }];
    }

    const [properties, total] = await Promise.all([
      PropertyModel.find(filter)
        .populate("owner", "fullName email phone")
        .sort({ createdAt: -1 })
        .skip(skip)
        .limit(limit)
        .lean({ virtuals: true }),
      PropertyModel.countDocuments(filter),
    ]);

    return {
      properties,
      total,
      page,
      limit,
      totalPages: Math.ceil(total / limit),
    };
  }

  async getReports(
    options: { page?: number; limit?: number; status?: string } = {},
  ): Promise<any> {
    const page = Math.max(1, options.page || 1);
    const limit = Math.min(100, Math.max(1, options.limit || 20));
    const skip = (page - 1) * limit;

    const filter: any = {};
    if (options.status) filter.status = options.status.toUpperCase();

    const [reports, total] = await Promise.all([
      ReportModel.find(filter)
        .populate("reporter", "fullName email")
        .populate("property", "title location status")
        .sort({ createdAt: -1 })
        .skip(skip)
        .limit(limit)
        .lean({ virtuals: true }),
      ReportModel.countDocuments(filter),
    ]);

    return {
      reports,
      total,
      page,
      limit,
      totalPages: Math.ceil(total / limit),
    };
  }

  async updatePropertyPromotion(
    propertyId: string,
    updates: { isFeatured?: boolean; isSponsored?: boolean },
  ): Promise<any> {
    if (!mongoose.Types.ObjectId.isValid(propertyId)) {
      throw new BadRequestError("Invalid property ID.");
    }
    const patch: Record<string, boolean> = {};
    if (typeof updates.isFeatured === "boolean") {
      patch.isFeatured = updates.isFeatured;
    }
    if (typeof updates.isSponsored === "boolean") {
      patch.isSponsored = updates.isSponsored;
    }
    if (Object.keys(patch).length === 0) {
      throw new BadRequestError(
        "Provide isFeatured or isSponsored boolean value.",
      );
    }
    const updated = await PropertyModel.findByIdAndUpdate(propertyId, patch, {
      returnDocument: 'after',
    });
    if (!updated) throw new NotFoundError("Property not found.");
    return updated.toJSON({ virtuals: true });
  }

  async getAgentApplications(options: {
    page?: number;
    limit?: number;
    status?: string;
  }) {
    return agentApplicationService.listApplications(options);
  }

  async reviewAgentApplication(
    adminId: string,
    applicationId: string,
    action: "APPROVE" | "REJECT",
    note?: string,
  ) {
    return agentApplicationService.reviewApplication(
      adminId,
      applicationId,
      action,
      note || "",
    );
  }

  async handleReport(
    adminId: string,
    reportId: string,
    action: "RESOLVED" | "DISMISSED",
    notes?: string,
    suspendProperty = false,
  ): Promise<any> {
    if (!mongoose.Types.ObjectId.isValid(reportId)) {
      throw new BadRequestError("Invalid report ID.");
    }

    const report = await ReportModel.findById(reportId);
    if (!report) throw new NotFoundError("Report not found.");

    const updated = await ReportModel.findByIdAndUpdate(
      reportId,
      {
        status: action,
        adminNotes: notes || "",
        reviewedBy: adminId,
        reviewedAt: new Date(),
      },
      { returnDocument: 'after' },
    );

    if (action === "RESOLVED" && suspendProperty && report.property) {
      await PropertyModel.findByIdAndUpdate(report.property, {
        status: "SUSPENDED",
        isAvailable: false,
        verificationNote: notes || "Suspended after user report review.",
      });
    }

    return updated;
  }

  // â”€â”€ Admin Property Edit â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  async updateProperty(
    propertyId: string,
    updates: {
      title?: string;
      description?: string;
      status?: string;
      priceAmount?: number;
      bedrooms?: number;
      bathrooms?: number;
      area?: number;
      isAvailable?: boolean;
      verificationNote?: string;
    },
  ): Promise<any> {
    if (!mongoose.Types.ObjectId.isValid(propertyId)) {
      throw new BadRequestError("Invalid property ID.");
    }
    const existing = await PropertyModel.findById(propertyId);
    if (!existing) throw new NotFoundError("Property not found.");

    const allowedStatuses = new Set([
      "ACTIVE",
      "DRAFT",
      "PENDING_REVIEW",
      "REJECTED",
      "INACTIVE",
      "RENTED",
      "SOLD",
      "EXPIRED",
      "SUSPENDED",
    ]);

    const patch: Record<string, any> = {};
    if (typeof updates.title === "string" && updates.title.trim()) {
      patch.title = updates.title.trim();
    }
    if (typeof updates.description === "string") {
      patch.description = updates.description.trim();
    }
    if (typeof updates.status === "string" && updates.status.trim()) {
      const normalized = updates.status.trim().toUpperCase();
      if (!allowedStatuses.has(normalized)) {
        throw new BadRequestError(`Invalid property status: ${normalized}`);
      }
      patch.status = normalized;
    }
    if (updates.priceAmount !== undefined) {
      const amount = Number(updates.priceAmount);
      if (!Number.isFinite(amount) || amount < 0) {
        throw new BadRequestError("Price amount must be a valid non-negative number.");
      }
      patch["price.amount"] = amount;
    }
    if (updates.bedrooms !== undefined) {
      patch.bedrooms = Math.max(0, Number(updates.bedrooms) || 0);
    }
    if (updates.bathrooms !== undefined) {
      patch.bathrooms = Math.max(0, Number(updates.bathrooms) || 0);
    }
    if (updates.area !== undefined) {
      patch.area = Math.max(0, Number(updates.area) || 0);
    }
    if (typeof updates.isAvailable === "boolean") {
      patch.isAvailable = updates.isAvailable;
    }
    if (typeof updates.verificationNote === "string") {
      patch.verificationNote = updates.verificationNote.trim();
    }

    if (Object.keys(patch).length === 0) {
      throw new BadRequestError("No valid fields provided for update.");
    }

    const updated = await PropertyModel.findByIdAndUpdate(propertyId, { $set: patch }, { returnDocument: 'after' });
    return updated?.toJSON({ virtuals: true });
  }

  // â”€â”€ Admin Locations CRUD â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  async getAllLocations(params: { type?: string; region?: string; city?: string } = {}) {
    const filter: Record<string, any> = {};
    if (params.type) filter.type = params.type.toUpperCase();
    if (params.region?.trim()) filter.region = { $regex: escapeRegex(params.region.trim()), $options: "i" };
    if (params.city?.trim()) filter.city = { $regex: escapeRegex(params.city.trim()), $options: "i" };
    const locations = await LocationModel.find(filter).sort({ type: 1, order: 1, name: 1 });
    return locations.map((l) => l.toJSON({ virtuals: true }));
  }

  async createLocation(data: {
    type: "REGION" | "CITY" | "SUB_CITY" | "WOREDA" | "NEIGHBORHOOD";
    name: string;
    nameAmharic?: string;
    region?: string;
    city?: string;
    parentName?: string;
    order?: number;
  }) {
    const type = (data.type || "").toUpperCase() as
      | "REGION"
      | "CITY"
      | "SUB_CITY"
      | "WOREDA"
      | "NEIGHBORHOOD";
    if (!["REGION", "CITY", "SUB_CITY", "WOREDA", "NEIGHBORHOOD"].includes(type)) {
      throw new BadRequestError("Invalid location type.");
    }
    const name = (data.name || "").trim();
    if (!name) throw new BadRequestError("Location name is required.");

    const slugBase = [type, data.region, data.city, name]
      .filter(Boolean)
      .join("-")
      .toLowerCase()
      .replace(/[^a-z0-9]+/g, "-")
      .replace(/^-|-$/g, "");

    const existing = await LocationModel.findOne({ slug: slugBase });
    if (existing) throw new ConflictError("Location already exists.");

    const created = await LocationModel.create({
      type,
      name,
      nameAmharic: (data.nameAmharic || "").trim(),
      region: (data.region || (type === "REGION" ? name : "")).trim(),
      city: (data.city || (type === "CITY" ? name : "")).trim(),
      parentName: (data.parentName || "").trim(),
      slug: slugBase,
      isActive: true,
      order: Number(data.order) || 0,
    });
    return created.toJSON({ virtuals: true });
  }

  async updateLocation(
    id: string,
    updates: { name?: string; nameAmharic?: string; isActive?: boolean; order?: number },
  ) {
    if (!mongoose.Types.ObjectId.isValid(id)) throw new BadRequestError("Invalid location ID.");
    const patch: Record<string, any> = {};
    if (typeof updates.name === "string" && updates.name.trim()) patch.name = updates.name.trim();
    if (typeof updates.nameAmharic === "string") patch.nameAmharic = updates.nameAmharic.trim();
    if (typeof updates.isActive === "boolean") patch.isActive = updates.isActive;
    if (updates.order !== undefined) patch.order = Number(updates.order) || 0;

    const updated = await LocationModel.findByIdAndUpdate(id, { $set: patch }, { returnDocument: 'after' });
    if (!updated) throw new NotFoundError("Location not found.");
    return updated.toJSON({ virtuals: true });
  }

  async deleteLocation(id: string) {
    if (!mongoose.Types.ObjectId.isValid(id)) throw new BadRequestError("Invalid location ID.");
    const loc = await LocationModel.findById(id);
    if (!loc) throw new NotFoundError("Location not found.");

    // Guard against deleting locations referenced by properties or child locations
    const propFilter =
      loc.type === "REGION"
        ? { "location.region": loc.name }
        : loc.type === "CITY"
          ? { "location.city": loc.name }
          : loc.type === "SUB_CITY"
            ? { "location.subCity": loc.name }
            : { "location.neighborhood": loc.name };

    const [referencedProps, childCount] = await Promise.all([
      PropertyModel.countDocuments(propFilter),
      LocationModel.countDocuments({ parentId: loc._id }),
    ]);

    if (referencedProps > 0) {
      throw new ConflictError(
        `Cannot delete "${loc.name}" because ${referencedProps} propert${referencedProps === 1 ? "y references" : "ies reference"} it.`,
      );
    }
    if (childCount > 0) {
      throw new ConflictError(`Cannot delete "${loc.name}" because it has child locations.`);
    }

    await LocationModel.findByIdAndDelete(id);
    return { deletedId: id, name: loc.name };
  }

  // â”€â”€ Admin Amenities CRUD â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  async getAllAmenities() {
    const amenities = await AmenityModel.find().sort({ category: 1, order: 1, name: 1 });
    return amenities.map((a) => a.toJSON({ virtuals: true }));
  }

  async createAmenity(data: { name: string; nameAmharic?: string; category: string; icon?: string; order?: number }) {
    const name = (data.name || "").trim();
    const category = (data.category || "").trim().toLowerCase();
    if (!name) throw new BadRequestError("Amenity name is required.");
    if (!category) throw new BadRequestError("Amenity category is required.");

    const existing = await AmenityModel.findOne({ name: { $regex: `^${escapeRegex(name)}$`, $options: "i" } });
    if (existing) throw new ConflictError("Amenity already exists.");

    const created = await AmenityModel.create({
      name,
      nameAmharic: (data.nameAmharic || "").trim(),
      category,
      icon: (data.icon || "").trim(),
      isActive: true,
      order: Number(data.order) || 0,
    });
    return created.toJSON({ virtuals: true });
  }

  async updateAmenity(
    id: string,
    updates: { name?: string; nameAmharic?: string; category?: string; icon?: string; isActive?: boolean; order?: number },
  ) {
    if (!mongoose.Types.ObjectId.isValid(id)) throw new BadRequestError("Invalid amenity ID.");
    const patch: Record<string, any> = {};
    if (typeof updates.name === "string" && updates.name.trim()) patch.name = updates.name.trim();
    if (typeof updates.nameAmharic === "string") patch.nameAmharic = updates.nameAmharic.trim();
    if (typeof updates.category === "string" && updates.category.trim()) patch.category = updates.category.trim().toLowerCase();
    if (typeof updates.icon === "string") patch.icon = updates.icon.trim();
    if (typeof updates.isActive === "boolean") patch.isActive = updates.isActive;
    if (updates.order !== undefined) patch.order = Number(updates.order) || 0;

    const updated = await AmenityModel.findByIdAndUpdate(id, { $set: patch }, { returnDocument: 'after' });
    if (!updated) throw new NotFoundError("Amenity not found.");
    return updated.toJSON({ virtuals: true });
  }

  async deleteAmenity(id: string) {
    if (!mongoose.Types.ObjectId.isValid(id)) throw new BadRequestError("Invalid amenity ID.");
    const amenity = await AmenityModel.findById(id);
    if (!amenity) throw new NotFoundError("Amenity not found.");

    const referencedCount = await PropertyModel.countDocuments({ amenities: amenity.name });
    if (referencedCount > 0) {
      throw new ConflictError(
        `Cannot delete "${amenity.name}" because ${referencedCount} propert${referencedCount === 1 ? "y uses" : "ies use"} it.`,
      );
    }

    await AmenityModel.findByIdAndDelete(id);
    return { deletedId: id, name: amenity.name };
  }

  // â”€â”€ Admin Notifications (Targeted / Broadcast) â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  async sendAdminNotification(data: {
    title: string;
    body: string;
    userId?: string;
    broadcast?: boolean;
  }) {
    const title = (data.title || "").trim();
    const body = (data.body || "").trim();
    if (!title || !body) {
      throw new BadRequestError("Title and message body are required.");
    }

    if (data.broadcast) {
      const activeUsers = await UserModel.find({ isActive: true }).select("_id").lean();
      if (activeUsers.length === 0) return { deliveredCount: 0 };
      const docs = activeUsers.map((u) => ({
        user: u._id,
        type: "SYSTEM",
        title,
        body,
        referenceType: "System",
        isRead: false,
      }));
      await NotificationModel.insertMany(docs, { ordered: false });
      return { deliveredCount: docs.length, mode: "broadcast" };
    }

    if (!data.userId || !mongoose.Types.ObjectId.isValid(data.userId)) {
      throw new BadRequestError("Provide a valid userId or set broadcast=true.");
    }
    const targetUser = await UserModel.findById(data.userId).select("_id");
    if (!targetUser) throw new NotFoundError("Target user not found.");

    await createNotification({
      userId: data.userId,
      type: "SYSTEM",
      title,
      body,
      referenceType: "System",
    });
    return { deliveredCount: 1, mode: "targeted", userId: data.userId };
  }

  // ── Admin Inquiries Management ─────────────────────────────────────────────
  async getInquiries(options: {
    page?: number;
    limit?: number;
    status?: string;
    search?: string;
  } = {}) {
    const page = Math.max(1, options.page || 1);
    const limit = Math.min(100, Math.max(1, options.limit || 20));
    const skip = (page - 1) * limit;

    const filter: Record<string, any> = {};
    if (options.status) filter.status = options.status.toUpperCase();
    if (options.search?.trim()) {
      const re = { $regex: escapeRegex(options.search.trim()), $options: "i" };
      filter.$or = [{ message: re }, { contactPhone: re }, { contactEmail: re }];
    }

    const [inquiries, total] = await Promise.all([
      InquiryModel.find(filter)
        .populate("property", "title location status")
        .populate("sender", "fullName phone email")
        .populate("receiver", "fullName phone email")
        .sort({ createdAt: -1 })
        .skip(skip)
        .limit(limit)
        .lean({ virtuals: true }),
      InquiryModel.countDocuments(filter),
    ]);

    return {
      inquiries,
      total,
      page,
      limit,
      totalPages: Math.max(1, Math.ceil(total / limit)),
    };
  }

  async updateInquiryStatus(inquiryId: string, status: string) {
    if (!mongoose.Types.ObjectId.isValid(inquiryId)) {
      throw new BadRequestError("Invalid inquiry ID.");
    }
    const normalized = status.trim().toUpperCase();
    if (!INQUIRY_STATUSES.includes(normalized as any)) {
      throw new BadRequestError(`Status must be one of: ${INQUIRY_STATUSES.join(", ")}.`);
    }
    const updated = await InquiryModel.findByIdAndUpdate(
      inquiryId,
      { $set: { status: normalized } },
      { returnDocument: "after" },
    )
      .populate("property", "title location status")
      .populate("sender", "fullName phone email")
      .populate("receiver", "fullName phone email");

    if (!updated) throw new NotFoundError("Inquiry not found.");
    return updated.toJSON({ virtuals: true });
  }
}

export const adminService = new AdminService();
