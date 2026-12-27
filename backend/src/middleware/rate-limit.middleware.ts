import { Router } from 'express';
import rateLimit, { ipKeyGenerator } from 'express-rate-limit';

/**
 * Strict rate limiter for authentication endpoints.
 * Prevents brute-force attacks on login/register.
 */
export const authLimiter = rateLimit({
  windowMs: 15 * 60 * 1000, // 15 minutes
  max: 20, // 20 attempts per 15 min per IP
  standardHeaders: true,
  legacyHeaders: false,
  message: {
    success: false,
    message: 'Too many requests from this IP. Please try again after 15 minutes.',
  },
  skip: (req) => process.env.NODE_ENV === 'test',
});

/**
 * Moderate limiter for upload endpoints.
 */
export const uploadLimiter = rateLimit({
  windowMs: 60 * 1000, // 1 minute
  max: 10,
  standardHeaders: true,
  legacyHeaders: false,
  message: {
    success: false,
    message: 'Too many uploads. Please wait before uploading again.',
  },
  skip: (req) => process.env.NODE_ENV === 'test',
});

/**
 * Per-user rate limiter for property listing creation to deter spam/abuse.
 */
export const listingCreationLimiter = rateLimit({
  windowMs: 60 * 60 * 1000, // 1 hour
  max: 10,
  standardHeaders: true,
  legacyHeaders: false,
  keyGenerator: (req) => {
    const userId = (req as { user?: { id?: string } }).user?.id;
    return userId ? `user:${userId}` : ipKeyGenerator(req.ip || '');
  },
  message: {
    success: false,
    message: 'Listing creation limit reached. Please try again in an hour.',
  },
  skip: () => process.env.NODE_ENV === 'test',
});

/**
 * General API limiter for all other endpoints.
 */
export const apiLimiter = rateLimit({
  windowMs: 60 * 1000, // 1 minute
  max: 120, // 120 requests per minute per IP
  standardHeaders: true,
  legacyHeaders: false,
  message: {
    success: false,
    message: 'Too many requests. Please slow down.',
  },
  skip: (req) => process.env.NODE_ENV === 'test',
});
