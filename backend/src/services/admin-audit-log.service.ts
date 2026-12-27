import mongoose from 'mongoose';
import { AdminAuditLogModel } from '../models/admin-audit-log.model';

const SENSITIVE_KEYS = new Set([
  'password',
  'passwordHash',
  'refreshToken',
  'refreshTokens',
  'accessToken',
  'otp',
  'identityDocumentUrl',
  'identityDocumentRef',
  'licenseDocumentUrl',
  'licenseDocumentRef',
  'email',
  'phone',
  'phoneNumber',
]);

function redactObject(
  input?: Record<string, unknown>,
): Record<string, unknown> | undefined {
  if (!input || typeof input !== 'object') return undefined;
  const output: Record<string, unknown> = {};
  for (const [key, value] of Object.entries(input)) {
    if (SENSITIVE_KEYS.has(key)) {
      output[key] = '[REDACTED]';
    } else {
      output[key] = value;
    }
  }
  return output;
}

export interface RecordAdminAuditInput {
  adminId: string;
  action: string;
  targetEntity: string;
  targetId: string;
  previousValue?: Record<string, unknown>;
  updatedValue?: Record<string, unknown>;
  reason?: string;
  requestId?: string;
}

export const adminAuditLogService = {
  async record(input: RecordAdminAuditInput): Promise<void> {
    try {
      if (!mongoose.Types.ObjectId.isValid(input.adminId)) return;
      await AdminAuditLogModel.create({
        adminId: new mongoose.Types.ObjectId(input.adminId),
        action: input.action,
        targetEntity: input.targetEntity,
        targetId: input.targetId,
        previousValue: redactObject(input.previousValue),
        updatedValue: redactObject(input.updatedValue),
        reason: input.reason,
        requestId: input.requestId,
      });
    } catch (error) {
      console.error('Failed to record admin audit log:', error);
    }
  },

  async list(params: {
    page?: number;
    limit?: number;
    action?: string;
    targetEntity?: string;
    adminId?: string;
  }) {
    const page = Math.max(1, Number(params.page) || 1);
    const limit = Math.min(100, Math.max(1, Number(params.limit) || 25));
    const filter: Record<string, unknown> = {};

    if (params.action) filter.action = params.action;
    if (params.targetEntity) filter.targetEntity = params.targetEntity;
    if (params.adminId && mongoose.Types.ObjectId.isValid(params.adminId)) {
      filter.adminId = new mongoose.Types.ObjectId(params.adminId);
    }

    const [logs, total] = await Promise.all([
      AdminAuditLogModel.find(filter)
        .sort({ createdAt: -1 })
        .skip((page - 1) * limit)
        .limit(limit)
        .populate('adminId', 'firstName lastName role')
        .lean(),
      AdminAuditLogModel.countDocuments(filter),
    ]);

    return {
      logs,
      page,
      limit,
      total,
      totalPages: Math.max(1, Math.ceil(total / limit)),
    };
  },
};
