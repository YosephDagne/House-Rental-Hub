import crypto from 'crypto';
import jwt from 'jsonwebtoken';
import { config } from '../config/env';

export interface ITokenPayload {
  userId: string;
  id?: string;
  email?: string;
  role: string;
  tokenType?: 'access' | 'refresh';
  jti?: string;
}

export function generateAccessToken(payload: {
  userId?: string;
  id?: string;
  email?: string;
  role: string;
}): string {
  const tokenPayload: ITokenPayload = {
    userId: payload.userId || payload.id || '',
    id: payload.userId || payload.id || '',
    email: payload.email,
    role: (payload.role || '').toUpperCase(),
    tokenType: 'access',
    jti: crypto.randomUUID(),
  };

  return jwt.sign(tokenPayload, config.jwt.accessSecret, {
    expiresIn: config.jwt.accessExpiresIn as jwt.SignOptions['expiresIn'],
  });
}

export function generateRefreshToken(payload: {
  userId?: string;
  id?: string;
  email?: string;
  role: string;
}): string {
  const tokenPayload: ITokenPayload = {
    userId: payload.userId || payload.id || '',
    id: payload.userId || payload.id || '',
    email: payload.email,
    role: (payload.role || '').toUpperCase(),
    tokenType: 'refresh',
    jti: crypto.randomUUID(),
  };

  return jwt.sign(tokenPayload, config.jwt.refreshSecret, {
    expiresIn: config.jwt.refreshExpiresIn as jwt.SignOptions['expiresIn'],
  });
}

export function verifyAccessToken(token: string): ITokenPayload | null {
  try {
    const decoded = jwt.verify(token, config.jwt.accessSecret) as ITokenPayload;
    if (decoded.tokenType && decoded.tokenType !== 'access') return null;
    return decoded;
  } catch {
    return null;
  }
}

export function verifyRefreshToken(token: string): ITokenPayload | null {
  try {
    const decoded = jwt.verify(token, config.jwt.refreshSecret) as ITokenPayload;
    if (decoded.tokenType !== 'refresh') return null;
    return decoded;
  } catch {
    return null;
  }
}

export function generateToken(payload: {
  userId?: string;
  id?: string;
  email?: string;
  role: string;
}): string {
  return generateAccessToken(payload);
}

export function verifyToken(token: string): ITokenPayload | null {
  return verifyAccessToken(token);
}
