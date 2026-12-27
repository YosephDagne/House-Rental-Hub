export type UserRole = 'TENANT' | 'BUYER' | 'LANDLORD' | 'AGENT' | 'ADMIN';

export type PropertyStatus =
  | 'ACTIVE'
  | 'DRAFT'
  | 'PENDING_REVIEW'
  | 'REJECTED'
  | 'INACTIVE'
  | 'RENTED'
  | 'SOLD'
  | 'EXPIRED'
  | 'SUSPENDED';

export type PropertyType =
  | 'APARTMENT'
  | 'HOUSE'
  | 'VILLA'
  | 'CONDOMINIUM'
  | 'STUDIO'
  | 'ROOM'
  | 'COMMERCIAL'
  | 'OFFICE'
  | 'SHOP'
  | 'LAND';

export type ListingType = 'RENT' | 'SALE';

export interface User {
  id: string;
  _id?: string;
  fullName: string;
  email?: string;
  phone: string;
  phoneNumber?: string;
  role: UserRole;
  profileImage?: string | null;
  agencyName?: string;
  licenseNumber?: string;
  city?: string;
  bio?: string;
  website?: string;
  isActive: boolean;
  isVerified: boolean;
  isIdentityVerified: boolean;
  totalListings?: number;
  createdAt?: string;
  updatedAt?: string;
}

export interface PropertyPrice {
  amount: number;
  currency?: string;
  priceType?: string;
  isNegotiable?: boolean;
}

export interface PropertyLocation {
  region: string;
  city: string;
  subCity?: string;
  woreda?: string;
  neighborhood?: string;
  specificArea?: string;
  landmark?: string;
  address?: string;
}

export interface PropertyImage {
  url: string;
  publicId?: string;
  isCover?: boolean;
}

export interface Property {
  id: string;
  _id?: string;
  title: string;
  description?: string;
  propertyType: PropertyType;
  listingType: ListingType;
  price: PropertyPrice;
  monthlyRent?: number;
  location: PropertyLocation;
  bedrooms: number;
  bathrooms: number;
  area: number;
  parkingAvailable?: boolean;
  isFurnished?: boolean;
  isAvailable: boolean;
  isFeatured?: boolean;
  isSponsored?: boolean;
  status: PropertyStatus;
  viewCount?: number;
  contactCount?: number;
  favoriteCount?: number;
  images?: PropertyImage[];
  owner?: User;
  verificationNote?: string;
  createdAt?: string;
  updatedAt?: string;
}

export interface AgentApplication {
  id: string;
  _id?: string;
  fullName: string;
  phone: string;
  email?: string;
  agencyName: string;
  licenseNumber: string;
  city: string;
  bio?: string;
  website?: string;
  status: 'PENDING' | 'APPROVED' | 'REJECTED';
  adminNote?: string;
  hasIdentityDocument?: boolean;
  hasLicenseDocument?: boolean;
  user?: User;
  createdAt?: string;
  reviewedAt?: string;
}

export interface AgentItem {
  id: string;
  fullName: string;
  phone: string;
  email?: string;
  profileImage?: string | null;
  role: UserRole;
  agencyName?: string;
  licenseNumber?: string;
  city?: string;
  bio?: string;
  isVerified: boolean;
  isIdentityVerified: boolean;
  activeListings: number;
  totalViews: number;
  specializations: string[];
  createdAt?: string;
}

export interface RentalRequest {
  id: string;
  _id?: string;
  title: string;
  description: string;
  propertyType: string;
  city: string;
  subCity?: string;
  minBudget?: number;
  maxBudget: number;
  bedrooms?: number;
  contactPhone: string;
  status: 'ACTIVE' | 'FULFILLED' | 'CANCELLED';
  user?: User;
  createdAt?: string;
}

export interface ReportItem {
  id: string;
  _id?: string;
  property?: Property | string;
  reporter?: User | string;
  reason: string;
  description?: string;
  status: 'PENDING' | 'RESOLVED' | 'DISMISSED';
  resolutionNotes?: string;
  createdAt?: string;
}

export interface NotificationItem {
  id: string;
  _id?: string;
  type: string;
  title: string;
  body: string;
  isRead: boolean;
  createdAt?: string;
}

export interface LocationItem {
  id?: string;
  _id?: string;
  type?: 'REGION' | 'CITY' | 'SUB_CITY' | 'WOREDA' | 'NEIGHBORHOOD';
  name: string;
  nameAmharic?: string;
  code?: string;
  region?: string;
  city?: string;
  subCity?: string;
  parentName?: string;
  isActive?: boolean;
  order?: number;
}

export interface AmenityItem {
  id?: string;
  _id?: string;
  name: string;
  nameAmharic?: string;
  category?: string;
  icon?: string;
  isActive?: boolean;
  order?: number;
}

export interface AuditLogItem {
  _id?: string;
  id?: string;
  adminId?: { _id?: string; fullName?: string; role?: string } | string;
  action: string;
  targetEntity: string;
  targetId: string;
  previousValue?: Record<string, unknown>;
  updatedValue?: Record<string, unknown>;
  reason?: string;
  requestId?: string;
  createdAt?: string;
}

export interface DashboardStats {
  users: {
    total: number;
    byRole: Record<string, number>;
  };
  properties: {
    total: number;
    active: number;
    pendingReview: number;
    rejected?: number;
    byType: { _id: string; count: number }[];
    topCities: { _id: string; count: number }[];
  };
  agentApplications?: {
    total: number;
    pending: number;
  };
  rentalRequests?: {
    total: number;
    active: number;
  };
  inquiries: {
    total: number;
  };
  reports: {
    total: number;
    pending: number;
  };
  recentActivities?: AuditLogItem[];
}

export interface ApiResponse<T> {
  success: boolean;
  message?: string;
  data: T;
}

export interface PaginatedResult<T> {
  page: number;
  limit: number;
  total: number;
  totalPages: number;
  items?: T[];
}
