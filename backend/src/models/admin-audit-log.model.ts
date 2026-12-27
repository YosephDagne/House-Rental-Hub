import mongoose, { Schema, Document } from 'mongoose';

export interface IAdminAuditLog extends Document {
  adminId: mongoose.Types.ObjectId;
  action: string;
  targetEntity: string;
  targetId: string;
  previousValue?: Record<string, unknown>;
  updatedValue?: Record<string, unknown>;
  reason?: string;
  requestId?: string;
  createdAt: Date;
}

const adminAuditLogSchema = new Schema<IAdminAuditLog>(
  {
    adminId: {
      type: Schema.Types.ObjectId,
      ref: 'User',
      required: true,
      index: true,
    },
    action: {
      type: String,
      required: true,
      trim: true,
      maxlength: 80,
      index: true,
    },
    targetEntity: {
      type: String,
      required: true,
      trim: true,
      maxlength: 60,
      index: true,
    },
    targetId: {
      type: String,
      required: true,
      trim: true,
      maxlength: 120,
      index: true,
    },
    previousValue: {
      type: Schema.Types.Mixed,
      default: undefined,
    },
    updatedValue: {
      type: Schema.Types.Mixed,
      default: undefined,
    },
    reason: {
      type: String,
      trim: true,
      maxlength: 500,
      default: undefined,
    },
    requestId: {
      type: String,
      trim: true,
      maxlength: 120,
      default: undefined,
    },
  },
  {
    timestamps: { createdAt: true, updatedAt: false },
    versionKey: false,
    collection: 'admin_audit_logs',
  },
);

adminAuditLogSchema.index({ createdAt: -1 });
adminAuditLogSchema.index({ targetEntity: 1, targetId: 1, createdAt: -1 });

// Enforce immutability at the Mongoose layer
const blockMutation = function (next: (err?: Error) => void) {
  next(new Error('AdminAuditLog records are immutable.'));
};
adminAuditLogSchema.pre('updateOne', blockMutation as never);
adminAuditLogSchema.pre('findOneAndUpdate', blockMutation as never);
adminAuditLogSchema.pre('deleteOne', blockMutation as never);
adminAuditLogSchema.pre('findOneAndDelete', blockMutation as never);

export const AdminAuditLogModel = mongoose.model<IAdminAuditLog>(
  'AdminAuditLog',
  adminAuditLogSchema,
);
