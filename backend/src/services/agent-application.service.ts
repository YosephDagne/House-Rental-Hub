import mongoose from "mongoose";
import path from "path";
import fs from "fs/promises";
import cloudinary from "../config/cloudinary";
import {
  AgentApplicationModel,
  AgentApplicationStatus,
} from "../models/agent-application.model";
import { UserModel } from "../models/user.model";
import { createNotification } from "../models/notification.model";
import {
  BadRequestError,
  ConflictError,
  NotFoundError,
} from "../utils/errors";

function sanitizeApplication(doc: any, includeAdminDocFlags = false) {
  const plain = typeof doc.toJSON === "function" ? doc.toJSON() : { ...doc };
  const hasIdentityDoc = Boolean(
    doc.identityDocumentRef || doc.identityDocumentUrl,
  );
  const hasLicenseDoc = Boolean(
    doc.licenseDocumentRef || doc.licenseDocumentUrl,
  );
  if (!plain.id && plain._id) plain.id = plain._id.toString();
  delete plain._id;
  delete plain.__v;
  delete plain.identityDocumentUrl;
  delete plain.identityDocumentRef;
  delete plain.identityDocumentResourceType;
  delete plain.licenseDocumentUrl;
  delete plain.licenseDocumentRef;
  delete plain.licenseDocumentResourceType;
  if (includeAdminDocFlags) {
    plain.hasIdentityDocument = hasIdentityDoc;
    plain.hasLicenseDocument = hasLicenseDoc;
  }
  if (plain.user && typeof plain.user === "object") {
    if (!plain.user.id && plain.user._id) {
      plain.user.id = plain.user._id.toString();
    }
    delete plain.user._id;
    delete plain.user.password;
  }
  return plain;
}

export class AgentApplicationService {
  async submitApplication(
    userId: string,
    data: {
      agencyName: string;
      licenseNumber: string;
      city: string;
      bio?: string;
      website?: string;
      identityDocumentRef?: string;
      identityDocumentResourceType?: "image" | "raw";
      licenseDocumentRef?: string;
      licenseDocumentResourceType?: "image" | "raw";
      identityDocumentUrl?: string;
      licenseDocumentUrl?: string;
    },
  ) {
    if (!mongoose.Types.ObjectId.isValid(userId)) {
      throw new NotFoundError("User not found.");
    }

    const user = await UserModel.findById(userId);
    if (!user) throw new NotFoundError("User not found.");

    if (user.role === "AGENT" || user.role === "ADMIN") {
      throw new ConflictError("Your account already has agent privileges.");
    }

    const pending = await AgentApplicationModel.findOne({
      user: user._id,
      status: "PENDING",
    });
    if (pending) {
      throw new ConflictError(
        "You already have a pending agent application under review.",
      );
    }

    if (!data.agencyName || data.agencyName.trim().length < 2) {
      throw new BadRequestError("Agency or business name is required.");
    }
    if (!data.licenseNumber || data.licenseNumber.trim().length < 3) {
      throw new BadRequestError("License or registration number is required.");
    }
    if (!data.city || data.city.trim().length < 2) {
      throw new BadRequestError("Operating city is required.");
    }
    const hasPrivateRef = Boolean(data.identityDocumentRef?.trim());
    const hasLegacyUrl = Boolean(data.identityDocumentUrl?.trim());
    if (!hasPrivateRef && !hasLegacyUrl) {
      throw new BadRequestError("An identity document upload is required.");
    }

    const app = await AgentApplicationModel.create({
      user: user._id,
      fullName: user.fullName,
      phone: user.phone,
      email: user.email || "",
      agencyName: data.agencyName.trim(),
      licenseNumber: data.licenseNumber.trim(),
      city: data.city.trim(),
      bio: (data.bio || "").trim(),
      website: (data.website || "").trim(),
      identityDocumentRef: (data.identityDocumentRef || "").trim(),
      identityDocumentResourceType:
        data.identityDocumentResourceType === "raw" ? "raw" : "image",
      licenseDocumentRef: (data.licenseDocumentRef || "").trim(),
      licenseDocumentResourceType:
        data.licenseDocumentResourceType === "raw" ? "raw" : "image",
      identityDocumentUrl: hasPrivateRef
        ? ""
        : (data.identityDocumentUrl || "").trim(),
      licenseDocumentUrl: data.licenseDocumentRef
        ? ""
        : (data.licenseDocumentUrl || "").trim(),
      status: "PENDING",
    });

    await createNotification({
      userId: user._id.toString(),
      type: "SYSTEM",
      title: "Agent Application Submitted",
      body: "Your application to become a verified BETORA agent is under review.",
      referenceId: app._id.toString(),
      referenceType: "User",
    });

    return sanitizeApplication(app);
  }

  async getMyApplication(userId: string) {
    if (!mongoose.Types.ObjectId.isValid(userId)) {
      throw new NotFoundError("User not found.");
    }

    const app = await AgentApplicationModel.findOne({
      user: new mongoose.Types.ObjectId(userId),
    })
      .sort({ createdAt: -1 })
      .lean({ virtuals: true });

    return app ? sanitizeApplication(app) : null;
  }

