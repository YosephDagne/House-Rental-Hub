import { apiClient } from '@/lib/api';
import {
  AgentApplication,
  AgentItem,
  AmenityItem,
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
  }): Promise<{ properties: Property[] } & ListMeta> {
    const res = await apiClient.get('/api/admin/properties', { params });
    return res.data.data;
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

  // Locations & Amenities (read-only APIs)
  async getRegions(): Promise<LocationItem[]> {
    const res = await apiClient.get('/api/locations/regions');
    return (res.data?.data?.regions ?? res.data?.data ?? []) as LocationItem[];
  },

  async getCities(region: string): Promise<LocationItem[]> {
    const res = await apiClient.get('/api/locations/cities', {
      params: { region },
    });
    return (res.data?.data?.cities ?? res.data?.data ?? []) as LocationItem[];
  },

  async getSubCities(city: string): Promise<LocationItem[]> {
    const res = await apiClient.get('/api/locations/sub-cities', {
      params: { city },
    });
    return (res.data?.data?.subCities ??
      res.data?.data ??
      []) as LocationItem[];
  },

  async getAmenities(): Promise<AmenityItem[]> {
    const res = await apiClient.get('/api/locations/amenities');
    return (res.data?.data?.amenities ?? res.data?.data ?? []) as AmenityItem[];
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
