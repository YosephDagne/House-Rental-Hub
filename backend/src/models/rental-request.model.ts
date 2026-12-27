import mongoose, { Schema, Document } from "mongoose";

export type RentalRequestStatus = "ACTIVE" | "FULFILLED" | "CANCELLED";

export interface IRentalRequest extends Document {
  user: mongoose.Types.ObjectId;
  title: string;
  description: string;
  propertyType: string;
  city: string;
  subCity?: string;
  minBudget?: number;
  maxBudget: number;
  currency: string;
  bedrooms?: number;
  moveInDate?: Date | null;
  contactPhone: string;
  status: RentalRequestStatus;
  createdAt: Date;
  updatedAt: Date;
}

const rentalRequestSchema = new Schema<IRentalRequest>(
  {
    user: {
      type: Schema.Types.ObjectId,
      ref: "User",
      required: true,
      index: true,
    },
    title: {
      type: String,
      required: [true, "Title is required"],
      trim: true,
      minlength: 3,
      maxlength: 120,
    },
    description: {
      type: String,
      required: [true, "Description is required"],
      trim: true,
      minlength: 5,
      maxlength: 1000,
    },
    propertyType: {
      type: String,
      default: "APARTMENT",
      uppercase: true,
      trim: true,
      index: true,
    },
    city: {
      type: String,
      required: [true, "City is required"],
      trim: true,
      index: true,
    },
    subCity: { type: String, default: "", trim: true },
    minBudget: { type: Number, default: 0, min: 0 },
    maxBudget: {
      type: Number,
      required: [true, "Maximum budget is required"],
      min: 1,
    },
    currency: { type: String, default: "ETB", uppercase: true },
    bedrooms: { type: Number, default: 1, min: 0 },
    moveInDate: { type: Date, default: null },
    contactPhone: { type: String, required: true, trim: true },
    status: {
      type: String,
      enum: ["ACTIVE", "FULFILLED", "CANCELLED"],
      default: "ACTIVE",
      uppercase: true,
      index: true,
    },
  },
  {
    timestamps: true,
    toJSON: {
      virtuals: true,
      transform: (_doc, ret: Record<string, any>) => {
        if (ret._id) ret.id = ret._id.toString();
        delete ret._id;
        delete ret.__v;
        return ret;
      },
    },
  },
);

rentalRequestSchema.index({ status: 1, city: 1, createdAt: -1 });
rentalRequestSchema.index({ user: 1, status: 1, createdAt: -1 });

export const RentalRequestModel = mongoose.model<IRentalRequest>(
  "RentalRequest",
  rentalRequestSchema,
);
