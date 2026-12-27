import crypto from "crypto";
import jwt from "jsonwebtoken";
import mongoose from "mongoose";
import { config } from "../config/env";
import { PendingOtpModel } from "../models/pending-otp.model";
import { FavoriteModel } from "../models/favorite.model";
import { InquiryModel } from "../models/inquiry.model";
import { NotificationModel } from "../models/notification.model";
import { PropertyModel } from "../models/property.model";
import { ReportModel } from "../models/report.model";
import {
  UserModel,
  IUser,
  OtpPurpose,
  sanitizeUser,
  UserRole,
  UserSafeProfile,
} from "../models/user.model";
import {
  comparePassword,
  hashPassword,
  validatePasswordStrength,
} from "../utils/password";
import {
  generateAccessToken,
  generateRefreshToken,
  verifyRefreshToken,
} from "../utils/jwt";
import {
  ConflictError,
  ForbiddenError,
  UnauthorizedError,
  NotFoundError,
  BadRequestError,
} from "../utils/errors";
import { normalizeEthiopianPhone } from "../validators/auth.validator";
import { smsService } from "./sms.service";
import { imageService } from "./image.service";

export interface RegisterDTO {
  fullName: string;
  email?: string;
  phone: string;
  phoneNumber?: string;
  password: string;
  role: UserRole;
  phoneVerificationToken?: string;
  city?: string;
  street?: string;
}

export interface AuthResult {
  user: UserSafeProfile;
  token: string;
  accessToken: string;
  refreshToken: string;
  otpRequired?: boolean;
  message?: string;
}

const OTP_EXPIRY_MS = 10 * 60 * 1000; // 10 minutes
const OTP_RESEND_COOLDOWN_MS = 60 * 1000; // 60 seconds
const MAX_OTP_ATTEMPTS = 5;
const REFRESH_EXPIRY_MS = 30 * 24 * 60 * 60 * 1000; // 30 days

function hashOtp(code: string): string {
  return crypto.createHash("sha256").update(code.trim()).digest("hex");
}

function hashToken(rawToken: string): string {
  return crypto.createHash("sha256").update(rawToken).digest("hex");
}

function generateOtpCode(): string {
  return crypto.randomInt(100000, 999999).toString();
}

function getPhoneVariants(rawOrNormalized: string): string[] {
  const normalized = normalizeEthiopianPhone(rawOrNormalized);
  if (!normalized) return [rawOrNormalized.trim()];
  const local9 = normalized.startsWith("+251")
    ? normalized.slice(4)
    : normalized;
  return Array.from(
    new Set([normalized, `0${local9}`, `251${local9}`, local9]),
  );
}

export class AuthService {
  private async issueTokensForUser(
    user: IUser & { id?: string; _id?: any },
  ): Promise<{ accessToken: string; refreshToken: string }> {
    const userId = user.id || user._id?.toString();
    const tokenPayload = {
      userId,
      email: user.email,
      role: user.role,
    };
    const accessToken = generateAccessToken(tokenPayload);
    const refreshToken = generateRefreshToken(tokenPayload);

    const now = new Date();
    const newEntry = {
      tokenHash: hashToken(refreshToken),
      expiresAt: new Date(Date.now() + REFRESH_EXPIRY_MS),
      createdAt: now,
    };

    const existingDoc =
      await UserModel.findById(userId).select("+refreshTokens");
    const activeEntries = (existingDoc?.refreshTokens || [])
      .filter((t) => t.expiresAt && t.expiresAt.getTime() > Date.now())
      .slice(-4); // keep at most 5 concurrent device sessions
    activeEntries.push(newEntry);

    await UserModel.findByIdAndUpdate(userId, { refreshTokens: activeEntries });
    return { accessToken, refreshToken };
  }

