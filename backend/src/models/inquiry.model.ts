import mongoose, { Document, Schema, Types } from 'mongoose';

export type InquiryStatus =
  | 'NEW'
  | 'CONTACTED'
  | 'VIEWING_REQUESTED'
  | 'VIEWING_CONFIRMED'
  | 'COMPLETED'
  | 'REJECTED'
  | 'CANCELLED';

export type InquiryType = 'GENERAL' | 'VIEWING_REQUEST' | 'OFFER' | 'QUESTION';

export const INQUIRY_STATUSES: InquiryStatus[] = [
  'NEW', 'CONTACTED', 'VIEWING_REQUESTED', 'VIEWING_CONFIRMED',
  'COMPLETED', 'REJECTED', 'CANCELLED',
];

export interface IInquiry {
  property: Types.ObjectId;
  sender: Types.ObjectId;       // buyer / renter
  receiver: Types.ObjectId;     // property owner / agent
  type: InquiryType;
  message: string;
  status: InquiryStatus;
  contactPhone?: string;
  contactEmail?: string;
  preferredViewingDate?: Date;
  preferredViewingTime?: string;
  ownerReply?: string;
  repliedAt?: Date;
  createdAt?: Date;
  updatedAt?: Date;
}

export type InquiryDocument = Document & IInquiry;

const inquirySchema = new Schema<IInquiry>(
  {
    property: {
      type: Schema.Types.ObjectId,
      ref: 'Property',
      required: [true, 'Property reference is required'],
      index: true,
    },
    sender: {
      type: Schema.Types.ObjectId,
      ref: 'User',
      required: [true, 'Sender is required'],
      index: true,
    },
    receiver: {
      type: Schema.Types.ObjectId,
      ref: 'User',
      required: [true, 'Receiver is required'],
      index: true,
    },
    type: {
      type: String,
      enum: ['GENERAL', 'VIEWING_REQUEST', 'OFFER', 'QUESTION'],
      default: 'GENERAL',
    },
    message: {
      type: String,
      required: [true, 'Message is required'],
      trim: true,
      minlength: [5, 'Message must be at least 5 characters'],
      maxlength: [2000, 'Message must not exceed 2000 characters'],
    },
    status: {
      type: String,
      enum: INQUIRY_STATUSES,
      default: 'NEW',
      index: true,
    },
    contactPhone:          { type: String, trim: true, default: '' },
    contactEmail:          { type: String, trim: true, lowercase: true, default: '' },
    preferredViewingDate:  { type: Date, default: null },
    preferredViewingTime:  { type: String, trim: true, default: '' },
    ownerReply:            { type: String, trim: true, default: '' },
    repliedAt:             { type: Date, default: null },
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

inquirySchema.index({ sender: 1, createdAt: -1 });
inquirySchema.index({ receiver: 1, status: 1 });
inquirySchema.index({ property: 1, sender: 1 });

export const InquiryModel = mongoose.model<IInquiry>('Inquiry', inquirySchema);
