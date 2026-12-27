import mongoose, { Document, Schema, Types } from "mongoose";

// ─── Enums ────────────────────────────────────────────────────────────────────
export type PropertyType =
  | "APARTMENT"
  | "HOUSE"
  | "VILLA"
  | "CONDOMINIUM"
  | "STUDIO"
  | "ROOM"
  | "SHARED"
  | "COMMERCIAL"
  | "OFFICE"
  | "SHOP"
  | "LAND"
  | "BUILDING"
  | "OTHER";

export const PROPERTY_TYPES: PropertyType[] = [
  "APARTMENT",
  "HOUSE",
  "VILLA",
  "CONDOMINIUM",
  "STUDIO",
  "ROOM",
  "SHARED",
  "COMMERCIAL",
  "OFFICE",
  "SHOP",
  "LAND",
  "BUILDING",
  "OTHER",
];

export type ListingType = "RENT" | "SALE";
export const LISTING_TYPES: ListingType[] = ["RENT", "SALE"];

export type PriceType = "MONTHLY" | "YEARLY" | "DAILY" | "TOTAL";
export const PRICE_TYPES: PriceType[] = ["MONTHLY", "YEARLY", "DAILY", "TOTAL"];

export type PropertyStatus =
  | "DRAFT"
  | "PENDING_REVIEW"
  | "ACTIVE"
  | "REJECTED"
  | "SUSPENDED"
  | "EXPIRED"
  | "SOLD"
  | "RENTED";

export const PROPERTY_STATUSES: PropertyStatus[] = [
  "DRAFT",
  "PENDING_REVIEW",
  "ACTIVE",
  "REJECTED",
  "SUSPENDED",
  "EXPIRED",
  "SOLD",
  "RENTED",
];

// ─── Sub-document Interfaces ──────────────────────────────────────────────────
export interface IPropertyLocation {
  region: string;
  city: string;
  subCity?: string;
  woreda?: string;
  neighborhood?: string;
  specificArea?: string;
  landmark?: string;
  address?: string;
  latitude?: number | null;
  longitude?: number | null;
  point?: { type: "Point"; coordinates: [number, number] };
}

export interface IPropertyImage {
  url: string;
  publicId?: string;
  isCover?: boolean;
  order?: number;
}

export interface IPropertyPrice {
  amount: number; // primary price (rent or sale)
  currency: string; // default: ETB
  priceType: PriceType; // MONTHLY | DAILY | TOTAL
  isNegotiable?: boolean;
  deposit?: number;
  advanceMonths?: number;
  additionalCosts?: number;
  additionalCostsNote?: string;
  commission?: number;
  commissionNote?: string;
}

export type ContactMethod = "PHONE" | "TELEGRAM";
export type ListedByRole = "OWNER" | "AGENT";
export type FurnishingStatus =
  | "UNFURNISHED"
  | "SEMI_FURNISHED"
  | "FULLY_FURNISHED";

export interface IPropertyContactInfo {
  fullName: string;
  phoneNumber: string;
  alternativePhone?: string;
  preferredContact: ContactMethod;
}

// ─── Main Interface ───────────────────────────────────────────────────────────
export interface IProperty {
  id: string;
  owner: Types.ObjectId | any; // was: landlord — supports any role
  /** @deprecated use owner */
  landlord?: Types.ObjectId | any; // backward-compat alias

  title: string;
  description: string;
  propertyType: PropertyType;
  listingType: ListingType;

  // Pricing
  price: IPropertyPrice;
  /** @deprecated use price.amount */
  monthlyRent?: number; // backward-compat: derived from price.amount

  // Location
  location: IPropertyLocation;

  // Physical specs
  bedrooms: number;
  bathrooms: number;
  kitchens?: number;
  livingRooms?: number;
  floorNumber?: number;
  totalFloors?: number;
  buildingAge?: number;
  area: number; // floor area in m²
  landSize?: number; // land area in m² (for houses/land)

  // Features
  amenities: string[];
  isFurnished?: boolean;
  furnishingStatus?: FurnishingStatus;
  parkingAvailable?: boolean;

  // Media
  images: IPropertyImage[];
  videoUrl?: string;

  // Contact & Poster details
  contactInfo?: IPropertyContactInfo;
  listedByRole?: ListedByRole;
  additionalNotes?: string;

