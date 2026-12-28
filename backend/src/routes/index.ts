import { Router } from 'express';
import mongoose from 'mongoose';
import authRoutes from './auth.routes';
import propertyRoutes from './property.routes';
import uploadRoutes from './upload.routes';
import favoriteRoutes from './favorite.routes';
import inquiryRoutes from './inquiry.routes';
import notificationRoutes from './notification.routes';
import locationRoutes from './location.routes';
import adminRoutes from './admin.routes';
import rentalRequestRoutes from './rental-request.routes';
import agentApplicationRoutes from './agent-application.routes';
import agentRoutes from './agent.routes';
import { getAboutSettings } from '../models/app-settings.model';

const router = Router();

// ── Health Check (Liveness + DB Readiness) ────────────────────────────────────
router.get('/health', (_req, res) => {
  const dbReady = mongoose.connection.readyState === 1;
  res.status(dbReady ? 200 : 503).json({
    status: dbReady ? 'online' : 'degraded',
    database: dbReady ? 'connected' : 'disconnected',
    app: 'BETORA API',
    version: '2.0.0',
    timestamp: new Date().toISOString(),
    environment: process.env.NODE_ENV || 'development',
  });
});

// ── Route Modules ─────────────────────────────────────────────────────────────
router.use('/auth', authRoutes);
router.use('/properties', propertyRoutes);
router.use('/favorites', favoriteRoutes);
router.use('/inquiries', inquiryRoutes);
router.use('/notifications', notificationRoutes);
router.use('/locations', locationRoutes);
router.use('/admin', adminRoutes);
router.use('/upload', uploadRoutes);
router.use('/rental-requests', rentalRequestRoutes);
router.use('/agent-applications', agentApplicationRoutes);
router.use('/agents', agentRoutes);

// Public app About Us / support info (editable from Admin Settings)
router.get('/settings/about', async (_req, res, next) => {
  try {
    const about = await getAboutSettings();
    res.json({ success: true, data: { about } });
  } catch (err) {
    next(err);
  }
});

export default router;
