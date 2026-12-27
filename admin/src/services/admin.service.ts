import { apiClient } from '@/lib/api';
import {
  AgentApplication,
  AgentItem,
  AmenityItem,
  AuditLogItem,
  DashboardStats,
  LocationItem,
  NotificationItem,
  Property,
  RentalRequest,
  ReportItem,
  User,
} from '@/types';

export interface ListMeta {
  page: number;
  limit: number;
  total: number;
  totalPages: number;
}

export const adminService = {
  // Dashboard
  async getDashboard(): Promise<DashboardStats> {
    const res = await apiClient.get('/api/admin/dashboard');
    return res.data.data as DashboardStats;
  },

  // Properties
  async getProperties(params: {
    page?: number;
    limit?: number;
    status?: string;
    city?: string;
    search?: string;
  }): Promise<{ properties: Property[] } & ListMeta> {
    const res = await apiClient.get('/api/admin/properties', { params });
    return res.data.data;
  },

  async updateProperty(
    propertyId: string,
    patch: {
      title?: string;
      description?: string;
      status?: string;
      priceAmount?: number;
      bedrooms?: number;
      bathrooms?: number;
      area?: number;
      isAvailable?: boolean;
      verificationNote?: string;
    },
  ): Promise<Property> {
    const res = await apiClient.patch(`/api/admin/properties/${propertyId}`, patch);
    return res.data.data.property as Property;
  },

  async verifyProperty(
    propertyId: string,
    action: 'APPROVE' | 'REJECT',
    note?: string,
  ): Promise<Property> {
    const res = await apiClient.patch(
      `/api/admin/properties/${propertyId}/verify`,
      { action, ...(note ? { note } : {}) },
    );
    return res.data.data.property as Property;
  },

  async updatePropertyPromotion(
    propertyId: string,
    patch: { isFeatured?: boolean; isSponsored?: boolean },
  ): Promise<Property> {
    const res = await apiClient.patch(
      `/api/admin/properties/${propertyId}/promotion`,
      patch,
    );
    return res.data.data.property as Property;
  },

  async deleteProperty(propertyId: string): Promise<void> {
    await apiClient.delete(`/api/properties/${propertyId}`);
  },

  // Users
  async getUsers(params: {
    page?: number;
    limit?: number;
    role?: string;
    search?: string;
    isActive?: boolean;
  }): Promise<{ users: User[] } & ListMeta> {
    const res = await apiClient.get('/api/admin/users', { params });
    return res.data.data;
  },

  async updateUser(
    userId: string,
    patch: {
      isActive?: boolean;
      isIdentityVerified?: boolean;
      role?: string;
    },
  ): Promise<User> {
    const res = await apiClient.patch(`/api/admin/users/${userId}`, patch);
    return res.data.data.user as User;
  },

  // Agent Applications
  async getAgentApplications(params: {
    page?: number;
    limit?: number;
    status?: string;
  }): Promise<{ applications: AgentApplication[] } & ListMeta> {
    const res = await apiClient.get('/api/admin/agent-applications', {
      params,
    });
    return res.data.data;
  },

  async reviewAgentApplication(
    applicationId: string,
    action: 'APPROVE' | 'REJECT',
    note?: string,
  ): Promise<AgentApplication> {
    const res = await apiClient.patch(
      `/api/admin/agent-applications/${applicationId}`,
      { action, ...(note ? { note } : {}) },
    );
    return res.data.data.application as AgentApplication;
  },

  async openAgentDocument(
    applicationId: string,
    kind: 'identity' | 'license',
  ): Promise<{ mode: 'signed_url' | 'blob'; url: string }> {
    const res = await apiClient.get(
      `/api/admin/agent-applications/${applicationId}/document`,
      {
        params: { kind },
        responseType: 'blob',
      },
    );
    const contentType = String(res.headers['content-type'] ?? '');
    if (contentType.includes('application/json')) {
      const text = await (res.data as Blob).text();
      const parsed = JSON.parse(text) as { data?: { url?: string } };
      if (!parsed.data?.url) {
        throw new Error('Signed URL unavailable.');
      }
      return { mode: 'signed_url', url: parsed.data.url };
    }
    const blobUrl = URL.createObjectURL(res.data as Blob);
    return { mode: 'blob', url: blobUrl };
  },

  // Agents Directory
  async getAgents(params: {
    page?: number;
    limit?: number;
    search?: string;
    city?: string;
    verifiedOnly?: boolean;
  }): Promise<{ agents: AgentItem[] } & ListMeta> {
    const res = await apiClient.get('/api/agents', { params });
    return res.data.data;
  },

  // Rental Requests
  async getRentalRequests(params: {
    page?: number;
    limit?: number;
    city?: string;
    search?: string;
    status?: string;
  }): Promise<{ requests: RentalRequest[] } & ListMeta> {
    const res = await apiClient.get('/api/rental-requests', { params });
    return res.data.data;
  },

  async updateRentalRequestStatus(
    requestId: string,
    status: 'ACTIVE' | 'FULFILLED' | 'CANCELLED',
  ): Promise<RentalRequest> {
    const res = await apiClient.patch(
      `/api/rental-requests/${requestId}/status`,
      { status },
    );
    return res.data.data.request as RentalRequest;
  },

  async deleteRentalRequest(requestId: string): Promise<void> {
    await apiClient.delete(`/api/rental-requests/${requestId}`);
  },

  // Inquiries (Admin)
  async getInquiries(params: {
    page?: number;
    limit?: number;
    status?: string;
    search?: string;
  }): Promise<{
    inquiries: Array<{
      id?: string;
      _id?: string;
      type?: string;
      message: string;
      status: string;
      contactPhone?: string;
      property?: { title?: string } | string;
      sender?: { fullName?: string; phone?: string } | string;
      receiver?: { fullName?: string; phone?: string } | string;
      createdAt?: string;
    }>;
  } & ListMeta> {
    const res = await apiClient.get('/api/admin/inquiries', { params });
    return res.data.data;
  },

  async updateInquiryStatus(inquiryId: string, status: string): Promise<void> {
    await apiClient.patch(`/api/admin/inquiries/${inquiryId}/status`, { status });
  },

  // Reports
  async getReports(params: {
    page?: number;
    limit?: number;
    status?: string;
  }): Promise<{ reports: ReportItem[] } & ListMeta> {
    const res = await apiClient.get('/api/admin/reports', { params });
    return res.data.data;
  },

  async handleReport(
    reportId: string,
    action: 'RESOLVED' | 'DISMISSED',
    options?: { notes?: string; suspendProperty?: boolean },
  ): Promise<ReportItem> {
    const res = await apiClient.patch(`/api/admin/reports/${reportId}`, {
      action,
      ...(options?.notes ? { notes: options.notes } : {}),
      suspendProperty: Boolean(options?.suspendProperty),
    });
    return res.data.data.report as ReportItem;
  },

  // Note: /api/admin/properties and /api/admin/users handle pagination, search, and filters.
  async getAdminLocations(params?: {
    type?: string;
    region?: string;
    city?: string;
  }): Promise<LocationItem[]> {
    const res = await apiClient.get('/api/admin/locations', { params });
    return (res.data?.data?.locations ?? []) as LocationItem[];
  },

  async createLocation(data: {
    type: 'REGION' | 'CITY' | 'SUB_CITY' | 'WOREDA' | 'NEIGHBORHOOD';
    name: string;
    nameAmharic?: string;
    region?: string;
    city?: string;
    order?: number;
  }): Promise<LocationItem> {
    const res = await apiClient.post('/api/admin/locations', data);
    return res.data.data.location as LocationItem;
  },

  async updateLocation(
    id: string,
    patch: { name?: string; nameAmharic?: string; isActive?: boolean; order?: number },
  ): Promise<LocationItem> {
    const res = await apiClient.patch(`/api/admin/locations/${id}`, patch);
    return res.data.data.location as LocationItem;
  },

  async deleteLocation(id: string): Promise<void> {
    await apiClient.delete(`/api/admin/locations/${id}`);
  },

  async getAdminAmenities(): Promise<AmenityItem[]> {
    const res = await apiClient.get('/api/admin/amenities');
    return (res.data?.data?.amenities ?? []) as AmenityItem[];
  },

  async createAmenity(data: {
    name: string;
    nameAmharic?: string;
    category: string;
    icon?: string;
    order?: number;
  }): Promise<AmenityItem> {
    const res = await apiClient.post('/api/admin/amenities', data);
    return res.data.data.amenity as AmenityItem;
  },

  async updateAmenity(
    id: string,
    patch: {
      name?: string;
      nameAmharic?: string;
      category?: string;
      icon?: string;
      isActive?: boolean;
      order?: number;
    },
  ): Promise<AmenityItem> {
    const res = await apiClient.patch(`/api/admin/amenities/${id}`, patch);
    return res.data.data.amenity as AmenityItem;
  },

  async deleteAmenity(id: string): Promise<void> {
    await apiClient.delete(`/api/admin/amenities/${id}`);
  },

  async sendAdminNotification(data: {
    title: string;
    body: string;
    userId?: string;
    broadcast?: boolean;
  }): Promise<{ deliveredCount: number; mode?: string }> {
    const res = await apiClient.post('/api/admin/notifications/send', data);
    return res.data.data as { deliveredCount: number; mode?: string };
  },

  // Audit Logs
  async getAuditLogs(params: {
    page?: number;
    limit?: number;
    action?: string;
    targetEntity?: string;
  }): Promise<{ logs: AuditLogItem[] } & ListMeta> {
    const res = await apiClient.get('/api/admin/audit-logs', { params });
    return res.data.data;
  },

  // App About Us / Support Settings
  async getAboutSettings(): Promise<{
    appName: string;
    supportPhone: string;
    supportEmail: string;
    websiteUrl: string;
    privacyPolicy: string;
    termsOfService: string;
  }> {
    const res = await apiClient.get('/api/admin/settings/about');
    return res.data.data.about;
  },

  async updateAboutSettings(data: {
    appName: string;
    supportPhone: string;
    supportEmail: string;
    websiteUrl: string;
    privacyPolicy: string;
    termsOfService: string;
  }) {
    const res = await apiClient.patch('/api/admin/settings/about', data);
    return res.data.data.about;
  },

  // Notifications
  async getNotifications(): Promise<{
    notifications: NotificationItem[];
    unreadCount?: number;
  }> {
    const res = await apiClient.get('/api/notifications');
    const data = res.data?.data ?? {};
    return {
      notifications: (data.notifications ?? []) as NotificationItem[],
      unreadCount: data.unreadCount as number | undefined,
    };
  },

  async markNotificationRead(id: string): Promise<void> {
    await apiClient.patch(`/api/notifications/${id}/read`);
  },

  async markAllNotificationsRead(): Promise<void> {
    await apiClient.patch('/api/notifications/read-all');
  },

  async deleteNotification(id: string): Promise<void> {
    await apiClient.delete(`/api/notifications/${id}`);
  },
};