  /**
   * Step 1 of Phone-first Sign Up:
   * Check phone is not already registered and issue a single-use 6-digit OTP.
   */
  async sendRegistrationOtp(rawPhone: string): Promise<{
    phone: string;
    message: string;
    deliveredVia: string;
    devOtp?: string;
  }> {
    const phone = normalizeEthiopianPhone(rawPhone);
    if (!phone) {
      throw new BadRequestError(
        "Please enter a valid Ethiopian phone number (e.g. 911223344 or 0911223344).",
      );
    }

    const existing = await UserModel.findOne({
      phone: { $in: getPhoneVariants(phone) },
    });
    if (existing) {
      throw new ConflictError(
        "This phone number is already registered. Please sign in.",
      );
    }

    const existingOtp = await PendingOtpModel.findOne({ phone });
    if (existingOtp?.createdAt) {
      const elapsed = Date.now() - existingOtp.createdAt.getTime();
      if (elapsed < OTP_RESEND_COOLDOWN_MS) {
        const waitSeconds = Math.ceil(
          (OTP_RESEND_COOLDOWN_MS - elapsed) / 1000,
        );
        throw new BadRequestError(
          `Please wait ${waitSeconds}s before requesting a new verification code.`,
        );
      }
    }

    const otpCode = generateOtpCode();
    const expiresAt = new Date(Date.now() + OTP_EXPIRY_MS);

    await PendingOtpModel.findOneAndUpdate(
      { phone },
      {
        phone,
        otpCodeHash: hashOtp(otpCode),
        expiresAt,
        attempts: 0,
      },
      { upsert: true, returnDocument: 'after' },
    );

    const smsResult = await smsService.sendOtpSms(
      phone,
      otpCode,
      "registration",
    );

    return {
      phone,
      deliveredVia: smsResult.deliveredVia,
      ...(smsResult.devOtp ? { devOtp: smsResult.devOtp } : {}),
      message:
        smsResult.deliveredVia === "dev_console"
          ? `Dev OTP generated for ${phone} (no SMS provider configured)`
          : `Verification code sent via SMS to ${phone}`,
    };
  }

  /**
   * Step 2 of Phone-first Sign Up:
   * Verify single-use 6-digit OTP and issue a short-lived phoneVerificationToken.
   */
  async verifyRegistrationOtp(
    rawPhone: string,
    code: string,
  ): Promise<{
    phone: string;
    phoneVerificationToken: string;
    message: string;
  }> {
    const phone = normalizeEthiopianPhone(rawPhone);
    if (!phone) {
      throw new BadRequestError(
        "Please provide a valid Ethiopian phone number.",
      );
    }
    if (!code || !/^\d{6}$/.test(code.trim())) {
      throw new BadRequestError("Please enter the 6-digit verification code.");
    }

    const record = await PendingOtpModel.findOne({ phone });
    if (!record) {
      throw new BadRequestError(
        "No verification code found. Please request a new code.",
      );
    }

    if (record.expiresAt.getTime() < Date.now()) {
      await PendingOtpModel.deleteOne({ _id: record._id });
      throw new BadRequestError(
        "Verification code has expired. Please request a new one.",
      );
    }

    if (record.attempts >= MAX_OTP_ATTEMPTS) {
      throw new BadRequestError(
        "Too many incorrect attempts. Please request a new code.",
      );
    }

    if (hashOtp(code) !== record.otpCodeHash) {
      await PendingOtpModel.findByIdAndUpdate(record._id, {
        $inc: { attempts: 1 },
      });
      throw new BadRequestError("Invalid verification code. Please try again.");
    }

    // Single-use: consume OTP record immediately upon verification
    await PendingOtpModel.deleteOne({ _id: record._id });

    const phoneVerificationToken = jwt.sign(
      { phone, purpose: "PHONE_VERIFIED" },
      config.jwt.secret,
      { expiresIn: "20m" },
    );

    return {
      phone,
      phoneVerificationToken,
      message: "Phone number verified successfully.",
    };
  }

