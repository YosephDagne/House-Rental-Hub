import { Router } from 'express';
import { requireAuth } from '../middleware/auth.middleware';
import { notificationController } from '../controllers/notification.controller';

const router = Router();

router.use(requireAuth);

// GET    /api/notifications           — list notifications
router.get('/', notificationController.getNotifications.bind(notificationController));

// PATCH  /api/notifications/read-all  — mark all as read
router.patch('/read-all', notificationController.markAllRead.bind(notificationController));

// PATCH  /api/notifications/:notificationId/read — mark one read
router.patch('/:notificationId/read', notificationController.markAsRead.bind(notificationController));

// DELETE /api/notifications/:notificationId — delete
router.delete('/:notificationId', notificationController.deleteNotification.bind(notificationController));

export default router;
