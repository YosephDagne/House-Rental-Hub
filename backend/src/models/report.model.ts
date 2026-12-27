import mongoose, { Document, Schema, Types } from 'mongoose';

export type ReportReason =
  | 'FRAUD'
  | 'DUPLICATE_LISTING'
  | 'INCORRECT_INFO'
  | 'FAKE_PROPERTY'
  | 'INAPPROPRIATE_CONTENT'
  | 'WRONG_PRICE'
  | 'ALREADY_SOLD_RENTED'
  | 'OTHER';

export type ReportStatus = 'PENDING' | 'REVIEWED' | 'RESOLVED' | 'DISMISSED';

export interface IReport {
  reporter: Types.ObjectId;
  property: Types.ObjectId;
  reason: ReportReason;
  description?: string;
  status: ReportStatus;
  adminNotes?: string;
  reviewedBy?: Types.ObjectId;
  reviewedAt?: Date;
  createdAt?: Date;
  updatedAt?: Date;
}

export type ReportDocument = Document & IReport;

const reportSchema = new Schema<IReport>(
  {
    reporter: { type: Schema.Types.ObjectId, ref: 'User', required: true, index: true },
    property: { type: Schema.Types.ObjectId, ref: 'Property', required: true, index: true },
    reason: {
      type: String,
      enum: [
        'FRAUD', 'DUPLICATE_LISTING', 'INCORRECT_INFO', 'FAKE_PROPERTY',
        'INAPPROPRIATE_CONTENT', 'WRONG_PRICE', 'ALREADY_SOLD_RENTED', 'OTHER',
      ],
      required: true,
    },
    description: { type: String, trim: true, default: '', maxlength: 1000 },
    status: {
      type: String,
      enum: ['PENDING', 'REVIEWED', 'RESOLVED', 'DISMISSED'],
      default: 'PENDING',
      index: true,
    },
    adminNotes:  { type: String, trim: true, default: '' },
    reviewedBy:  { type: Schema.Types.ObjectId, ref: 'User', default: null },
    reviewedAt:  { type: Date, default: null },
  },
  {
    timestamps: true,
    toJSON: {
      virtuals: true,
      transform: (_doc, ret: any) => {
        ret.id = ret._id.toString();
        delete ret._id;
        delete ret.__v;
        return ret;
      },
    },
  }
);

// One report per user per property
reportSchema.index({ reporter: 1, property: 1 }, { unique: true });

export const ReportModel = mongoose.model<IReport>('Report', reportSchema);
