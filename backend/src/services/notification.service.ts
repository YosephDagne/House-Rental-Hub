import { NotificationModel } from '../models/notification.model';
import { BadRequestError } from '../utils/errors';
import mongoose from 'mongoose';

export class NotificationService {

  async getNotifications(userId: string, page = 1, limit = 30): Promise<any> {
    const skip = (page - 1) * limit;

    const [notifications, total, unreadCount] = await Promise.all([
      NotificationModel.find({ user: userId })
        .sort({ createdAt: -1 })
        .skip(skip)
        .limit(limit)
        .lean({ virtuals: true }),
      NotificationModel.countDocuments({ user: userId }),
      NotificationModel.countDocuments({ user: userId, isRead: false }),
    ]);

    return {
      notifications,
      total,
      unreadCount,
      page,
      limit,
      totalPages: Math.ceil(total / limit),
    };
  }

  async markAsRead(notificationId: string, userId: string): Promise<any> {
    if (!mongoose.Types.ObjectId.isValid(notificationId)) {
      throw new BadRequestError('Invalid notification ID.');
    }

    const updated = await NotificationModel.findOneAndUpdate(
      { _id: notificationId, user: userId },
      { isRead: true },
      { returnDocument: 'after' }
    );

    return updated;
  }

  async markAllRead(userId: string): Promise<{ modifiedCount: number }> {
    const result = await NotificationModel.updateMany(
      { user: userId, isRead: false },
      { isRead: true }
    );
    return { modifiedCount: result.modifiedCount };
  }

  async deleteNotification(notificationId: string, userId: string): Promise<void> {
    if (!mongoose.Types.ObjectId.isValid(notificationId)) {
      throw new BadRequestError('Invalid notification ID.');
    }
    await NotificationModel.findOneAndDelete({ _id: notificationId, user: userId });
  }
}

export const notificationService = new NotificationService();
