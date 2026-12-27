import { Response, NextFunction } from 'express';
import { AuthenticatedRequest } from '../middleware/auth.middleware';
import { notificationService } from '../services/notification.service';

export class NotificationController {

  async getNotifications(req: AuthenticatedRequest, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const page = parseInt(req.query.page as string) || 1;
      const limit = parseInt(req.query.limit as string) || 30;
      const result = await notificationService.getNotifications(userId, page, limit);
      res.json({ success: true, data: result });
    } catch (err) { next(err); }
  }

  async markAsRead(req: AuthenticatedRequest, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const { notificationId } = req.params;
      const result = await notificationService.markAsRead(notificationId, userId);
      res.json({ success: true, data: { notification: result } });
    } catch (err) { next(err); }
  }

  async markAllRead(req: AuthenticatedRequest, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const result = await notificationService.markAllRead(userId);
      res.json({ success: true, data: result, message: 'All notifications marked as read.' });
    } catch (err) { next(err); }
  }

  async deleteNotification(req: AuthenticatedRequest, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const { notificationId } = req.params;
      await notificationService.deleteNotification(notificationId, userId);
      res.json({ success: true, message: 'Notification deleted.' });
    } catch (err) { next(err); }
  }
}

export const notificationController = new NotificationController();
