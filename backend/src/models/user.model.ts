import mongoose, { Document, Schema } from "mongoose";

// ─── Role Definition ───────────────────────────────────────────────────────────
export type UserRole = "TENANT" | "BUYER" | "LANDLORD" | "AGENT" | "ADMIN";

export const USER_ROLES: UserRole[] = [
  "TENANT",
  "BUYER",
  "LANDLORD",
  "AGENT",
  "ADMIN",
];
export const PUBLIC_REGISTRATION_ROLES: UserRole[] = [
  "TENANT",
  "BUYER",
  "LANDLORD",
  "AGENT",
];

export type OtpPurpose = "REGISTER" | "RESET_PASSWORD" | "CHANGE_PHONE";
export type PreferredLanguage = "en" | "am";

export interface IUserPrivacySettings {
  showPhoneInListings: boolean;
  showEmailInListings: boolean;
}

// ─── Interface ────────────────────────────────────────────────────────────────
export interface IUser {
  id: string;
  fullName: string;
  email?: string;
  phone: string;
  phoneNumber?: string; // backward-compat alias (virtual)
  password: string; // hashed with bcrypt — never expose
  role: UserRole;
  profileImage?: string | null;
  profileImagePublicId?: string | null;
  avatarUrl?: string | null; // backward-compat alias (virtual)
  preferredLanguage?: PreferredLanguage;
  privacySettings?: IUserPrivacySettings;

  // Account state
  isActive: boolean;
  isVerified: boolean; // phone OTP verification
  isIdentityVerified: boolean; // document verification by admin

  // OTP state (single-use, hashed, expiring)
  otpCodeHash?: string | null;
  otpExpiresAt?: Date | null;
  otpPurpose?: OtpPurpose | null;
  pendingPhone?: string | null;
  otpAttempts?: number;
  otpLastSentAt?: Date | null;

  // Refresh token hashes (supports rotation and revocation)
  refreshTokens?: {
    tokenHash: string;
    expiresAt: Date;
    createdAt: Date;
  }[];

  // Optional address details
  city?: string;
  street?: string;

  // Agent / landlord professional profile
  agencyName?: string;
  licenseNumber?: string;
  bio?: string;
  website?: string;
  socialLinks?: {
    facebook?: string;
    telegram?: string;
    instagram?: string;
  };

  // Stats
  totalListings?: number;
  totalSales?: number;

  // Password reset
  passwordResetToken?: string;
  passwordResetExpires?: Date;

  createdAt?: Date;
  updatedAt?: Date;
}

export type UserDocument = Document & IUser;