  async listApplications(options: {
    page?: number;
    limit?: number;
    status?: string;
  }) {
    const page = Math.max(1, options.page || 1);
    const limit = Math.min(50, Math.max(1, options.limit || 20));
    const skip = (page - 1) * limit;

    const filter: Record<string, any> = {};
    if (options.status) {
      filter.status = options.status.toUpperCase();
    }

    const [applications, total] = await Promise.all([
      AgentApplicationModel.find(filter)
        .select(
          "+identityDocumentRef +identityDocumentUrl +licenseDocumentRef +licenseDocumentUrl",
        )
        .populate("user", "fullName phone email role isIdentityVerified")
        .sort({ createdAt: -1 })
        .skip(skip)
        .limit(limit)
        .lean({ virtuals: true }),
      AgentApplicationModel.countDocuments(filter),
    ]);

    return {
      applications: applications.map((a) => sanitizeApplication(a, true)),
      page,
      limit,
      total,
      totalPages: Math.max(1, Math.ceil(total / limit)),
    };
  }

  /**
   * Admin-only secure document delivery.
   * Returns either a short-lived signed Cloudinary URL (5 min) or a validated local private file path.
   */
  async getDocumentAccess(
    applicationId: string,
    kind: "identity" | "license",
  ): Promise<
    | { mode: "signed_url"; url: string; expiresInSeconds: number }
    | { mode: "local_file"; filePath: string }
  > {
    if (!mongoose.Types.ObjectId.isValid(applicationId)) {
      throw new BadRequestError("Invalid application ID.");
    }

    const app = await AgentApplicationModel.findById(applicationId).select(
      "+identityDocumentRef +identityDocumentResourceType +identityDocumentUrl +licenseDocumentRef +licenseDocumentResourceType +licenseDocumentUrl",
    );
    if (!app) throw new NotFoundError("Agent application not found.");

    const ref =
      kind === "license"
        ? app.licenseDocumentRef || ""
        : app.identityDocumentRef || "";
    const resourceType =
      kind === "license"
        ? app.licenseDocumentResourceType || "image"
        : app.identityDocumentResourceType || "image";
    const legacyUrl =
      kind === "license"
        ? app.licenseDocumentUrl || ""
        : app.identityDocumentUrl || "";

    if (ref.startsWith("local_doc_")) {
      const fileName = ref.replace("local_doc_", "");
      if (fileName.includes("..") || fileName.includes("/") || fileName.includes("\\")) {
        throw new BadRequestError("Invalid document reference.");
      }
      const privateDir = path.resolve(
        __dirname,
        "../../private_uploads/identity-docs",
      );
      const resolved = path.resolve(privateDir, fileName);
      if (!resolved.startsWith(privateDir)) {
        throw new BadRequestError("Invalid document path.");
      }
      await fs.access(resolved);
      return { mode: "local_file", filePath: resolved };
    }

    if (ref) {
      const expiresAt = Math.floor(Date.now() / 1000) + 300; // 5 minutes
      const signedUrl = cloudinary.url(ref, {
        resource_type: resourceType,
        type: "authenticated",
        sign_url: true,
        secure: true,
        expires_at: expiresAt,
      });
      return { mode: "signed_url", url: signedUrl, expiresInSeconds: 300 };
    }

    if (legacyUrl && legacyUrl.startsWith("http")) {
      return { mode: "signed_url", url: legacyUrl, expiresInSeconds: 300 };
    }

    throw new NotFoundError("Requested document was not found.");
  }

  async reviewApplication(
    adminId: string,
    applicationId: string,
    action: "APPROVE" | "REJECT",
    adminNote = "",
  ) {
    if (!mongoose.Types.ObjectId.isValid(applicationId)) {
      throw new BadRequestError("Invalid application ID.");
    }

    const app = await AgentApplicationModel.findById(applicationId);
    if (!app) throw new NotFoundError("Agent application not found.");

    const status: AgentApplicationStatus =
      action === "APPROVE" ? "APPROVED" : "REJECTED";
    app.status = status;
    app.adminNote = adminNote.trim();
    app.reviewedBy = new mongoose.Types.ObjectId(adminId);
    app.reviewedAt = new Date();
    await app.save();

    if (action === "APPROVE") {
      await UserModel.findByIdAndUpdate(app.user, {
        role: "AGENT",
        isIdentityVerified: true,
        agencyName: app.agencyName,
        licenseNumber: app.licenseNumber,
        bio: app.bio,
        website: app.website || "",
        city: app.city,
      });

      await createNotification({
        userId: app.user.toString(),
        type: "SYSTEM",
        title: "Agent Application Approved",
        body: "Congratulations! You are now a verified BETORA Agent.",
        referenceId: app._id.toString(),
        referenceType: "User",
      });
    } else {
      await createNotification({
        userId: app.user.toString(),
        type: "SYSTEM",
        title: "Agent Application Update",
        body: adminNote.trim()
          ? `Your agent application was declined: ${adminNote.trim()}`
          : "Your agent application was declined. You may reapply with updated details.",
        referenceId: app._id.toString(),
        referenceType: "User",
      });
    }

    await app.populate("user", "fullName phone email role isIdentityVerified");
    return sanitizeApplication(app);
  }
}

export const agentApplicationService = new AgentApplicationService();
