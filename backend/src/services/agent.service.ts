import mongoose from "mongoose";
import { UserModel } from "../models/user.model";
import { PropertyModel } from "../models/property.model";
import { sanitizePropertyObject } from "./property.service";
import { escapeRegex } from "../utils/regex";
import { BadRequestError, NotFoundError } from "../utils/errors";

export class AgentService {
  async getAgents(options: {
    page?: number;
    limit?: number;
    search?: string;
    city?: string;
    verifiedOnly?: boolean;
  }) {
    const page = Math.max(1, options.page || 1);
    const limit = Math.min(50, Math.max(1, options.limit || 20));
    const skip = (page - 1) * limit;

    const filter: Record<string, any> = {
      isActive: true,
      role: { $in: ["AGENT", "LANDLORD"] },
    };

    if (options.verifiedOnly) {
      filter.isIdentityVerified = true;
    }

    if (options.city?.trim()) {
      filter.city = {
        $regex: escapeRegex(options.city.trim()),
        $options: "i",
      };
    }

    if (options.search?.trim()) {
      const re = { $regex: escapeRegex(options.search.trim()), $options: "i" };
      filter.$or = [
        { fullName: re },
        { agencyName: re },
        { city: re },
        { bio: re },
      ];
    }

    const [users, total] = await Promise.all([
      UserModel.find(filter)
        .select(
          "fullName phone email profileImage role agencyName licenseNumber bio website city isVerified isIdentityVerified totalListings socialLinks createdAt",
        )
        .sort({ isIdentityVerified: -1, totalListings: -1, createdAt: -1 })
        .skip(skip)
        .limit(limit)
        .lean({ virtuals: true }),
      UserModel.countDocuments(filter),
    ]);

    const userIds = users.map((u: any) => u._id);
    const listingStats = await PropertyModel.aggregate([
      {
        $match: {
          owner: { $in: userIds },
          status: "ACTIVE",
        },
      },
      {
        $group: {
          _id: "$owner",
          activeListings: { $sum: 1 },
          totalViews: { $sum: "$viewCount" },
          cities: { $addToSet: "$location.city" },
          types: { $addToSet: "$propertyType" },
        },
      },
    ]);

    const statsMap = new Map<string, any>();
    for (const s of listingStats) {
      statsMap.set(s._id.toString(), s);
    }

    const agents = users.map((u: any) => {
      const id = u._id.toString();
      const s = statsMap.get(id);
      return {
        id,
        fullName: u.fullName,
        phone: u.phone || "",
        email: u.email || "",
        profileImage: u.profileImage || null,
        role: u.role,
        agencyName: u.agencyName || "",
        licenseNumber: u.licenseNumber || "",
        bio: u.bio || "",
        website: u.website || "",
        city: u.city || (s?.cities?.[0] ?? "Addis Ababa"),
        isVerified: Boolean(u.isVerified),
        isIdentityVerified: Boolean(u.isIdentityVerified),
        activeListings: s?.activeListings ?? 0,
        totalViews: s?.totalViews ?? 0,
        specializations: s?.types ?? [],
        socialLinks: u.socialLinks || {},
        createdAt: u.createdAt,
      };
    });

    return {
      agents,
      page,
      limit,
      total,
      totalPages: Math.max(1, Math.ceil(total / limit)),
    };
  }

  async getAgentById(agentId: string) {
    if (!mongoose.Types.ObjectId.isValid(agentId)) {
      throw new BadRequestError("Invalid agent ID.");
    }

    const user: any = await UserModel.findOne({
      _id: new mongoose.Types.ObjectId(agentId),
      isActive: true,
      role: { $in: ["AGENT", "LANDLORD"] },
    })
      .select(
        "fullName phone email profileImage role agencyName licenseNumber bio website city isVerified isIdentityVerified totalListings socialLinks createdAt",
      )
      .lean({ virtuals: true });

    if (!user) throw new NotFoundError("Agent not found.");

    const listings = await PropertyModel.find({
      owner: user._id,
      status: "ACTIVE",
    })
      .populate(
        "owner",
        "fullName email phone profileImage role isVerified isIdentityVerified agencyName privacySettings socialLinks",
      )
      .sort({ createdAt: -1 })
      .limit(30)
      .lean({ virtuals: true });

    return {
      agent: {
        id: user._id.toString(),
        fullName: user.fullName,
        phone: user.phone || "",
        email: user.email || "",
        profileImage: user.profileImage || null,
        role: user.role,
        agencyName: user.agencyName || "",
        licenseNumber: user.licenseNumber || "",
        bio: user.bio || "",
        website: user.website || "",
        city: user.city || "Addis Ababa",
        isVerified: Boolean(user.isVerified),
        isIdentityVerified: Boolean(user.isIdentityVerified),
        activeListings: listings.length,
        socialLinks: user.socialLinks || {},
        createdAt: user.createdAt,
      },
      properties: listings.map((p) => sanitizePropertyObject(p)),
    };
  }
}

export const agentService = new AgentService();