// ─── Schema ───────────────────────────────────────────────────────────────────
const userSchema = new Schema<IUser>(
  {
    fullName: {
      type: String,
      required: [true, "Full name is required"],
      trim: true,
      minlength: [3, "Full name must be at least 3 characters"],
      maxlength: [100, "Full name must not exceed 100 characters"],
    },
    email: {
      type: String,
      required: false,
      unique: true,
      sparse: true,
      lowercase: true,
      trim: true,
      index: true,
    },
    phone: {
      type: String,
      required: [true, "Phone number is required"],
      unique: true,
      trim: true,
      index: true,
    },
    password: {
      type: String,
      required: [true, "Password is required"],
      select: true, // explicitly included; we strip it in sanitizeUser
    },
    role: {
      type: String,
      enum: USER_ROLES,
      default: "TENANT",
      uppercase: true,
      trim: true,
      index: true,
    },
    profileImage: {
      type: String,
      default: null,
    },
    profileImagePublicId: { type: String, default: null },
    preferredLanguage: { type: String, enum: ["en", "am"], default: "en" },
    privacySettings: {
      showPhoneInListings: { type: Boolean, default: true },
      showEmailInListings: { type: Boolean, default: false },
    },
    isActive: {
      type: Boolean,
      default: true,
      index: true,
    },
    isVerified: {
      type: Boolean,
      default: false, // Fixed: was true — should require verification
    },
    isIdentityVerified: {
      type: Boolean,
      default: false,
    },
    city: { type: String, trim: true, default: "" },
    street: { type: String, trim: true, default: "" },
    agencyName: { type: String, trim: true, default: "" },
    licenseNumber: { type: String, trim: true, default: "" },
    bio: { type: String, trim: true, default: "", maxlength: 1000 },
    website: { type: String, trim: true, default: "" },
    socialLinks: {
      facebook: { type: String, trim: true, default: "" },
      telegram: { type: String, trim: true, default: "" },
      instagram: { type: String, trim: true, default: "" },
    },
    totalListings: { type: Number, default: 0 },
    totalSales: { type: Number, default: 0 },
    passwordResetToken: { type: String, select: false },
    passwordResetExpires: { type: Date, select: false },
    otpCodeHash: { type: String, select: false },
    otpExpiresAt: { type: Date, select: false },
    otpPurpose: { type: String, select: false },
    otpAttempts: { type: Number, default: 0, select: false },
    otpLastSentAt: { type: Date, default: null, select: false },
    pendingPhone: { type: String, select: false }, // New field in schema
    refreshTokens: {
      type: [
        {
          tokenHash: { type: String, required: true },
          expiresAt: { type: Date, required: true },
          createdAt: { type: Date, default: Date.now },
        },
      ],
      default: [],
      select: false,
    },
  },
  {
    timestamps: true,
    toJSON: {
      virtuals: true,
      transform: (_doc, ret: Record<string, any>) => {
        if (ret._id) {
          ret.id = ret._id.toString();
        }
        ret.phoneNumber = ret.phone;
        ret.avatarUrl = ret.profileImage;
        delete ret._id;
        delete ret.__v;
        delete ret.password;
        delete ret.passwordResetToken;
        delete ret.passwordResetExpires;
        delete ret.otpCodeHash;
        delete ret.otpExpiresAt;
        delete ret.otpPurpose;
        delete ret.otpAttempts;
        delete ret.otpLastSentAt;
        delete ret.refreshTokens;
        delete ret.pendingPhone; // Ensure pendingPhone is not exposed
        return ret;
      },
    },
  },
);

// ─── Virtuals ─────────────────────────────────────────────────────────────────
userSchema.virtual("id").get(function () {
  return this._id?.toHexString?.() ?? "";
});

userSchema
  .virtual("phoneNumber")
  .get(function () {
    return this.phone;
  })
  .set(function (val: string) {
    this.phone = val;
  });

userSchema
  .virtual("avatarUrl")
  .get(function () {
    return this.profileImage;
  })
  .set(function (val: string | null) {
    this.profileImage = val;
  });

// ─── Model ────────────────────────────────────────────────────────────────────
export const UserModel = mongoose.model<IUser>("User", userSchema);

// ─── Types ────────────────────────────────────────────────────────────────────
export type UserSafeProfile = Omit<
  IUser,
  | "password"
  | "passwordResetToken"
  | "passwordResetExpires"
  | "otpCodeHash"
  | "otpExpiresAt"
  | "otpPurpose"
  | "otpAttempts"
>;

export function sanitizeUser(user: any): UserSafeProfile {
  if (!user) return {} as UserSafeProfile;
  const plain = typeof user.toJSON === "function" ? user.toJSON() : { ...user };
  const {
    password,
    passwordResetToken,
    passwordResetExpires,
    otpCodeHash,
    otpExpiresAt,
    otpPurpose,
    otpAttempts,
    ...safe
  } = plain;

  if (!safe.id && plain._id) safe.id = plain._id.toString();
  safe.phone = safe.phone || safe.phoneNumber || "";
  safe.phoneNumber = safe.phone;
  safe.profileImage = safe.profileImage ?? safe.avatarUrl ?? null;
  safe.avatarUrl = safe.profileImage;
  safe.isActive = safe.isActive !== undefined ? safe.isActive : true;
  safe.isVerified = safe.isVerified !== undefined ? safe.isVerified : false;
  safe.isIdentityVerified =
    safe.isIdentityVerified !== undefined ? safe.isIdentityVerified : false;
  return safe;
}
