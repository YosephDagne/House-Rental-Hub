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
// PATCH  /api/admin/properties/:propertyId
router.patch('/properties/:propertyId', adminController.updateProperty.bind(adminController));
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

// Inquiries
// GET    /api/admin/inquiries
router.get('/inquiries', adminController.getInquiries.bind(adminController));
// PATCH  /api/admin/inquiries/:inquiryId/status
router.patch('/inquiries/:inquiryId/status', adminController.updateInquiryStatus.bind(adminController));

// Locations CRUD
router.get('/locations', adminController.getLocations.bind(adminController));
router.post('/locations', adminController.createLocation.bind(adminController));
router.patch('/locations/:locationId', adminController.updateLocation.bind(adminController));
router.delete('/locations/:locationId', adminController.deleteLocation.bind(adminController));

// Amenities CRUD
router.get('/amenities', adminController.getAmenities.bind(adminController));
router.post('/amenities', adminController.createAmenity.bind(adminController));
router.patch('/amenities/:amenityId', adminController.updateAmenity.bind(adminController));
router.delete('/amenities/:amenityId', adminController.deleteAmenity.bind(adminController));

// System Notifications (targeted or broadcast)
router.post('/notifications/send', adminController.sendNotification.bind(adminController));

// App About Us / Support Settings
router.get('/settings/about', adminController.getAboutSettings.bind(adminController));
router.patch('/settings/about', adminController.updateAboutSettings.bind(adminController));

// Audit Logs (immutable)
// GET    /api/admin/audit-logs
router.get('/audit-logs', adminController.getAuditLogs.bind(adminController));

export default router;
