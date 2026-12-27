import { Router } from 'express';
import { requireAuth } from '../middleware/auth.middleware';
import { inquiryController } from '../controllers/inquiry.controller';

const router = Router();

router.use(requireAuth);

// GET    /api/inquiries              — list my inquiries (sent/received/all)
router.get('/', inquiryController.getMyInquiries.bind(inquiryController));

// GET    /api/inquiries/:inquiryId   — get inquiry details
router.get('/:inquiryId', inquiryController.getInquiryById.bind(inquiryController));

// PATCH  /api/inquiries/:inquiryId/reply  — owner replies
router.patch('/:inquiryId/reply', inquiryController.replyToInquiry.bind(inquiryController));

// PATCH  /api/inquiries/:inquiryId/status — update status
router.patch('/:inquiryId/status', inquiryController.updateInquiryStatus.bind(inquiryController));

export default router;