  // Availability & State
  isAvailable: boolean;
  isFeatured?: boolean;
  isSponsored?: boolean;
  status: PropertyStatus;
  verificationNote?: string; // admin rejection/approval note
  verifiedBy?: Types.ObjectId;
  verifiedAt?: Date;

  // Analytics
  viewCount: number;
  contactCount: number;
  favoriteCount: number;

  // Expiry
  expiresAt?: Date;
  availabilityReminderSentAt?: Date;

  createdAt?: Date;
  updatedAt?: Date;
}

export type PropertyDocument = Document & IProperty;

const geoPointSchema = new Schema(
  {
    type: {
      type: String,
      enum: ["Point"],
      required: true,
    },
    coordinates: {
      type: [Number],
      required: true,
      validate: {
        validator: (coordinates: number[]) => coordinates.length === 2,
        message: "A map point must include longitude and latitude.",
      },
    },
  },
  { _id: false },
);

// ─── Sub-schemas ──────────────────────────────────────────────────────────────
const propertyLocationSchema = new Schema<IPropertyLocation>(
  {
    region: {
      type: String,
      required: [true, "Region is required"],
      trim: true,
    },
    city: {
      type: String,
      required: [true, "City is required"],
      trim: true,
      index: true,
    },
    subCity: { type: String, default: "", trim: true },
    woreda: { type: String, default: "", trim: true },
    neighborhood: { type: String, default: "", trim: true },
    specificArea: { type: String, default: "", trim: true },
    landmark: { type: String, default: "", trim: true },
    address: { type: String, default: "", trim: true },
    latitude: { type: Number, default: null },
    longitude: { type: Number, default: null },
    point: {
      type: geoPointSchema,
      default: undefined,
    },
  },
  { _id: false },
);

const propertyImageSchema = new Schema<IPropertyImage>(
  {
    url: {
      type: String,
      required: [true, "Image URL is required"],
      trim: true,
    },
    publicId: { type: String, default: "", trim: true },
    isCover: { type: Boolean, default: false },
    order: { type: Number, default: 0 },
  },
  { _id: false },
);

const propertyPriceSchema = new Schema<IPropertyPrice>(
  {
    amount: {
      type: Number,
      required: [true, "Price amount is required"],
      min: [0, "Price cannot be negative"],
    },
    currency: { type: String, default: "ETB", trim: true, uppercase: true },
    priceType: { type: String, enum: PRICE_TYPES, default: "MONTHLY" },
    isNegotiable: { type: Boolean, default: false },
    deposit: { type: Number, default: 0, min: 0 },
    advanceMonths: { type: Number, default: 1, min: 1, max: 24 },
    additionalCosts: { type: Number, default: 0, min: 0 },
    additionalCostsNote: { type: String, default: "", trim: true },
    commission: { type: Number, default: 0, min: 0 },
    commissionNote: { type: String, default: "", trim: true },
  },
  { _id: false },
);

const propertyContactSchema = new Schema<IPropertyContactInfo>(
  {
    fullName: { type: String, default: "", trim: true },
    phoneNumber: { type: String, default: "", trim: true },
    alternativePhone: { type: String, default: "", trim: true },
    preferredContact: {
      type: String,
      enum: ["PHONE", "TELEGRAM"],
      default: "PHONE",
      uppercase: true,
    },
  },
  { _id: false },
);