  async register(data: RegisterDTO): Promise<AuthResult> {
    const primaryPhone =
      normalizeEthiopianPhone(data.phone || data.phoneNumber) ||
      (data.phone || data.phoneNumber || "").trim();

    const existingPhone = await UserModel.findOne({
      phone: { $in: getPhoneVariants(primaryPhone) },
    });
    if (existingPhone) {
      throw new ConflictError(
        "Phone number is already registered. Please sign in.",
      );
    }

    const normalizedEmail = data.email?.trim().toLowerCase();
    if (normalizedEmail) {
      const existingEmail = await UserModel.findOne({ email: normalizedEmail });
      if (existingEmail) {
        throw new ConflictError("Email is already registered. Please sign in.");
      }
    }

    // Check if the user pre-verified their phone via /send-registration-otp + /verify-registration-otp
    let preVerified = false;
    if (data.phoneVerificationToken) {
      try {
        const decoded = jwt.verify(
          data.phoneVerificationToken,
          config.jwt.secret,
        ) as {
          phone?: string;
          purpose?: string;
        };
        if (
          decoded.purpose === "PHONE_VERIFIED" &&
          decoded.phone === primaryPhone
        ) {
          preVerified = true;
        }
      } catch {
        throw new BadRequestError(
          "Phone verification session expired. Please verify your phone again.",
        );
      }
    }

    const hashedPassword = await hashPassword(data.password);

    if ((data.role as string).toUpperCase() === "ADMIN") {
      throw new BadRequestError(
        "Administrative accounts cannot be created via public registration.",
      );
    }

    const saved = await UserModel.create({
      fullName: data.fullName.trim(),
      ...(normalizedEmail ? { email: normalizedEmail } : {}),
      phone: primaryPhone,
      password: hashedPassword,
      role: (data.role as string).toUpperCase() as UserRole,
      city: data.city?.trim() || "",
      street: data.street?.trim() || "",
      profileImage: null,
      isActive: true,
      isVerified: true, // SMS OTP skipped: phone number is collected directly on sign-up
      otpCodeHash: null,
      otpExpiresAt: null,
      otpPurpose: null,
      otpAttempts: 0,
      otpLastSentAt: null,
    });

    const tokens = await this.issueTokensForUser(saved);

    return {
      user: sanitizeUser(saved),
      token: tokens.accessToken,
      accessToken: tokens.accessToken,
      refreshToken: tokens.refreshToken,
      otpRequired: false,
      message: "Account created successfully!",
    };
  }

  async verifyOtp(rawPhone: string, code: string): Promise<AuthResult> {
    const phone = normalizeEthiopianPhone(rawPhone);
    if (!phone) {
      throw new BadRequestError(
        "Please provide a valid Ethiopian phone number.",
      );
    }
    if (!code || !/^\d{6}$/.test(code.trim())) {
      throw new BadRequestError("Please enter the 6-digit verification code.");
    }

    const user = await UserModel.findOne({
      phone: { $in: getPhoneVariants(phone) },
    }).select("+otpCodeHash +otpExpiresAt +otpPurpose +otpAttempts");
    if (!user) {
      throw new NotFoundError("Account not found for this phone number.");
    }

    if (!user.otpCodeHash || !user.otpExpiresAt) {
      throw new BadRequestError(
        "No active verification code found. Please request a new code.",
      );
    }

    if (user.otpExpiresAt.getTime() < Date.now()) {
      throw new BadRequestError(
        "Verification code has expired. Please request a new one.",
      );
    }

    const attempts = user.otpAttempts || 0;
    if (attempts >= MAX_OTP_ATTEMPTS) {
      throw new BadRequestError(
        "Too many incorrect attempts. Please request a new verification code.",
      );
    }

    const incomingHash = hashOtp(code);
    if (incomingHash !== user.otpCodeHash) {
      await UserModel.findByIdAndUpdate(user.id, { $inc: { otpAttempts: 1 } });
      throw new BadRequestError("Invalid verification code. Please try again.");
    }

    const updated = await UserModel.findByIdAndUpdate(
      user.id,
      {
        isVerified: true,
        isActive: true,
        otpCodeHash: null,
        otpExpiresAt: null,
        otpPurpose: null,
        otpAttempts: 0,
      },
      { returnDocument: 'after' },
    );

    if (!updated) {
      throw new NotFoundError("User account not found.");
    }

    const { accessToken, refreshToken } =
      await this.issueTokensForUser(updated);

    return {
      user: sanitizeUser(updated),
      token: accessToken,
      accessToken,
      refreshToken,
      message: "Phone number verified successfully.",
    };
  }

