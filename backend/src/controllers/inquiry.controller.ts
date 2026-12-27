import { Response, NextFunction } from 'express';
import { AuthenticatedRequest } from '../middleware/auth.middleware';
import { inquiryService } from '../services/inquiry.service';

export class InquiryController {

  async createInquiry(req: AuthenticatedRequest, res: Response, next: NextFunction) {
    try {
      const senderId = req.user!.id;
      const { propertyId } = req.params;
      const result = await inquiryService.createInquiry(senderId, propertyId, req.body);
      res.status(201).json({ success: true, data: { inquiry: result }, message: 'Inquiry sent successfully.' });
    } catch (err) { next(err); }
  }

  async getMyInquiries(req: AuthenticatedRequest, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const role = (req.query.role as any) || 'all';
      const page = parseInt(req.query.page as string) || 1;
      const limit = parseInt(req.query.limit as string) || 20;
      const result = await inquiryService.getMyInquiries(userId, role, page, limit);
      res.json({ success: true, data: result });
    } catch (err) { next(err); }
  }

  async getInquiryById(req: AuthenticatedRequest, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const { inquiryId } = req.params;
      const result = await inquiryService.getInquiryById(inquiryId, userId);
      res.json({ success: true, data: { inquiry: result } });
    } catch (err) { next(err); }
  }

  async replyToInquiry(req: AuthenticatedRequest, res: Response, next: NextFunction) {
    try {
      const ownerId = req.user!.id;
      const { inquiryId } = req.params;
      const { reply, status } = req.body;
      const result = await inquiryService.replyToInquiry(inquiryId, ownerId, reply, status);
      res.json({ success: true, data: { inquiry: result }, message: 'Reply sent.' });
    } catch (err) { next(err); }
  }

  async updateInquiryStatus(req: AuthenticatedRequest, res: Response, next: NextFunction) {
    try {
      const userId = req.user!.id;
      const { inquiryId } = req.params;
      const { status, landlordReply, reply } = req.body;
      const result = await inquiryService.updateInquiryStatus(
        inquiryId,
        userId,
        status,
        landlordReply || reply
      );
      res.json({ success: true, data: { inquiry: result } });
    } catch (err) { next(err); }
  }
}

export const inquiryController = new InquiryController();
