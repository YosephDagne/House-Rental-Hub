import mongoose from "mongoose";
import { UserModel, USER_ROLES } from "../models/user.model";
import { PropertyModel } from "../models/property.model";
import { ReportModel } from "../models/report.model";
import { InquiryModel } from "../models/inquiry.model";
import { NotFoundError, BadRequestError } from "../utils/errors";
import { createNotification } from "../models/notification.model";
import { escapeRegex } from "../utils/regex";
import { agentApplicationService } from "./agent-application.service";

export class AdminService {
  async getDashboardStats(): Promise<any> {
    const [
      totalUsers,
      totalProperties,
      activeProperties,
      pendingProperties,
      totalInquiries,
      totalReports,
      pendingReports,
      usersByRole,
      propertiesByType,
      propertiesByCity,
    ] = await Promise.all([
      UserModel.countDocuments({ isActive: true }),
      PropertyModel.countDocuments(),
      PropertyModel.countDocuments({ status: "ACTIVE" }),
      PropertyModel.countDocuments({ status: "PENDING_REVIEW" }),
      InquiryModel.countDocuments(),
      ReportModel.countDocuments(),
      ReportModel.countDocuments({ status: "PENDING" }),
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
        byType: propertiesByType,
        topCities: propertiesByCity,
      },
      inquiries: { total: totalInquiries },
      reports: { total: totalReports, pending: pendingReports },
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
      new: true,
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

    const newStatus = action === "APPROVE" ? "ACTIVE" : "REJECTED";
    const ownerId =
      (property.owner as any)?.toString?.() || property.owner?.toString();

    const updated = await PropertyModel.findByIdAndUpdate(
      propertyId,
      {
        status: newStatus,
        verificationNote: note || "",
        verifiedBy: adminId,
        verifiedAt: new Date(),
        expiresAt:
          action === "APPROVE"
            ? new Date(Date.now() + 30 * 24 * 60 * 60 * 1000)
            : null,
        availabilityReminderSentAt: null,
      },
      { new: true },
    );

    // Notify property owner
    await createNotification({
      userId: ownerId,
      type: action === "APPROVE" ? "PROPERTY_APPROVED" : "PROPERTY_REJECTED",
      title: action === "APPROVE" ? "Property Approved" : "Property Rejected",
      body:
        action === "APPROVE"
          ? `Your property "${property.title}" has been approved and is now live.`
          : `Your property "${property.title}" was not approved. ${note || ""}`,
      referenceId: propertyId,
      referenceType: "Property",
    });

    return updated;
  }

  async getAllProperties(
    options: {
      page?: number;
      limit?: number;
      status?: string;
      city?: string;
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
      new: true,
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
      { new: true },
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
}

export const adminService = new AdminService();