  async resendOtp(
    rawPhone: string,
    purpose: OtpPurpose = "REGISTER",
  ): Promise<{ message: string; devOtp?: string }> {
    const phone = normalizeEthiopianPhone(rawPhone);
    if (!phone) {
      throw new BadRequestError(
        "Please provide a valid Ethiopian phone number.",
      );
    }

    let devOtp: string | undefined;
    const user = await UserModel.findOne({
      phone: { $in: getPhoneVariants(phone) },
    }).select("+otpLastSentAt");
    if (user) {
      if (user.otpLastSentAt) {
        const elapsed = Date.now() - user.otpLastSentAt.getTime();
        if (elapsed < OTP_RESEND_COOLDOWN_MS) {
          const waitSeconds = Math.ceil(
            (OTP_RESEND_COOLDOWN_MS - elapsed) / 1000,
          );
          throw new BadRequestError(
            `Please wait ${waitSeconds}s before requesting a new verification code.`,
          );
        }
      }
      const otpCode = generateOtpCode();
      await UserModel.findByIdAndUpdate(user.id, {
        otpCodeHash: hashOtp(otpCode),
        otpExpiresAt: new Date(Date.now() + OTP_EXPIRY_MS),
        otpPurpose: purpose,
        otpAttempts: 0,
        otpLastSentAt: new Date(),
      });

      const smsResult = await smsService.sendOtpSms(
        phone,
        otpCode,
        purpose.toLowerCase(),
      );
      devOtp = smsResult.devOtp;
    }

    return {
      message: `Verification code sent to ${phone}.`,
      ...(devOtp ? { devOtp } : {}),
    };
  }

  async login(
    identifier: string,
    plainTextPassword: string,
  ): Promise<AuthResult> {
    const trimmed = identifier.trim();
    const normalizedPhone = normalizeEthiopianPhone(trimmed);

    const query = normalizedPhone
      ? { phone: { $in: getPhoneVariants(normalizedPhone) } }
      : { email: trimmed.toLowerCase() };

    const user = await UserModel.findOne(query);
    if (!user) {
      throw new UnauthorizedError("Invalid phone number or password.");
    }

    if (user.isActive === false) {
      throw new UnauthorizedError(
        "Account is inactive. Please contact support.",
      );
    }

    const isMatch = await comparePassword(plainTextPassword, user.password);
    if (!isMatch) {
      throw new UnauthorizedError("Invalid phone number or password.");
    }

    if (!user.isVerified) {
      throw new ForbiddenError("Verify your phone number before signing in.");
    }

    const { accessToken, refreshToken } = await this.issueTokensForUser(user);

    return {
      user: sanitizeUser(user),
      token: accessToken,
      accessToken,
      refreshToken,
      message: "Login successful",
    };
  }

  /**
   * Rotate refresh token and issue a fresh access + refresh token pair.
   * Detects stolen/reused refresh tokens and revokes active sessions.
   */
  async refreshSession(rawRefreshToken: string): Promise<AuthResult> {
    if (!rawRefreshToken || !rawRefreshToken.trim()) {
      throw new UnauthorizedError("Refresh token is required.");
    }

    const decoded = verifyRefreshToken(rawRefreshToken.trim());
    if (!decoded) {
      throw new UnauthorizedError(
        "Invalid or expired refresh token. Please log in again.",
      );
    }

    const userId = decoded.userId || decoded.id;
    if (!userId || !mongoose.Types.ObjectId.isValid(userId)) {
      throw new UnauthorizedError("Invalid refresh token payload.");
    }

    const user = await UserModel.findById(userId).select("+refreshTokens");
    if (!user || user.isActive === false || !user.isVerified) {
      throw new UnauthorizedError("Account not available or inactive.");
    }

    const incomingHash = hashToken(rawRefreshToken.trim());
    const storedTokens = user.refreshTokens || [];
    const matchingIndex = storedTokens.findIndex(
      (entry) =>
        entry.tokenHash === incomingHash &&
        entry.expiresAt.getTime() > Date.now(),
    );

    if (matchingIndex === -1) {
      // Possible token reuse or revoked session: invalidate all stored refresh tokens
      await UserModel.findByIdAndUpdate(userId, { refreshTokens: [] });
      throw new UnauthorizedError(
        "Session has been revoked or expired. Please log in again.",
      );
    }

    // Consume old token hash (single-use rotation) and issue a new pair
    const remaining = storedTokens.filter(
      (entry, idx) =>
        idx !== matchingIndex && entry.expiresAt.getTime() > Date.now(),
    );
    const tokenPayload = { userId, email: user.email, role: user.role };
    const newAccessToken = generateAccessToken(tokenPayload);
    const newRefreshToken = generateRefreshToken(tokenPayload);

    remaining.push({
      tokenHash: hashToken(newRefreshToken),
      expiresAt: new Date(Date.now() + REFRESH_EXPIRY_MS),
      createdAt: new Date(),
    });
    await UserModel.findByIdAndUpdate(userId, {
      refreshTokens: remaining.slice(-5),
    });

    return {
      user: sanitizeUser(user),
      token: newAccessToken,
      accessToken: newAccessToken,
      refreshToken: newRefreshToken,
      message: "Session refreshed successfully.",
    };
  }

