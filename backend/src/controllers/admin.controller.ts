import { Response, NextFunction } from 'express';
import { AuthenticatedRequest } from '../middleware/auth.middleware';
import { adminService } from '../services/admin.service';
import { agentApplicationService } from '../services/agent-application.service';
import { adminAuditLogService } from '../services/admin-audit-log.service';
import { AppSettingsModel, getAboutSettings } from '../models/app-settings.model';

function getRequestId(req: AuthenticatedRequest): string | undefined {
  return (req as { requestId?: string }).requestId || (req.headers['x-request-id'] as string | undefined);
}

export class AdminController {

  async getDashboard(req: AuthenticatedRequest, res: Response, next: NextFunction) {
    try {
      const stats = await adminService.getDashboardStats();
      res.json({ success: true, data: stats });
    } catch (err) { next(err); }
  }

  async getUsers(req: AuthenticatedRequest, res: Response, next: NextFunction) {
    try {
      const result = await adminService.getUsers({
        page: parseInt(req.query.page as string) || 1,
        limit: parseInt(req.query.limit as string) || 20,
        role: req.query.role as string,
        search: req.query.search as string,
        isActive: req.query.isActive !== undefined ? req.query.isActive === 'true' : undefined,
      });
      res.json({ success: true, data: result });
    } catch (err) { next(err); }
  }

  async updateUser(req: AuthenticatedRequest, res: Response, next: NextFunction) {
    try {
      const adminId = req.user!.id;
      const { userId } = req.params;
      const updated = await adminService.updateUser(adminId, userId, req.body);
      await adminAuditLogService.record({
        adminId,
        action: 'USER_UPDATED',
        targetEntity: 'User',
        targetId: userId,
        updatedValue: {
          isActive: req.body?.isActive,
          isIdentityVerified: req.body?.isIdentityVerified,
          role: req.body?.role,
        },
        requestId: getRequestId(req),
      });
      res.json({ success: true, data: { user: updated }, message: 'User updated.' });
    } catch (err) { next(err); }
  }

  async getAllProperties(req: AuthenticatedRequest, res: Response, next: NextFunction) {
    try {
      const result = await adminService.getAllProperties({
        page: parseInt(req.query.page as string) || 1,
        limit: parseInt(req.query.limit as string) || 20,
        status: req.query.status as string,
        city: req.query.city as string,
        search: req.query.search as string,
      });
      res.json({ success: true, data: result });
    } catch (err) { next(err); }
  }

  async verifyProperty(req: AuthenticatedRequest, res: Response, next: NextFunction) {
    try {
      const adminId = req.user!.id;
      const { propertyId } = req.params;
      const { action, note } = req.body;
      if (!['APPROVE', 'REJECT'].includes(action?.toUpperCase())) {
        res.status(400).json({ success: false, message: 'Action must be APPROVE or REJECT.' });
        return;
      }
      const result = await adminService.verifyProperty(adminId, propertyId, action.toUpperCase(), note);
      await adminAuditLogService.record({
        adminId,
        action: `PROPERTY_${action.toUpperCase()}D`,
        targetEntity: 'Property',
        targetId: propertyId,
        updatedValue: { status: result?.status },
        reason: note,
        requestId: getRequestId(req),
      });
      res.json({ success: true, data: { property: result }, message: `Property ${action}D.` });
    } catch (err) { next(err); }
  }

  async getReports(req: AuthenticatedRequest, res: Response, next: NextFunction) {
    try {
      const result = await adminService.getReports({
        page: parseInt(req.query.page as string) || 1,
        limit: parseInt(req.query.limit as string) || 20,
        status: req.query.status as string,
      });
      res.json({ success: true, data: result });
    } catch (err) { next(err); }
  }

  async updatePropertyPromotion(
    req: AuthenticatedRequest,
    res: Response,
    next: NextFunction,
  ) {
    try {
      const { propertyId } = req.params;
      const property = await adminService.updatePropertyPromotion(propertyId, {
        isFeatured: req.body?.isFeatured,
        isSponsored: req.body?.isSponsored,
      });
      await adminAuditLogService.record({
        adminId: req.user!.id,
        action: 'PROPERTY_PROMOTION_UPDATED',
        targetEntity: 'Property',
        targetId: propertyId,
        updatedValue: {
          isFeatured: property?.isFeatured,
          isSponsored: property?.isSponsored,
        },
        requestId: getRequestId(req),
      });
      res.json({
        success: true,
        data: { property },
        message: 'Property promotion flags updated.',
      });
    } catch (err) {
      next(err);
    }
  }

