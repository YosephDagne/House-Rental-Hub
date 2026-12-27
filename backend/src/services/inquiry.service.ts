import mongoose from 'mongoose';
import { InquiryModel, IInquiry } from '../models/inquiry.model';
import { PropertyModel } from '../models/property.model';
import { NotFoundError, BadRequestError, ForbiddenError } from '../utils/errors';
import { createNotification } from '../models/notification.model';

const SENDER_FIELDS = 'fullName email phone profileImage';
const RECEIVER_FIELDS = 'fullName email phone profileImage';
const PROPERTY_FIELDS = 'title location price monthlyRent images propertyType listingType status';

export class InquiryService {

  async createInquiry(senderId: string, propertyId: string, data: {
    message: string;
    type?: IInquiry['type'];
    contactPhone?: string;
    contactEmail?: string;
    preferredViewingDate?: Date;
    preferredViewingTime?: string;
  }): Promise<any> {
    if (!mongoose.Types.ObjectId.isValid(propertyId)) {
      throw new BadRequestError('Invalid property ID.');
    }

    if (!data.message || !data.message.trim()) {
      throw new BadRequestError('Inquiry message cannot be empty.');
    }

    const property = await PropertyModel.findById(propertyId).select('owner title status');
    if (!property) throw new NotFoundError('Property not found.');
    if (property.status !== 'ACTIVE') {
      throw new BadRequestError('Cannot inquire about an inactive property.');
    }

    const receiverId = (property.owner as any)?.toString?.() || property.owner?.toString();

    if (senderId === receiverId) {
      throw new BadRequestError('You cannot send an inquiry about your own property.');
    }

    const inquiry: any = await (InquiryModel as any).create({
      property: propertyId,
      sender: senderId,
      receiver: receiverId,
      type: data.type || 'GENERAL',
      message: data.message.trim(),
      contactPhone: data.contactPhone || '',
      contactEmail: data.contactEmail || '',
      preferredViewingDate: data.preferredViewingDate ? new Date(data.preferredViewingDate) : undefined,
      preferredViewingTime: data.preferredViewingTime || '',
    });

    // Notify property owner
    await createNotification({
      userId: receiverId,
      type: 'NEW_INQUIRY',
      title: 'New Inquiry',
      body: `You have a new inquiry for "${property.title}"`,
      referenceId: inquiry.id || inquiry._id?.toString(),
      referenceType: 'Inquiry',
    });

    return inquiry.populate([
      { path: 'sender', select: SENDER_FIELDS },
      { path: 'receiver', select: RECEIVER_FIELDS },
      { path: 'property', select: PROPERTY_FIELDS },
    ]);
  }

  async getMyInquiries(userId: string, role: 'sent' | 'received' | 'all', page = 1, limit = 20): Promise<any> {
    const skip = (page - 1) * limit;
    let filter: any = {};

    if (role === 'sent') filter = { sender: userId };
    else if (role === 'received') filter = { receiver: userId };
    else filter = { $or: [{ sender: userId }, { receiver: userId }] };

    const [inquiries, total] = await Promise.all([
      InquiryModel.find(filter)
        .populate('sender', SENDER_FIELDS)
        .populate('receiver', RECEIVER_FIELDS)
        .populate('property', PROPERTY_FIELDS)
        .sort({ createdAt: -1 })
        .skip(skip)
        .limit(limit)
        .lean({ virtuals: true }),
      InquiryModel.countDocuments(filter),
    ]);

    return { inquiries, total, page, limit, totalPages: Math.ceil(total / limit) };
  }

  async getInquiryById(inquiryId: string, requestUserId: string): Promise<any> {
    if (!mongoose.Types.ObjectId.isValid(inquiryId)) {
      throw new BadRequestError('Invalid inquiry ID.');
    }

    const inquiry = await InquiryModel.findById(inquiryId)
      .populate('sender', SENDER_FIELDS)
      .populate('receiver', RECEIVER_FIELDS)
      .populate('property', PROPERTY_FIELDS);

    if (!inquiry) throw new NotFoundError('Inquiry not found.');

    const senderId = (inquiry.sender as any)?.id || inquiry.sender?.toString();
    const receiverId = (inquiry.receiver as any)?.id || inquiry.receiver?.toString();

    if (senderId !== requestUserId && receiverId !== requestUserId) {
      throw new ForbiddenError('You do not have access to this inquiry.');
    }

    return inquiry;
  }