  /**
   * Revoke a specific refresh token or all refresh tokens on logout.
   */
  async revokeSession(
    userId?: string,
    rawRefreshToken?: string,
  ): Promise<void> {
    if (userId && mongoose.Types.ObjectId.isValid(userId)) {
      if (rawRefreshToken && rawRefreshToken.trim()) {
        const incomingHash = hashToken(rawRefreshToken.trim());
        await UserModel.findByIdAndUpdate(userId, {
          $pull: { refreshTokens: { tokenHash: incomingHash } },
        });
      } else {
        await UserModel.findByIdAndUpdate(userId, { refreshTokens: [] });
      }
      return;
    }

    if (rawRefreshToken && rawRefreshToken.trim()) {
      const decoded = verifyRefreshToken(rawRefreshToken.trim());
      const decodedUserId = decoded?.userId || decoded?.id;
      if (decodedUserId && mongoose.Types.ObjectId.isValid(decodedUserId)) {
        const incomingHash = hashToken(rawRefreshToken.trim());
        await UserModel.findByIdAndUpdate(decodedUserId, {
          $pull: { refreshTokens: { tokenHash: incomingHash } },
        });
      }
    }
  }

  async getProfile(userId: string): Promise<UserSafeProfile> {
    if (!mongoose.Types.ObjectId.isValid(userId)) {
      throw new NotFoundError("User not found.");
    }
    const user = await UserModel.findById(userId);
    if (!user) {
      throw new NotFoundError("User not found.");
    }
    return sanitizeUser(user);
  }

  async updateProfile(
    userId: string,
    updates: {
      fullName?: string;
      phone?: string;
      phoneNumber?: string;
      profileImage?: string | null;
      profileImagePublicId?: string | null;
      avatarUrl?: string | null;
      preferredLanguage?: string;
      privacySettings?: {
        showPhoneInListings?: boolean;
        showEmailInListings?: boolean;
      };
      bio?: string;
      agencyName?: string;
      licenseNumber?: string;
      website?: string;
      socialLinks?: {
        facebook?: string;
        telegram?: string;
        instagram?: string;
      };
    },
  ): Promise<UserSafeProfile> {
    if (!mongoose.Types.ObjectId.isValid(userId)) {
      throw new NotFoundError("User not found.");
    }
    const user = await UserModel.findById(userId);
    if (!user) {
      throw new NotFoundError("User not found.");
    }

    const patch: Partial<IUser> = {};
    if (updates.fullName !== undefined) {
      const trimmedName = updates.fullName.trim();
      if (trimmedName.length < 3) {
        throw new BadRequestError("Full name must be at least 3 characters.");
      }
      patch.fullName = trimmedName;
    }

    const phoneVal = updates.phone || updates.phoneNumber;
    if (phoneVal !== undefined && phoneVal.trim().length > 0) {
      const normalized = normalizeEthiopianPhone(phoneVal);
      if (!normalized) {
        throw new BadRequestError(
          "Please provide a valid Ethiopian phone number (+2519... or 09...).",
        );
      }
      if (normalized !== user.phone) {
        throw new BadRequestError("Phone number changes require OTP verification.");
      }
      const existingOwner = await UserModel.findOne({
        _id: { $ne: new mongoose.Types.ObjectId(userId) },
        phone: { $in: getPhoneVariants(normalized) },
      });
      if (existingOwner) {
        throw new ConflictError(
          "This phone number is already used by another account.",
        );
      }
      patch.phone = normalized;
    }

    const imgVal =
      updates.profileImage !== undefined
        ? updates.profileImage
        : updates.avatarUrl;
    if (imgVal !== undefined) patch.profileImage = imgVal;
    if (updates.profileImagePublicId !== undefined) {
      patch.profileImagePublicId = updates.profileImagePublicId;
    }

    if (updates.preferredLanguage !== undefined) {
      const language = updates.preferredLanguage.trim().toLowerCase();
      if (language !== "en" && language !== "am") {
        throw new BadRequestError("Preferred language must be en or am.");
      }
      patch.preferredLanguage = language;
    }

    if (updates.privacySettings !== undefined) {
      const currentPrivacy = user.privacySettings || {
        showPhoneInListings: true,
        showEmailInListings: false,
      };
      patch.privacySettings = {
        showPhoneInListings:
          updates.privacySettings.showPhoneInListings ??
          currentPrivacy.showPhoneInListings,
        showEmailInListings:
          updates.privacySettings.showEmailInListings ??
          currentPrivacy.showEmailInListings,
      };
    }

    if (updates.bio !== undefined) patch.bio = updates.bio.trim();
    if (updates.agencyName !== undefined)
      patch.agencyName = updates.agencyName.trim();
    if (updates.licenseNumber !== undefined)
      patch.licenseNumber = updates.licenseNumber.trim();
    if (updates.website !== undefined) patch.website = updates.website.trim();
    if (updates.socialLinks) patch.socialLinks = updates.socialLinks;

    const updated = await UserModel.findByIdAndUpdate(userId, patch, {
      returnDocument: 'after',
    });
    if (!updated) throw new NotFoundError("Failed to update profile.");

    return sanitizeUser(updated);
  }

