import mongoose, { Document, Schema } from 'mongoose';

/**
 * Location reference data — seeded once, queried by client for dropdowns.
 * Structure: Region → Cities → Sub-cities → Woredas
 */
export interface ILocation {
  type: 'REGION' | 'CITY' | 'SUB_CITY' | 'WOREDA' | 'NEIGHBORHOOD';
  name: string;
  nameAmharic?: string;
  parentId?: mongoose.Types.ObjectId;
  parentName?: string;
  region?: string;
  city?: string;
  slug: string;
  isActive: boolean;
  order?: number;
}

export type LocationDocument = Document & ILocation;

const locationSchema = new Schema<ILocation>(
  {
    type: {
      type: String,
      enum: ['REGION', 'CITY', 'SUB_CITY', 'WOREDA', 'NEIGHBORHOOD'],
      required: true,
      index: true,
    },
    name:         { type: String, required: true, trim: true, index: true },
    nameAmharic:  { type: String, trim: true, default: '' },
    parentId:     { type: Schema.Types.ObjectId, ref: 'Location', default: null, index: true },
    parentName:   { type: String, trim: true, default: '' },
    region:       { type: String, trim: true, default: '' },
    city:         { type: String, trim: true, default: '' },
    slug:         { type: String, trim: true, lowercase: true, unique: true },
    isActive:     { type: Boolean, default: true },
    order:        { type: Number, default: 0 },
  },
  {
    timestamps: false,
    toJSON: {
      virtuals: true,
      transform: (_doc, ret: any) => {
        ret.id = ret._id.toString();
        delete ret._id;
        delete ret.__v;
        return ret;
      },
    },
  }
);

locationSchema.index({ type: 1, isActive: 1, order: 1 });
locationSchema.index({ city: 1, type: 1 });

export const LocationModel = mongoose.model<ILocation>('Location', locationSchema);