  async getAgentApplications(
    req: AuthenticatedRequest,
    res: Response,
    next: NextFunction,
  ) {
    try {
      const result = await adminService.getAgentApplications({
        page: parseInt(req.query.page as string) || 1,
        limit: parseInt(req.query.limit as string) || 20,
        status: req.query.status as string,
      });
      res.json({ success: true, data: result });
    } catch (err) {
      next(err);
    }
  }

  async reviewAgentApplication(
    req: AuthenticatedRequest,
    res: Response,
    next: NextFunction,
  ) {
    try {
      const { applicationId } = req.params;
      const { action, note } = req.body;
      const normalized = action?.toString().toUpperCase();
      if (!['APPROVE', 'REJECT'].includes(normalized)) {
        res.status(400).json({
          success: false,
          message: 'Action must be APPROVE or REJECT.',
        });
        return;
      }
      const application = await adminService.reviewAgentApplication(
        req.user!.id,
        applicationId,
        normalized,
        note,
      );
      await adminAuditLogService.record({
        adminId: req.user!.id,
        action: `AGENT_APPLICATION_${normalized}D`,
        targetEntity: 'AgentApplication',
        targetId: applicationId,
        updatedValue: { status: application?.status },
        reason: note,
        requestId: getRequestId(req),
      });
      res.json({
        success: true,
        data: { application },
        message: `Agent application ${normalized}D.`,
      });
    } catch (err) {
      next(err);
    }
  }

  async getAgentApplicationDocument(
    req: AuthenticatedRequest,
    res: Response,
    next: NextFunction,
  ) {
    try {
      const { applicationId } = req.params;
      const kind = req.query.kind === 'license' ? 'license' : 'identity';
      const access = await agentApplicationService.getDocumentAccess(
        applicationId,
        kind,
      );

      await adminAuditLogService.record({
        adminId: req.user!.id,
        action: 'AGENT_DOCUMENT_ACCESSED',
        targetEntity: 'AgentApplication',
        targetId: applicationId,
        updatedValue: { kind, mode: access.mode },
        requestId: getRequestId(req),
      });

      if (access.mode === 'local_file') {
        res.setHeader('Cache-Control', 'no-store');
        res.sendFile(access.filePath);
        return;
      }

      res.setHeader('Cache-Control', 'no-store');
      res.json({
        success: true,
        data: {
          url: access.url,
          expiresInSeconds: access.expiresInSeconds,
        },
      });
    } catch (err) {
      next(err);
    }
  }

  async handleReport(req: AuthenticatedRequest, res: Response, next: NextFunction) {
    try {
      const adminId = req.user!.id;
      const { reportId } = req.params;
      const { action, notes, suspendProperty } = req.body;
      if (!['RESOLVED', 'DISMISSED'].includes(action?.toUpperCase())) {
        res.status(400).json({ success: false, message: 'Action must be RESOLVED or DISMISSED.' });
        return;
      }
      const result = await adminService.handleReport(
        adminId,
        reportId,
        action.toUpperCase(),
        notes,
        Boolean(suspendProperty)
      );
      await adminAuditLogService.record({
        adminId,
        action: `REPORT_${action.toUpperCase()}`,
        targetEntity: 'Report',
        targetId: reportId,
        updatedValue: { action: action.toUpperCase(), suspendProperty: Boolean(suspendProperty) },
        reason: notes,
        requestId: getRequestId(req),
      });
      res.json({ success: true, data: { report: result }, message: `Report ${action}.` });
    } catch (err) { next(err); }
  }

  async getAuditLogs(req: AuthenticatedRequest, res: Response, next: NextFunction) {
    try {
      const result = await adminAuditLogService.list({
        page: parseInt(req.query.page as string) || 1,
        limit: parseInt(req.query.limit as string) || 25,
        action: req.query.action as string | undefined,
        targetEntity: req.query.targetEntity as string | undefined,
        adminId: req.query.adminId as string | undefined,
      });
      res.json({ success: true, data: result });
    } catch (err) { next(err); }
  }