  async deleteAccount(userId: string, currentPassword: string): Promise<void> {
    if (!mongoose.Types.ObjectId.isValid(userId)) {
      throw new NotFoundError("User not found.");
    }

    const user = await UserModel.findById(userId).select("+refreshTokens");
    if (!user) throw new NotFoundError("User not found.");

    const passwordMatches = await comparePassword(
      currentPassword,
      user.password,
    );
    if (!passwordMatches)
      throw new UnauthorizedError("Current password is incorrect.");

    const properties = await PropertyModel.find({ owner: userId }).select(
      "images",
    );
    const propertyIds = properties.map((property) => property._id);
    const imagePublicIds = properties.flatMap((property) =>
      property.images
        .map((image) => image.publicId)
        .filter((publicId): publicId is string => Boolean(publicId)),
    );
    if (user.profileImagePublicId)
      imagePublicIds.push(user.profileImagePublicId);

    await Promise.all(
      imagePublicIds.map((publicId) => imageService.deleteImage(publicId)),
    );

    await Promise.all([
      FavoriteModel.deleteMany({
        $or: [{ user: user._id }, { property: { $in: propertyIds } }],
      }),
      InquiryModel.deleteMany({
        $or: [
          { sender: user._id },
          { receiver: user._id },
          { property: { $in: propertyIds } },
        ],
      }),
      ReportModel.deleteMany({
        $or: [{ reporter: user._id }, { property: { $in: propertyIds } }],
      }),
      ReportModel.updateMany(
        { reviewedBy: user._id },
        { $unset: { reviewedBy: 1 } },
      ),
      PropertyModel.updateMany(
        { verifiedBy: user._id },
        { $unset: { verifiedBy: 1 } },
      ),
      NotificationModel.deleteMany({ user: user._id }),
      PropertyModel.deleteMany({ owner: user._id }),
    ]);

    await UserModel.deleteOne({ _id: user._id });
  }

  async changePassword(
    userId: string,
    currentPassword: string,
    newPassword: string,
  ): Promise<void> {
    if (!mongoose.Types.ObjectId.isValid(userId)) {
      throw new NotFoundError("User not found.");
    }
    const user = await UserModel.findById(userId);
    if (!user) throw new NotFoundError("User not found.");

    const isMatch = await comparePassword(currentPassword, user.password);
    if (!isMatch) throw new BadRequestError("Current password is incorrect.");

    if (currentPassword === newPassword) {
      throw new BadRequestError(
        "New password must be different from current password.",
      );
    }
    const passwordError = validatePasswordStrength(newPassword);
    if (passwordError) {
      throw new BadRequestError(passwordError);
    }

    const newHashed = await hashPassword(newPassword);
    // Revoke all existing refresh tokens so compromised sessions cannot persist
    await UserModel.findByIdAndUpdate(userId, {
      password: newHashed,
      refreshTokens: [],
    });
  }

