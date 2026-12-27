import mongoose, { Schema, Document } from "mongoose";

export type AgentApplicationStatus = "PENDING" | "APPROVED" | "REJECTED";

export interface IAgentApplication extends Document {
  user: mongoose.Types.ObjectId;
  fullName: string;
  phone: string;
  email?: string;
  agencyName: string;
  licenseNumber: string;
  city: string;
  bio: string;
  website?: string;
  identityDocumentUrl?: string;
  identityDocumentRef?: string;
  identityDocumentResourceType?: "image" | "raw";
  licenseDocumentUrl?: string;
  licenseDocumentRef?: string;
  licenseDocumentResourceType?: "image" | "raw";
  status: AgentApplicationStatus;
  adminNote?: string;
  reviewedBy?: mongoose.Types.ObjectId | null;
  reviewedAt?: Date | null;
  createdAt: Date;
  updatedAt: Date;
}

const agentApplicationSchema = new Schema<IAgentApplication>(
  {
    user: {
      type: Schema.Types.ObjectId,
      ref: "User",
      required: true,
      index: true,
    },
    fullName: { type: String, required: true, trim: true, maxlength: 120 },
    phone: { type: String, required: true, trim: true },
    email: { type: String, default: "", trim: true, lowercase: true },
    agencyName: { type: String, required: true, trim: true, maxlength: 150 },
    licenseNumber: { type: String, required: true, trim: true, maxlength: 80 },
    city: { type: String, required: true, trim: true, maxlength: 80 },
    bio: { type: String, default: "", trim: true, maxlength: 1000 },
    website: { type: String, default: "", trim: true },
    identityDocumentUrl: { type: String, default: "", trim: true, select: false },
    identityDocumentRef: { type: String, default: "", trim: true, select: false },
    identityDocumentResourceType: {
      type: String,
      enum: ["image", "raw"],
      default: "image",
      select: false,
    },
    licenseDocumentUrl: { type: String, default: "", trim: true, select: false },
    licenseDocumentRef: { type: String, default: "", trim: true, select: false },
    licenseDocumentResourceType: {
      type: String,
      enum: ["image", "raw"],
      default: "image",
      select: false,
    },
    status: {
      type: String,
      enum: ["PENDING", "APPROVED", "REJECTED"],
      default: "PENDING",
      uppercase: true,
      index: true,
    },
    adminNote: { type: String, default: "", trim: true },
    reviewedBy: { type: Schema.Types.ObjectId, ref: "User", default: null },
    reviewedAt: { type: Date, default: null },
  },
  {
    timestamps: true,
    toJSON: {
      virtuals: true,
      transform: (_doc, ret: Record<string, any>) => {
        if (ret._id) ret.id = ret._id.toString();
        delete ret._id;
        delete ret.__v;
        delete ret.identityDocumentUrl;
        delete ret.identityDocumentRef;
        delete ret.identityDocumentResourceType;
        delete ret.licenseDocumentUrl;
        delete ret.licenseDocumentRef;
        delete ret.licenseDocumentResourceType;
        return ret;
      },
    },
  },
);

agentApplicationSchema.index({ status: 1, createdAt: -1 });
agentApplicationSchema.index({ user: 1, status: 1 });

export const AgentApplicationModel = mongoose.model<IAgentApplication>(
  "AgentApplication",
  agentApplicationSchema,
);
