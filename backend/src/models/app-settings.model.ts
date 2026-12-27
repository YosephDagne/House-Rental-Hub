import mongoose, { Schema, Document } from 'mongoose';

export interface IAppSettings extends Document {
  key: string;
  appName: string;
  supportPhone: string;
  supportEmail: string;
  websiteUrl: string;
  privacyPolicy: string;
  termsOfService: string;
  updatedBy?: mongoose.Types.ObjectId;
  updatedAt: Date;
}

const appSettingsSchema = new Schema<IAppSettings>(
  {
    key: {
      type: String,
      required: true,
      unique: true,
      default: 'about',
    },
    appName: { type: String, trim: true, default: 'BETORA' },
    supportPhone: { type: String, trim: true, default: '' },
    supportEmail: { type: String, trim: true, default: '' },
    websiteUrl: { type: String, trim: true, default: '' },
    privacyPolicy: { type: String, trim: true, default: '' },
    termsOfService: { type: String, trim: true, default: '' },
    updatedBy: { type: Schema.Types.ObjectId, ref: 'User', default: null },
  },
  {
    timestamps: true,
    collection: 'app_settings',
  },
);

export const AppSettingsModel = mongoose.model<IAppSettings>(
  'AppSettings',
  appSettingsSchema,
);

export async function getAboutSettings() {
  const doc = await AppSettingsModel.findOne({ key: 'about' }).lean();
  return {
    appName: doc?.appName || 'BETORA',
    supportPhone: doc?.supportPhone || '',
    supportEmail: doc?.supportEmail || '',
    websiteUrl: doc?.websiteUrl || '',
    privacyPolicy: doc?.privacyPolicy || '',
    termsOfService: doc?.termsOfService || '',
    updatedAt: doc?.updatedAt || null,
  };
}