  /**
   * Forgot password â€” generates a single-use RESET_PASSWORD OTP for phone recovery
   * while returning a consistent message to prevent user enumeration.
   */
  async forgotPassword(
    phoneOrEmail: string,
  ): Promise<{ message: string; devOtp?: string }> {
    const trimmed = phoneOrEmail.trim();
    const normalizedPhone = normalizeEthiopianPhone(trimmed);
    const query = normalizedPhone
      ? { phone: { $in: getPhoneVariants(normalizedPhone) } }
      : { email: trimmed.toLowerCase() };

    let devOtp: string | undefined;
    const user = await UserModel.findOne(query);
    if (user) {
      const otpCode = generateOtpCode();
      await UserModel.findByIdAndUpdate(user.id, {
        otpCodeHash: hashOtp(otpCode),
        otpExpiresAt: new Date(Date.now() + OTP_EXPIRY_MS),
        otpPurpose: "RESET_PASSWORD",
        otpAttempts: 0,
      });

      const smsResult = await smsService.sendOtpSms(
        user.phone,
        otpCode,
        "password recovery",
      );
      devOtp = smsResult.devOtp;
    }

    return {
      message: "If an account exists, a verification code has been sent.",
      ...(devOtp ? { devOtp } : {}),
    };
  }

  async resetPassword(
    rawPhone: string,
    code: string,
    newPassword: string,
  ): Promise<string> {
    const phone = normalizeEthiopianPhone(rawPhone);
    if (!phone) {
      throw new BadRequestError(
        "Please provide a valid Ethiopian phone number.",
      );
    }
    if (!code || !/^\d{6}$/.test(code.trim())) {
      throw new BadRequestError("Please enter the 6-digit verification code.");
    }
    const passwordError = validatePasswordStrength(newPassword);
    if (passwordError) {
      throw new BadRequestError(passwordError);
    }

    const user = await UserModel.findOne({
      phone: { $in: getPhoneVariants(phone) },
    }).select("+otpCodeHash +otpExpiresAt +otpPurpose +otpAttempts");
    if (
      !user ||
      !user.otpCodeHash ||
      !user.otpExpiresAt ||
      user.otpPurpose !== "RESET_PASSWORD"
    ) {
      throw new BadRequestError("Invalid or expired verification code.");
    }

    if (user.otpExpiresAt.getTime() < Date.now()) {
      throw new BadRequestError(
        "Verification code has expired. Please request a new one.",
      );
    }

    if ((user.otpAttempts || 0) >= MAX_OTP_ATTEMPTS) {
      throw new BadRequestError(
        "Too many attempts. Please request a new verification code.",
      );
    }

    if (hashOtp(code) !== user.otpCodeHash) {
      await UserModel.findByIdAndUpdate(user.id, { $inc: { otpAttempts: 1 } });
      throw new BadRequestError("Invalid verification code.");
    }

    const hashedPassword = await hashPassword(newPassword);
    // Revoke all existing refresh tokens after password reset
    await UserModel.findByIdAndUpdate(user.id, {
      password: hashedPassword,
      otpCodeHash: null,
      otpExpiresAt: null,
      otpPurpose: null,
      otpAttempts: 0,
      refreshTokens: [],
    });

    return "Password reset successfully. You can now sign in.";
  }