  async updateProperty(req: AuthenticatedRequest, res: Response, next: NextFunction) {
    try {
      const { propertyId } = req.params;
      const property = await adminService.updateProperty(propertyId, req.body);
      await adminAuditLogService.record({
        adminId: req.user!.id,
        action: 'PROPERTY_UPDATED',
        targetEntity: 'Property',
        targetId: propertyId,
        updatedValue: {
          title: property?.title,
          status: property?.status,
          priceAmount: property?.price?.amount,
        },
        requestId: getRequestId(req),
      });
      res.json({ success: true, data: { property }, message: 'Property updated.' });
    } catch (err) { next(err); }
  }

  // Locations CRUD
  async getLocations(req: AuthenticatedRequest, res: Response, next: NextFunction) {
    try {
      const locations = await adminService.getAllLocations({
        type: req.query.type as string | undefined,
        region: req.query.region as string | undefined,
        city: req.query.city as string | undefined,
      });
      res.json({ success: true, data: { locations } });
    } catch (err) { next(err); }
  }

  async createLocation(req: AuthenticatedRequest, res: Response, next: NextFunction) {
    try {
      const location = (await adminService.createLocation(req.body)) as Record<string, any>;
      await adminAuditLogService.record({
        adminId: req.user!.id,
        action: 'LOCATION_CREATED',
        targetEntity: 'Location',
        targetId: String(location.id || ''),
        updatedValue: { type: location.type, name: location.name },
        requestId: getRequestId(req),
      });
      res.status(201).json({ success: true, data: { location }, message: 'Location created.' });
    } catch (err) { next(err); }
  }

  async updateLocation(req: AuthenticatedRequest, res: Response, next: NextFunction) {
    try {
      const location = await adminService.updateLocation(req.params.locationId, req.body);
      await adminAuditLogService.record({
        adminId: req.user!.id,
        action: 'LOCATION_UPDATED',
        targetEntity: 'Location',
        targetId: req.params.locationId,
        updatedValue: { name: location.name, isActive: location.isActive },
        requestId: getRequestId(req),
      });
      res.json({ success: true, data: { location }, message: 'Location updated.' });
    } catch (err) { next(err); }
  }

  async deleteLocation(req: AuthenticatedRequest, res: Response, next: NextFunction) {
    try {
      const deleted = await adminService.deleteLocation(req.params.locationId);
      await adminAuditLogService.record({
        adminId: req.user!.id,
        action: 'LOCATION_DELETED',
        targetEntity: 'Location',
        targetId: req.params.locationId,
        previousValue: { name: deleted.name },
        requestId: getRequestId(req),
      });
      res.json({ success: true, data: deleted, message: 'Location deleted.' });
    } catch (err) { next(err); }
  }

  // Amenities CRUD
  async getAmenities(_req: AuthenticatedRequest, res: Response, next: NextFunction) {
    try {
      const amenities = await adminService.getAllAmenities();
      res.json({ success: true, data: { amenities } });
    } catch (err) { next(err); }
  }

  async createAmenity(req: AuthenticatedRequest, res: Response, next: NextFunction) {
    try {
      const amenity = (await adminService.createAmenity(req.body)) as Record<string, any>;
      await adminAuditLogService.record({
        adminId: req.user!.id,
        action: 'AMENITY_CREATED',
        targetEntity: 'Amenity',
        targetId: String(amenity.id || ''),
        updatedValue: { name: amenity.name, category: amenity.category },
        requestId: getRequestId(req),
      });
      res.status(201).json({ success: true, data: { amenity }, message: 'Amenity created.' });
    } catch (err) { next(err); }
  }

  async updateAmenity(req: AuthenticatedRequest, res: Response, next: NextFunction) {
    try {
      const amenity = await adminService.updateAmenity(req.params.amenityId, req.body);
      await adminAuditLogService.record({
        adminId: req.user!.id,
        action: 'AMENITY_UPDATED',
        targetEntity: 'Amenity',
        targetId: req.params.amenityId,
        updatedValue: { name: amenity.name, category: amenity.category, isActive: amenity.isActive },
        requestId: getRequestId(req),
      });
      res.json({ success: true, data: { amenity }, message: 'Amenity updated.' });
    } catch (err) { next(err); }
  }

