import dotenv from 'dotenv';
import path from 'path';

dotenv.config({ path: path.resolve(__dirname, '../../.env') });

const nodeEnv = process.env.NODE_ENV || 'development';
const isProduction = nodeEnv === 'production';

const weakSecrets = new Set([
  '',
  'renthub_ethiopia_default_secret_key',
  'replace_with_secure_secret',
  'replace_with_min_32_char_random_access_secret',
  'replace_with_different_min_32_char_refresh_secret',
  'secret',
  'changeme',
]);

const jwtSecret = process.env.JWT_SECRET || 'renthub_ethiopia_default_secret_key';
const jwtAccessSecret = process.env.JWT_ACCESS_SECRET || jwtSecret;
const jwtRefreshSecret =
  process.env.JWT_REFRESH_SECRET ||
  (isProduction ? '' : `${jwtAccessSecret}_refresh`);

const corsOriginRaw = (process.env.CORS_ORIGIN || (isProduction ? '' : '*')).trim();

const cloudinaryConfig = {
  cloudName: (process.env.CLOUDINARY_CLOUD_NAME || '').trim(),
  apiKey: (process.env.CLOUDINARY_API_KEY || '').trim(),
  apiSecret: (process.env.CLOUDINARY_API_SECRET || '').trim(),
};

const smsConfig = {
  provider: (process.env.SMS_PROVIDER || '').toLowerCase().trim(),
  afromessageToken: (
    process.env.AFROMESSAGE_API_TOKEN ||
    process.env.AFROMESSAGE_API_KEY ||
    ''
  ).trim(),
  afromessageSender: (process.env.AFROMESSAGE_SENDER || 'BETORA').trim(),
  afromessageFrom: (process.env.AFROMESSAGE_IDENTIFIER_ID || '').trim(),
  twilioAccountSid: (process.env.TWILIO_ACCOUNT_SID || '').trim(),
  twilioAuthToken: (process.env.TWILIO_AUTH_TOKEN || '').trim(),
  twilioFromNumber: (process.env.TWILIO_PHONE_NUMBER || '').trim(),
};

const mongodbUri =
  process.env.MONGODB_URI || 'mongodb://localhost:27017/House_Rent';

if (isProduction) {
  const errors: string[] = [];

  if (weakSecrets.has(jwtAccessSecret) || jwtAccessSecret.length < 32) {
    errors.push(
      'JWT_SECRET (or JWT_ACCESS_SECRET) must be a strong secret of at least 32 characters.'
    );
  }

  if (weakSecrets.has(jwtRefreshSecret) || jwtRefreshSecret.length < 32) {
    errors.push(
      'JWT_REFRESH_SECRET must be explicitly set and at least 32 characters.'
    );
  } else if (
    jwtRefreshSecret === jwtAccessSecret ||
    jwtRefreshSecret === `${jwtAccessSecret}_refresh` ||
    jwtRefreshSecret === `${jwtSecret}_refresh`
  ) {
    errors.push(
      'JWT_REFRESH_SECRET must be distinct from JWT_SECRET/JWT_ACCESS_SECRET (not identical or derived).'
    );
  }

  if (!corsOriginRaw || corsOriginRaw === '*' || corsOriginRaw.split(',').some((o) => o.trim() === '*')) {
    errors.push(
      'CORS_ORIGIN must specify explicit allowed origin(s) and must not contain wildcard "*".'
    );
  }

  if (
    !process.env.MONGODB_URI ||
    mongodbUri.includes('localhost') ||
    mongodbUri.includes('127.0.0.1')
  ) {
    errors.push(
      'MONGODB_URI must point to a managed production database (not localhost).'
    );
  }

  if (
    !cloudinaryConfig.cloudName ||
    !cloudinaryConfig.apiKey ||
    !cloudinaryConfig.apiSecret
  ) {
    errors.push(
      'CLOUDINARY_CLOUD_NAME, CLOUDINARY_API_KEY, and CLOUDINARY_API_SECRET are required in production.'
    );
  }

  const hasAfroMessage = Boolean(smsConfig.afromessageToken);
  const hasTwilio = Boolean(
    smsConfig.twilioAccountSid &&
      smsConfig.twilioAuthToken &&
      smsConfig.twilioFromNumber
  );
  if (!hasAfroMessage && !hasTwilio) {
    errors.push(
      'Real SMS provider credentials (AFROMESSAGE_API_TOKEN or TWILIO_ACCOUNT_SID/TWILIO_AUTH_TOKEN/TWILIO_PHONE_NUMBER) are required in production.'
    );
  }

  if (errors.length > 0) {
    throw new Error(
      `FATAL: Invalid production environment configuration:\n - ${errors.join('\n - ')}`
    );
  }
}

function parseBoolEnv(value: string | undefined, defaultValue: boolean): boolean {
  if (value === undefined || value.trim() === '') return defaultValue;
  const normalized = value.trim().toLowerCase();
  if (normalized === 'true' || normalized === '1' || normalized === 'yes') return true;
  if (normalized === 'false' || normalized === '0' || normalized === 'no') return false;
  return defaultValue;
}

export const config = {
  appName: 'BETORA',
  port: parseInt(process.env.PORT || '5000', 10),
  nodeEnv,
  isProduction,
  jwt: {
    secret: jwtSecret,
    expiresIn: process.env.JWT_EXPIRES_IN || '15m',
    accessSecret: jwtAccessSecret,
    accessExpiresIn:
      process.env.JWT_ACCESS_EXPIRES_IN || process.env.JWT_EXPIRES_IN || '15m',
    refreshSecret: jwtRefreshSecret,
    refreshExpiresIn: process.env.JWT_REFRESH_EXPIRES_IN || '30d',
  },
  corsOrigin: corsOriginRaw || '*',
  mongodbUri,
  cloudinary: cloudinaryConfig,
  sms: smsConfig,
  features: {
    // In production, new non-draft listings require admin review unless explicitly opted in.
    autoPublishListings: parseBoolEnv(
      process.env.AUTO_PUBLISH_LISTINGS,
      !isProduction
    ),
    enableBackgroundJobs: parseBoolEnv(
      process.env.ENABLE_BACKGROUND_JOBS,
      true
    ),
  },
};