  /**
   * Send OTP to verify a user's new phone number before updating it.
   */
  async sendPhoneChangeOtp(
    userId: string,
    rawNewPhone: string,
  ): Promise<{ phone: string; message: string; devOtp?: string }> {
    if (!mongoose.Types.ObjectId.isValid(userId)) {
      throw new NotFoundError("User not found.");
    }

    const normalizedPhone = normalizeEthiopianPhone(rawNewPhone);
    if (!normalizedPhone) {
      throw new BadRequestError(
        "Please provide a valid Ethiopian phone number (e.g. 0912345678 or +251912345678).",
      );
    }

    const user = await UserModel.findById(userId).select("+otpLastSentAt");
    if (!user) {
      throw new NotFoundError("User not found.");
    }

    if (user.phone === normalizedPhone) {
      throw new BadRequestError(
        "New phone number must be different from your current phone number.",
      );
    }

    const existingOwner = await UserModel.findOne({
      _id: { $ne: new mongoose.Types.ObjectId(userId) },
      phone: { $in: getPhoneVariants(normalizedPhone) },
    });
    if (existingOwner) {
      throw new ConflictError(
        "This phone number is already registered to another account.",
      );
    }

    if (user.otpLastSentAt) {
      const elapsed = Date.now() - user.otpLastSentAt.getTime();
      if (elapsed < OTP_RESEND_COOLDOWN_MS) {
        const waitSeconds = Math.ceil(
          (OTP_RESEND_COOLDOWN_MS - elapsed) / 1000,
        );
        throw new BadRequestError(
          `Please wait ${waitSeconds}s before requesting a new verification code.`,
        );
      }
    }

    const otpCode = generateOtpCode();
    await UserModel.findByIdAndUpdate(userId, {
      pendingPhone: normalizedPhone,
      otpCodeHash: hashOtp(otpCode),
      otpExpiresAt: new Date(Date.now() + OTP_EXPIRY_MS),
      otpPurpose: "CHANGE_PHONE",
      otpAttempts: 0,
      otpLastSentAt: new Date(),
    });

    const smsResult = await smsService.sendOtpSms(
      normalizedPhone,
      otpCode,
      "phone change",
    );

    return {
      phone: normalizedPhone,
      ...(smsResult.devOtp ? { devOtp: smsResult.devOtp } : {}),
      message: `Verification code sent to ${normalizedPhone}.`,
    };
  }

  /**
   * Verify OTP and apply the pending phone number change, rotating tokens.
   */
  async verifyPhoneChangeOtp(
    userId: string,
    rawNewPhone: string,
    code: string,
  ): Promise<AuthResult> {
    if (!mongoose.Types.ObjectId.isValid(userId)) {
      throw new NotFoundError("User not found.");
    }

    const normalizedPhone = normalizeEthiopianPhone(rawNewPhone);
    if (!normalizedPhone) {
      throw new BadRequestError(
        "Please provide a valid Ethiopian phone number.",
      );
    }

    if (!code || !/^\d{6}$/.test(code.trim())) {
      throw new BadRequestError("Please enter the 6-digit verification code.");
    }

    const user = await UserModel.findById(userId).select(
      "+pendingPhone +otpCodeHash +otpExpiresAt +otpPurpose +otpAttempts",
    );
    if (
      !user ||
      !user.otpCodeHash ||
      !user.otpExpiresAt ||
      user.otpPurpose !== "CHANGE_PHONE" ||
      user.pendingPhone !== normalizedPhone
    ) {
      throw new BadRequestError(
        "No active phone change request found. Please request a new code.",
      );
    }

    if (user.otpExpiresAt.getTime() < Date.now()) {
      throw new BadRequestError(
        "Verification code has expired. Please request a new one.",
      );
    }

    if ((user.otpAttempts || 0) >= MAX_OTP_ATTEMPTS) {
      throw new BadRequestError(
        "Too many incorrect attempts. Please request a new verification code.",
      );
    }

    if (hashOtp(code) !== user.otpCodeHash) {
      await UserModel.findByIdAndUpdate(user.id, { $inc: { otpAttempts: 1 } });
      throw new BadRequestError("Invalid verification code. Please try again.");
    }

    const existingOwner = await UserModel.findOne({
      _id: { $ne: new mongoose.Types.ObjectId(userId) },
      phone: { $in: getPhoneVariants(normalizedPhone) },
    });
    if (existingOwner) {
      throw new ConflictError(
        "This phone number is already registered to another account.",
      );
    }

    const updated = await UserModel.findByIdAndUpdate(
      userId,
      {
        phone: normalizedPhone,
        isVerified: true,
        pendingPhone: null,
        otpCodeHash: null,
        otpExpiresAt: null,
        otpPurpose: null,
        otpAttempts: 0,
      },
      { returnDocument: 'after' },
    );

    if (!updated) {
      throw new NotFoundError("User account not found.");
    }

    const { accessToken, refreshToken } =
      await this.issueTokensForUser(updated);

    return {
      user: sanitizeUser(updated),
      token: accessToken,
      accessToken,
      refreshToken,
      message: "Phone number updated successfully.",
    };
  }
}

export const authService = new AuthService();
