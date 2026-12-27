import { Request, Response, NextFunction } from 'express';
import { PUBLIC_REGISTRATION_ROLES } from '../models/user.model';
import { validatePasswordStrength } from '../utils/password';

export function normalizeEthiopianPhone(raw: unknown): string | null {
  if (raw === undefined || raw === null) return null;
  const cleaned = raw.toString().replace(/[\s\-()]/g, '');
  const phoneRegex = /^(\+251|251|0)?[79]\d{8}$/;
  if (!cleaned || !phoneRegex.test(cleaned)) {
    return null;
  }

  let normalized = cleaned;
  if (normalized.startsWith('+251')) {
    return normalized;
  }
  if (normalized.startsWith('251')) {
    return `+${normalized}`;
  }
  if (normalized.startsWith('0')) {
    return `+251${normalized.slice(1)}`;
  }
  return `+251${normalized}`;
}

export function validateRegister(req: Request, res: Response, next: NextFunction): void {
  const { firstName, lastName, email, password, confirmPassword, role, city, street } = req.body;
  const rawPhone = req.body.phone || req.body.phoneNumber;

  // Support both fullName and firstName + lastName
  let fullName = typeof req.body.fullName === 'string' ? req.body.fullName.trim() : '';
  if (!fullName && (typeof firstName === 'string' || typeof lastName === 'string')) {
    fullName = [firstName, lastName]
      .filter((v): v is string => typeof v === 'string' && v.trim().length > 0)
      .map((v) => v.trim())
      .join(' ');
  }

  if (!fullName || fullName.length < 3) {
    res.status(400).json({
      success: false,
      message: 'First and last name are required (at least 3 characters total).',
    });
    return;
  }

  const normalizedPhone = normalizeEthiopianPhone(rawPhone);
  if (!normalizedPhone) {
    res.status(400).json({
      success: false,
      message: 'A valid Ethiopian phone number is required (e.g. 0912345678 or +251912345678).',
    });
    return;
  }

  // Email is optional for phone-first registration, validated only if provided
  if (email !== undefined && email !== null && String(email).trim() !== '') {
    const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
    if (!emailRegex.test(String(email).trim())) {
      res.status(400).json({
        success: false,
        message: 'Please provide a valid email address.',
      });
      return;
    }
    req.body.email = String(email).trim().toLowerCase();
  } else {
    delete req.body.email;
  }

  const passwordError = validatePasswordStrength(password);
  if (passwordError) {
    res.status(400).json({
      success: false,
      message: passwordError,
    });
    return;
  }

  if (typeof confirmPassword !== 'string' || confirmPassword.length === 0) {
    res.status(400).json({
      success: false,
      message: 'Password confirmation is required.',
    });
    return;
  }

  if (password !== confirmPassword) {
    res.status(400).json({
      success: false,
      message: 'Passwords do not match.',
    });
    return;
  }

  const normalizedRole = (role || 'TENANT').toString().trim().toUpperCase();

  // Block ADMIN from public registration
  if (normalizedRole === 'ADMIN') {
    res.status(403).json({
      success: false,
      message: 'Administrative accounts cannot be created via public registration.',
    });
    return;
  }

  // Allow TENANT, BUYER, LANDLORD, AGENT
  if (!PUBLIC_REGISTRATION_ROLES.includes(normalizedRole as any)) {
    res.status(400).json({
      success: false,
      message: `Role must be one of: ${PUBLIC_REGISTRATION_ROLES.join(', ')}.`,
    });
    return;
  }

  req.body.fullName = fullName;
  req.body.phone = normalizedPhone;
  req.body.phoneNumber = normalizedPhone;
  req.body.role = normalizedRole;
  req.body.city = typeof city === 'string' ? city.trim() : '';
  req.body.street = typeof street === 'string' ? street.trim() : '';

  next();
}

export function validateLogin(req: Request, res: Response, next: NextFunction): void {
  const { phone, phoneNumber, email, identifier, password } = req.body;
  const rawIdentifier = (phone || phoneNumber || identifier || email || '').toString().trim();

  if (!rawIdentifier || typeof password !== 'string' || password.length === 0) {
    res.status(400).json({
      success: false,
      message: 'Phone number and password are required.',
    });
    return;
  }

  const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
  const normalizedPhone = normalizeEthiopianPhone(rawIdentifier);

  if (normalizedPhone) {
    req.body.phone = normalizedPhone;
    req.body.phoneNumber = normalizedPhone;
    req.body.identifier = normalizedPhone;
  } else if (emailRegex.test(rawIdentifier)) {
    req.body.email = rawIdentifier.toLowerCase();
    req.body.identifier = rawIdentifier.toLowerCase();
  } else {
    res.status(400).json({
      success: false,
      message: 'Please enter a valid Ethiopian phone number (e.g. +251912345678).',
    });
    return;
  }

  next();
}

export function validateChangePassword(req: Request, res: Response, next: NextFunction): void {
  const { currentPassword, newPassword, confirmPassword } = req.body;

  if (typeof currentPassword !== 'string' || currentPassword.length === 0) {
    res.status(400).json({
      success: false,
      message: 'Current password is required.',
    });
    return;
  }

  const passwordError = validatePasswordStrength(newPassword);
  if (passwordError) {
    res.status(400).json({
      success: false,
      message: passwordError,
    });
    return;
  }

  if (confirmPassword !== undefined && confirmPassword !== newPassword) {
    res.status(400).json({
      success: false,
      message: 'New password and confirmation do not match.',
    });
    return;
  }

  next();
}

export function validateResetPassword(req: Request, res: Response, next: NextFunction): void {
  const rawPhone = req.body.phone || req.body.phoneNumber;
  const code = (req.body.code || req.body.otp || '').toString().trim();
  const { newPassword, confirmPassword } = req.body;

  const normalizedPhone = normalizeEthiopianPhone(rawPhone);
  if (!normalizedPhone) {
    res.status(400).json({
      success: false,
      message: 'Please provide a valid Ethiopian phone number.',
    });
    return;
  }

  if (!/^\d{6}$/.test(code)) {
    res.status(400).json({
      success: false,
      message: 'Please enter the 6-digit verification code.',
    });
    return;
  }

  const passwordError = validatePasswordStrength(newPassword);
  if (passwordError) {
    res.status(400).json({
      success: false,
      message: passwordError,
    });
    return;
  }

  if (confirmPassword !== undefined && confirmPassword !== newPassword) {
    res.status(400).json({
      success: false,
      message: 'New password and confirmation do not match.',
    });
    return;
  }

  req.body.phone = normalizedPhone;
  req.body.phoneNumber = normalizedPhone;
  req.body.code = code;

  next();
}