  async replyToInquiry(inquiryId: string, ownerId: string, reply: string, newStatus?: string): Promise<any> {
    if (!mongoose.Types.ObjectId.isValid(inquiryId)) {
      throw new BadRequestError('Invalid inquiry ID.');
    }
    if (!reply || !reply.trim()) {
      throw new BadRequestError('Reply message cannot be empty.');
    }

    const inquiry = await InquiryModel.findById(inquiryId);
    if (!inquiry) throw new NotFoundError('Inquiry not found.');

    const receiverId = inquiry.receiver?.toString();
    if (receiverId !== ownerId) {
      throw new ForbiddenError('Only the property owner can reply to this inquiry.');
    }

    const allowedStatuses = ['PENDING', 'ACCEPTED', 'DECLINED', 'COMPLETED'];
    const update: any = {
      ownerReply: reply.trim(),
      repliedAt: new Date(),
    };
    if (newStatus) {
      const normalized = newStatus.toUpperCase();
      if (!allowedStatuses.includes(normalized)) {
        throw new BadRequestError('Invalid inquiry status.');
      }
      update.status = normalized;
    }

    const updated = await InquiryModel.findByIdAndUpdate(inquiryId, update, { returnDocument: 'after' })
      .populate('sender', SENDER_FIELDS)
      .populate('receiver', RECEIVER_FIELDS)
      .populate('property', PROPERTY_FIELDS);

    // Notify the original sender
    await createNotification({
      userId: inquiry.sender.toString(),
      type: 'INQUIRY_REPLY',
      title: 'Inquiry Reply',
      body: 'Your inquiry has received a response.',
      referenceId: inquiryId,
      referenceType: 'Inquiry',
    });

    return updated;
  }

  async updateInquiryStatus(
    inquiryId: string,
    userId: string,
    status: string,
    replyMessage?: string
  ): Promise<any> {
    if (!mongoose.Types.ObjectId.isValid(inquiryId)) {
      throw new BadRequestError('Invalid inquiry ID.');
    }

    const normalized = (status || '').toUpperCase().trim();
    if (!['PENDING', 'ACCEPTED', 'DECLINED', 'COMPLETED'].includes(normalized)) {
      throw new BadRequestError('Status must be PENDING, ACCEPTED, DECLINED, or COMPLETED.');
    }

    const inquiry = await InquiryModel.findById(inquiryId);
    if (!inquiry) throw new NotFoundError('Inquiry not found.');

    const senderId = inquiry.sender?.toString();
    const receiverId = inquiry.receiver?.toString();

    if (senderId !== userId && receiverId !== userId) {
      throw new ForbiddenError('You do not have access to this inquiry.');
    }

    // Only the property owner can accept or decline
    if ((normalized === 'ACCEPTED' || normalized === 'DECLINED') && receiverId !== userId) {
      throw new ForbiddenError('Only the property owner can accept or decline inquiries.');
    }

    const update: any = { status: normalized };
    if (replyMessage && replyMessage.trim() && receiverId === userId) {
      update.ownerReply = replyMessage.trim();
      update.repliedAt = new Date();
    }

    const updated = await InquiryModel.findByIdAndUpdate(
      inquiryId,
      update,
      { returnDocument: 'after' }
    )
      .populate('sender', SENDER_FIELDS)
      .populate('receiver', RECEIVER_FIELDS)
      .populate('property', PROPERTY_FIELDS);

    const notifyTarget = userId === receiverId ? senderId : receiverId;
    if (notifyTarget) {
      await createNotification({
        userId: notifyTarget,
        type: 'INQUIRY_REPLY',
        title: `Inquiry ${normalized.toLowerCase()}`,
        body: update.ownerReply
          ? `Owner replied: "${update.ownerReply}"`
          : `An inquiry status changed to ${normalized}.`,
        referenceId: inquiryId,
        referenceType: 'Inquiry',
      });
    }

    return updated;
  }
}

export const inquiryService = new InquiryService();
