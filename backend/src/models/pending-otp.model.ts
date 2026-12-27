import mongoose, { Schema } from 'mongoose';

export interface IPendingOtp {
  phone: string;
  otpCodeHash: string;
  expiresAt: Date;
  attempts: number;
  createdAt?: Date;
}

const pendingOtpSchema = new Schema<IPendingOtp>(
  {
    phone: {
      type: String,
      required: true,
      unique: true,
      trim: true,
      index: true,
    },
    otpCodeHash: {
      type: String,
      required: true,
    },
    expiresAt: {
      type: Date,
      required: true,
      index: { expires: 0 },
    },
    attempts: {
      type: Number,
      default: 0,
    },
  },
  { timestamps: true }
);

export const PendingOtpModel = mongoose.model<IPendingOtp>('PendingOtp', pendingOtpSchema);
