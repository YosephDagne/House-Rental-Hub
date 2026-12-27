import mongoose, { Document, Schema, Types } from 'mongoose';

export type NotificationType =
  | 'NEW_INQUIRY'
  | 'INQUIRY_REPLY'
  | 'NEW_MESSAGE'
  | 'VIEWING_REQUEST'
  | 'VIEWING_CONFIRMED'
  | 'VIEWING_CANCELLED'
  | 'PROPERTY_APPROVED'
  | 'PROPERTY_REJECTED'
  | 'PROPERTY_SUSPENDED'
  | 'PROPERTY_EXPIRED'
  | 'ACCOUNT_VERIFIED'
  | 'FAVORITE_PROPERTY_UPDATE'
  | 'SYSTEM';

export interface INotification {
  user: Types.ObjectId;
  type: NotificationType;
  title: string;
  body: string;
  isRead: boolean;
  referenceId?: string;    // property/inquiry/conversation ID
  referenceType?: string;  // 'Property' | 'Inquiry' | 'Conversation' etc.
  data?: Record<string, any>;
  createdAt?: Date;
}

export type NotificationDocument = Document & INotification;

const notificationSchema = new Schema<INotification>(
  {
    user: {
      type: Schema.Types.ObjectId,
      ref: 'User',
      required: true,
      index: true,
    },
    type: {
      type: String,
      enum: [
        'NEW_INQUIRY', 'INQUIRY_REPLY', 'NEW_MESSAGE',
        'VIEWING_REQUEST', 'VIEWING_CONFIRMED', 'VIEWING_CANCELLED',
        'PROPERTY_APPROVED', 'PROPERTY_REJECTED', 'PROPERTY_SUSPENDED', 'PROPERTY_EXPIRED',
        'ACCOUNT_VERIFIED', 'FAVORITE_PROPERTY_UPDATE', 'SYSTEM',
      ],
      required: true,
    },
    title:         { type: String, required: true, trim: true },
    body:          { type: String, required: true, trim: true },
    isRead:        { type: Boolean, default: false, index: true },
    referenceId:   { type: String, default: null },
    referenceType: { type: String, default: null },
    data:          { type: Schema.Types.Mixed, default: {} },
  },
  {
    timestamps: { createdAt: true, updatedAt: false },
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

notificationSchema.index({ user: 1, isRead: 1, createdAt: -1 });

export const NotificationModel = mongoose.model<INotification>('Notification', notificationSchema);

// ─── Helper: Create a notification ───────────────────────────────────────────
export async function createNotification(data: {
  userId: string | Types.ObjectId;
  type: NotificationType;
  title: string;
  body: string;
  referenceId?: string;
  referenceType?: string;
  extraData?: Record<string, any>;
}): Promise<void> {
  try {
    await NotificationModel.create({
      user: data.userId,
      type: data.type,
      title: data.title,
      body: data.body,
      referenceId: data.referenceId,
      referenceType: data.referenceType,
      data: data.extraData || {},
    });
  } catch (err) {
    // Non-critical: log and continue — notification failure shouldn't break the main flow
    console.error('[Notification] Failed to create notification:', err);
  }
}
