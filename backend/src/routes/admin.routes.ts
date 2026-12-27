import { Router } from 'express';
import { requireAuth, authorizeRoles } from '../middleware/auth.middleware';
import { adminController } from '../controllers/admin.controller';

const router = Router();

// All admin routes require authentication and ADMIN role
router.use(requireAuth);
router.use(authorizeRoles('ADMIN'));

// GET  /api/admin/dashboard
router.get('/dashboard', adminController.getDashboard.bind(adminController));

// Users
// GET    /api/admin/users
router.get('/users', adminController.getUsers.bind(adminController));
// PATCH  /api/admin/users/:userId
router.patch('/users/:userId', adminController.updateUser.bind(adminController));

// Properties
// GET    /api/admin/properties
router.get('/properties', adminController.getAllProperties.bind(adminController));
// PATCH  /api/admin/properties/:propertyId/verify
router.patch('/properties/:propertyId/verify', adminController.verifyProperty.bind(adminController));
// PATCH  /api/admin/properties/:propertyId/promotion
router.patch('/properties/:propertyId/promotion', adminController.updatePropertyPromotion.bind(adminController));

// Agent Applications
// GET    /api/admin/agent-applications
router.get('/agent-applications', adminController.getAgentApplications.bind(adminController));
// PATCH  /api/admin/agent-applications/:applicationId
router.patch('/agent-applications/:applicationId', adminController.reviewAgentApplication.bind(adminController));
// GET    /api/admin/agent-applications/:applicationId/document?kind=identity|license
router.get('/agent-applications/:applicationId/document', adminController.getAgentApplicationDocument.bind(adminController));

// Reports
// GET    /api/admin/reports
router.get('/reports', adminController.getReports.bind(adminController));
// PATCH  /api/admin/reports/:reportId
router.patch('/reports/:reportId', adminController.handleReport.bind(adminController));

// Audit Logs (immutable)
// GET    /api/admin/audit-logs
router.get('/audit-logs', adminController.getAuditLogs.bind(adminController));

export default router;