  async deleteAmenity(req: AuthenticatedRequest, res: Response, next: NextFunction) {
    try {
      const deleted = await adminService.deleteAmenity(req.params.amenityId);
      await adminAuditLogService.record({
        adminId: req.user!.id,
        action: 'AMENITY_DELETED',
        targetEntity: 'Amenity',
        targetId: req.params.amenityId,
        previousValue: { name: deleted.name },
        requestId: getRequestId(req),
      });
      res.json({ success: true, data: deleted, message: 'Amenity deleted.' });
    } catch (err) { next(err); }
  }

  // Notifications Send / Broadcast
  async sendNotification(req: AuthenticatedRequest, res: Response, next: NextFunction) {
    try {
      const result = await adminService.sendAdminNotification(req.body);
      await adminAuditLogService.record({
        adminId: req.user!.id,
        action: req.body?.broadcast ? 'NOTIFICATION_BROADCAST' : 'NOTIFICATION_SENT',
        targetEntity: 'Notification',
        targetId: req.body?.userId ? String(req.body.userId) : 'ALL_ACTIVE_USERS',
        updatedValue: { title: req.body?.title, deliveredCount: result.deliveredCount },
        requestId: getRequestId(req),
      });
      res.status(201).json({
        success: true,
        data: result,
        message: `Notification delivered to ${result.deliveredCount} user(s).`,
      });
    } catch (err) { next(err); }
  }

  // About Us / App Support Settings
  async getAboutSettings(_req: AuthenticatedRequest, res: Response, next: NextFunction) {
    try {
      const about = await getAboutSettings();
      res.json({ success: true, data: { about } });
    } catch (err) { next(err); }
  }

  async updateAboutSettings(req: AuthenticatedRequest, res: Response, next: NextFunction) {
    try {
      const patch = {
        appName: String(req.body?.appName ?? 'BETORA').trim() || 'BETORA',
        supportPhone: String(req.body?.supportPhone ?? '').trim(),
        supportEmail: String(req.body?.supportEmail ?? '').trim(),
        websiteUrl: String(req.body?.websiteUrl ?? '').trim(),
        privacyPolicy: String(req.body?.privacyPolicy ?? '').trim(),
        termsOfService: String(req.body?.termsOfService ?? '').trim(),
        updatedBy: req.user!.id,
      };
      const updated = await AppSettingsModel.findOneAndUpdate(
        { key: 'about' },
        { $set: patch },
        { upsert: true, returnDocument: 'after' },
      ).lean();

      await adminAuditLogService.record({
        adminId: req.user!.id,
        action: 'APP_ABOUT_UPDATED',
        targetEntity: 'AppSettings',
        targetId: 'about',
        updatedValue: {
          appName: patch.appName,
          hasPhone: Boolean(patch.supportPhone),
          hasEmail: Boolean(patch.supportEmail),
          hasWebsite: Boolean(patch.websiteUrl),
        },
        requestId: getRequestId(req),
      });

      res.json({
        success: true,
        data: {
          about: {
            appName: updated?.appName || 'BETORA',
            supportPhone: updated?.supportPhone || '',
            supportEmail: updated?.supportEmail || '',
            websiteUrl: updated?.websiteUrl || '',
            privacyPolicy: updated?.privacyPolicy || '',
            termsOfService: updated?.termsOfService || '',
            updatedAt: updated?.updatedAt || null,
          },
        },
        message: 'About Us settings updated.',
      });
    } catch (err) { next(err); }
  }

  // Admin Inquiries Management
  async getInquiries(req: AuthenticatedRequest, res: Response, next: NextFunction) {
    try {
      const result = await adminService.getInquiries({
        page: parseInt(req.query.page as string) || 1,
        limit: parseInt(req.query.limit as string) || 20,
        status: req.query.status as string | undefined,
        search: req.query.search as string | undefined,
      });
      res.json({ success: true, data: result });
    } catch (err) { next(err); }
  }

  async updateInquiryStatus(req: AuthenticatedRequest, res: Response, next: NextFunction) {
    try {
      const { inquiryId } = req.params;
      const status = String(req.body?.status || '').trim();
      const inquiry = await adminService.updateInquiryStatus(inquiryId, status);
      await adminAuditLogService.record({
        adminId: req.user!.id,
        action: 'INQUIRY_STATUS_UPDATED',
        targetEntity: 'Inquiry',
        targetId: inquiryId,
        updatedValue: { status: inquiry.status },
        requestId: getRequestId(req),
      });
      res.json({ success: true, data: { inquiry }, message: 'Inquiry status updated.' });
    } catch (err) { next(err); }
  }
}

export const adminController = new AdminController();