// ─── Main Schema ──────────────────────────────────────────────────────────────
const propertySchema = new Schema<IProperty>(
  {
    owner: {
      type: Schema.Types.ObjectId,
      ref: "User",
      required: [true, "Property owner is required"],
      index: true,
    },
    title: {
      type: String,
      required: [true, "Property title is required"],
      trim: true,
      minlength: [3, "Title must be at least 3 characters"],
      maxlength: [150, "Title must not exceed 150 characters"],
    },
    description: {
      type: String,
      default: "",
      trim: true,
    },
    propertyType: {
      type: String,
      enum: PROPERTY_TYPES,
      required: [true, "Property type is required"],
      uppercase: true,
      index: true,
    },
    listingType: {
      type: String,
      enum: LISTING_TYPES,
      default: "RENT",
      uppercase: true,
      index: true,
    },
    price: {
      type: propertyPriceSchema,
      required: [true, "Price information is required"],
    },
    location: {
      type: propertyLocationSchema,
      required: [true, "Property location is required"],
    },
    bedrooms: { type: Number, default: 0, min: 0 },
    bathrooms: { type: Number, default: 0, min: 0 },
    kitchens: { type: Number, default: 0, min: 0 },
    livingRooms: { type: Number, default: 0, min: 0 },
    floorNumber: { type: Number, default: null },
    totalFloors: { type: Number, default: null },
    buildingAge: { type: Number, default: null, min: 0 },
    area: { type: Number, default: 0, min: 0 },
    landSize: { type: Number, default: null, min: 0 },
    amenities: { type: [String], default: [] },
    isFurnished: { type: Boolean, default: false },
    furnishingStatus: {
      type: String,
      enum: ["UNFURNISHED", "SEMI_FURNISHED", "FULLY_FURNISHED"],
      default: "UNFURNISHED",
      uppercase: true,
    },
    parkingAvailable: { type: Boolean, default: false },
    images: { type: [propertyImageSchema], default: [] },
    videoUrl: { type: String, default: "", trim: true },
    contactInfo: { type: propertyContactSchema, default: undefined },
    listedByRole: {
      type: String,
      enum: ["OWNER", "AGENT"],
      default: "OWNER",
      uppercase: true,
    },
    additionalNotes: { type: String, default: "", trim: true },
    isAvailable: { type: Boolean, default: true, index: true },
    isFeatured: { type: Boolean, default: false, index: true },
    isSponsored: { type: Boolean, default: false, index: true },
    status: {
      type: String,
      enum: PROPERTY_STATUSES,
      default: "PENDING_REVIEW",
      uppercase: true,
      index: true,
    },
    verificationNote: { type: String, default: "", trim: true },
    verifiedBy: { type: Schema.Types.ObjectId, ref: "User", default: null },
    verifiedAt: { type: Date, default: null },
    viewCount: { type: Number, default: 0, min: 0 },
    contactCount: { type: Number, default: 0, min: 0 },
    favoriteCount: { type: Number, default: 0, min: 0 },
    expiresAt: { type: Date, default: null },
    availabilityReminderSentAt: { type: Date, default: null },
  },
  {
    timestamps: true,
    toJSON: {
      virtuals: true,
      transform: (_doc, ret: Record<string, any>) => {
        ret.id = ret._id.toString();
        // backward compat: expose monthlyRent and landlord
        ret.monthlyRent = ret.price?.amount ?? 0;
        ret.landlord = ret.owner;
        delete ret._id;
        delete ret.__v;
        return ret;
      },
    },
  },
);

// ─── Virtuals ─────────────────────────────────────────────────────────────────
propertySchema.virtual("id").get(function () {
  return this._id.toHexString();
});

// Backward compat virtual
propertySchema.virtual("monthlyRent").get(function () {
  return this.price?.amount ?? 0;
});

propertySchema.virtual("landlord").get(function () {
  return this.owner;
});

// ─── Text Search Index ────────────────────────────────────────────────────────
propertySchema.index(
  {
    title: "text",
    description: "text",
    "location.city": "text",
    "location.subCity": "text",
    "location.neighborhood": "text",
    "location.specificArea": "text",
    "location.landmark": "text",
  },
  { name: "property_search_text" },
);

// ─── Compound Indexes for Common Queries ──────────────────────────────────────
propertySchema.index({ status: 1, isAvailable: 1, "location.city": 1 });
propertySchema.index({ "location.city": 1, propertyType: 1, listingType: 1 });
propertySchema.index({ owner: 1, status: 1 });
propertySchema.index({ "price.amount": 1 });
propertySchema.index({ bedrooms: 1 });
propertySchema.index({ createdAt: -1 });
propertySchema.index({ viewCount: -1 });
propertySchema.index({ favoriteCount: -1 });
propertySchema.index({ "location.point": "2dsphere" });
propertySchema.index({ status: 1, amenities: 1, isFurnished: 1 });
propertySchema.index({ status: 1, isFeatured: 1, createdAt: -1 });
propertySchema.index({ status: 1, isSponsored: 1, createdAt: -1 });
propertySchema.index({ status: 1, bathrooms: 1, parkingAvailable: 1 });

export const PropertyModel = mongoose.model<IProperty>(
  "Property",
  propertySchema,
);
