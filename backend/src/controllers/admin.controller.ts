import { Response, NextFunction } from 'express';
import { AuthenticatedRequest } from '../middleware/auth.middleware';
import { adminService } from '../services/admin.service';
import { agentApplicationService } from '../services/agent-application.service';
import { adminAuditLogService } from '../services/admin-audit-log.service';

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
        updatedValue: { status: result?.status, verificationStatus: result?.verificationStatus },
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
}

export const adminController = new AdminController();
