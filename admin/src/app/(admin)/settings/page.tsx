'use client';

import { useCallback, useEffect, useMemo, useState } from 'react';
import axios from 'axios';
import {
  Check,
  CheckCircle2,
  Copy,
  Eye,
  EyeOff,
  Loader2,
  Lock,
  Mail,
  Palette,
  Phone,
  RefreshCw,
  Server,
  Settings,
  ShieldCheck,
  Smartphone,
  XCircle,
} from 'lucide-react';
import { useAuth } from '@/context/AuthContext';
import { API_BASE_URL, apiClient, getErrorMessage } from '@/lib/api';
import { authService } from '@/services/auth.service';
import { adminService } from '@/services/admin.service';
import { Badge } from '@/components/ui/Badge';
import { ThemeSegmentControl } from '@/components/ui/ThemeToggle';
import { useToast } from '@/components/ui/Toast';
import { cn } from '@/lib/format';

type HealthState = {
  status: 'checking' | 'online' | 'degraded' | 'unreachable';
  database?: string;
  checkedAt?: string;
};

const inputBaseClass =
  'w-full rounded-lg border border-line bg-input px-3.5 py-2.5 text-sm text-ink placeholder:text-ink-muted transition-colors focus:border-accent-text focus:outline-none focus:ring-2 focus:ring-betora/20';

const inputErrorClass =
  'border-destructive focus:border-destructive focus:ring-destructive/20';

const cardClass =
  'rounded-xl border border-line-subtle bg-card shadow-[0_1px_2px_rgba(15,23,42,0.04)]';

function getInitials(name?: string): string {
  const parts = (name || '')
    .trim()
    .split(/\s+/)
    .filter(Boolean);
  if (parts.length === 0) return 'AD';
  if (parts.length === 1) return parts[0].slice(0, 2).toUpperCase();
  return `${parts[0][0]}${parts[parts.length - 1][0]}`.toUpperCase();
}

function isValidEmail(value: string): boolean {
  return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(value);
}

function isValidPhone(value: string): boolean {
  if (!/^[+\d\s\-()]+$/.test(value)) return false;
  const digits = value.replace(/\D/g, '');
  return digits.length >= 7 && digits.length <= 15;
}

function isValidUrl(value: string): boolean {
  try {
    const parsed = new URL(value);
    return parsed.protocol === 'http:' || parsed.protocol === 'https:';
  } catch {
    return false;
  }
}

export default function SettingsPage() {
  const { user } = useAuth();
  const { showToast } = useToast();

  // Backend health status
  const [health, setHealth] = useState<HealthState>({ status: 'checking' });
  const [copiedUrl, setCopiedUrl] = useState(false);

  // Change password state
  const [currentPassword, setCurrentPassword] = useState('');
  const [newPassword, setNewPassword] = useState('');
  const [confirmPassword, setConfirmPassword] = useState('');
  const [showCurrent, setShowCurrent] = useState(false);
  const [showNew, setShowNew] = useState(false);
  const [showConfirm, setShowConfirm] = useState(false);
  const [savingPassword, setSavingPassword] = useState(false);

  // Mobile App Information (About Us & Support) state
  const [appName, setAppName] = useState('BETORA');
  const [supportPhone, setSupportPhone] = useState('');
  const [supportEmail, setSupportEmail] = useState('');
  const [websiteUrl, setWebsiteUrl] = useState('');
  const [privacyPolicy, setPrivacyPolicy] = useState('');
  const [termsOfService, setTermsOfService] = useState('');
  const [loadingAbout, setLoadingAbout] = useState(true);
  const [savingAbout, setSavingAbout] = useState(false);
  const [aboutLoadError, setAboutLoadError] = useState(false);

  const checkHealth = useCallback(async () => {
    setHealth((prev) => ({ ...prev, status: 'checking' }));
    try {
      const res = await apiClient.get<{ status?: string; database?: string }>(
        '/api/health',
      );
      const data = res.data;
      const isOnline = data?.status === 'online';
      setHealth({
        status: isOnline ? 'online' : 'degraded',
        database: data?.database,
        checkedAt: new Date().toLocaleTimeString([], {
          hour: '2-digit',
          minute: '2-digit',
        }),
      });
    } catch (err) {
      if (axios.isAxiosError(err) && err.response?.status === 503) {
        const data = err.response.data as
          | { status?: string; database?: string }
          | undefined;
        setHealth({
          status: 'degraded',
          database: data?.database || 'disconnected',
          checkedAt: new Date().toLocaleTimeString([], {
            hour: '2-digit',
            minute: '2-digit',
          }),
        });
      } else {
        setHealth({
          status: 'unreachable',
          checkedAt: new Date().toLocaleTimeString([], {
            hour: '2-digit',
            minute: '2-digit',
          }),
        });
      }
    }
  }, []);

  useEffect(() => {
    const timer = window.setTimeout(() => {
      void checkHealth();
    }, 0);
    return () => window.clearTimeout(timer);
  }, [checkHealth]);

  useEffect(() => {
    let active = true;
    adminService
      .getAboutSettings()
      .then((about) => {
        if (!active) return;
        setAppName(about.appName || 'BETORA');
        setSupportPhone(about.supportPhone || '');
        setSupportEmail(about.supportEmail || '');
        setWebsiteUrl(about.websiteUrl || '');
        setPrivacyPolicy(about.privacyPolicy || '');
        setTermsOfService(about.termsOfService || '');
        setAboutLoadError(false);
      })
      .catch(() => {
        if (!active) return;
        setAboutLoadError(true);
      })
      .finally(() => {
        if (active) setLoadingAbout(false);
      });
    return () => {
      active = false;
    };
  }, []);

  const handleCopyApiUrl = async () => {
    try {
      await navigator.clipboard.writeText(API_BASE_URL);
      setCopiedUrl(true);
      showToast('Backend API URL copied to clipboard.');
      window.setTimeout(() => setCopiedUrl(false), 2000);
    } catch {
      showToast('Could not copy URL to clipboard.', 'error');
    }
  };

  // Password validation rules
  const passwordRules = useMemo(
    () => [
      { label: 'At least 8 characters', met: newPassword.length >= 8 },
      { label: 'One uppercase letter', met: /[A-Z]/.test(newPassword) },
      { label: 'One lowercase letter', met: /[a-z]/.test(newPassword) },
      { label: 'One number', met: /\d/.test(newPassword) },
    ],
    [newPassword],
  );

  const allRulesMet = passwordRules.every((r) => r.met);
  const passwordsMatch =
    confirmPassword.length > 0 && newPassword === confirmPassword;
  const showMismatchError =
    confirmPassword.length > 0 && newPassword !== confirmPassword;
  const canSubmitPassword =
    currentPassword.length > 0 && allRulesMet && passwordsMatch && !savingPassword;

  const handlePasswordChange = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!canSubmitPassword) return;
    setSavingPassword(true);
    try {
      await authService.changePassword(
        currentPassword,
        newPassword,
        confirmPassword,
      );
      showToast('Password updated successfully.');
      setCurrentPassword('');
      setNewPassword('');
      setConfirmPassword('');
      setShowCurrent(false);
      setShowNew(false);
      setShowConfirm(false);
    } catch (err) {
      showToast(getErrorMessage(err, 'Failed to change password.'), 'error');
    } finally {
      setSavingPassword(false);
    }
  };

  // About / Support info validation
  const aboutErrors = useMemo(() => {
    const errors: {
      supportPhone?: string;
      supportEmail?: string;
      websiteUrl?: string;
    } = {};
    const phone = supportPhone.trim();
    const email = supportEmail.trim();
    const website = websiteUrl.trim();

    if (phone && !isValidPhone(phone)) {
      errors.supportPhone = 'Enter a valid phone number (7–15 digits).';
    }
    if (email && !isValidEmail(email)) {
      errors.supportEmail = 'Enter a valid email address.';
    }
    if (website && !isValidUrl(website)) {
      errors.websiteUrl = 'Enter a valid URL starting with http:// or https://.';
    }
    return errors;
  }, [supportPhone, supportEmail, websiteUrl]);

  const hasAboutErrors = Object.keys(aboutErrors).length > 0;

  const handleSaveAbout = async (e: React.FormEvent) => {
    e.preventDefault();
    if (hasAboutErrors) {
      showToast('Please fix the highlighted fields before saving.', 'error');
      return;
    }
    setSavingAbout(true);
    try {
      await adminService.updateAboutSettings({
        appName: appName.trim(),
        supportPhone: supportPhone.trim(),
        supportEmail: supportEmail.trim(),
        websiteUrl: websiteUrl.trim(),
        privacyPolicy,
        termsOfService,
      });
      showToast('Mobile app information saved and synced.');
    } catch (err) {
      showToast(
        getErrorMessage(err, 'Failed to save mobile app information.'),
        'error',
      );
    } finally {
      setSavingAbout(false);
    }
  };

  const initials = getInitials(user?.fullName);
  const displayPhone = user?.phone || user?.phoneNumber || '—';

  return (
    <div className="mx-auto max-w-5xl space-y-6 pb-8">
      {/* Page Header */}
      <header className="flex items-start gap-3.5 border-b border-line-subtle pb-5">
        <div className="mt-0.5 flex h-10 w-10 shrink-0 items-center justify-center rounded-xl border border-line-subtle bg-card text-accent-text shadow-[0_1px_2px_rgba(15,23,42,0.04)]">
          <Settings className="h-5 w-5" />
        </div>
        <div>
          <h1 className="text-2xl font-semibold tracking-tight text-ink">
            Settings
          </h1>
          <p className="mt-1 text-sm text-ink-muted">
            Manage your administrator account, security, backend connection, and
            application information.
          </p>
        </div>
      </header>

      {/* Appearance / Theme Card */}
      <section className={cardClass}>
        <div className="flex flex-wrap items-center justify-between gap-4 px-6 py-4">
          <div className="flex items-start gap-3">
            <div className="mt-0.5 flex h-8 w-8 shrink-0 items-center justify-center rounded-lg bg-betora-soft text-accent-text">
              <Palette className="h-4 w-4" />
            </div>
            <div>
              <h2 className="text-sm font-semibold text-ink">Appearance</h2>
              <p className="mt-0.5 text-xs text-ink-muted">
                Choose light, dark, or match your device&apos;s system preference.
              </p>
            </div>
          </div>
          <ThemeSegmentControl />
        </div>
      </section>

      {/* Top Row: Profile & Backend Connection */}
      <div className="grid grid-cols-1 gap-6 lg:grid-cols-2">
        {/* Administrator Profile Card */}
        <section className={cn(cardClass, 'flex flex-col')}>
          <div className="flex items-center justify-between border-b border-line-subtle px-6 py-4">
            <h2 className="flex items-center gap-2 text-sm font-semibold text-ink">
              <ShieldCheck className="h-4 w-4 text-accent-text" />
              Administrator Profile
            </h2>
            <span className="text-xs font-medium text-ink-muted">
              Read-only
            </span>
          </div>

          <div className="flex flex-1 flex-col justify-center gap-5 p-6">
            <div className="flex items-center gap-4">
              <div className="flex h-12 w-12 shrink-0 items-center justify-center rounded-full bg-betora-soft text-sm font-semibold tracking-wide text-accent-text ring-1 ring-border">
                {initials}
              </div>
              <div className="min-w-0">
                <div className="flex flex-wrap items-center gap-2">
                  <p className="truncate text-base font-semibold text-ink">
                    {user?.fullName || '—'}
                  </p>
                  <Badge variant="success">{user?.role || 'ADMIN'}</Badge>
                </div>
                <p className="mt-0.5 text-xs text-ink-muted">
                  Authorized marketplace administrator
                </p>
              </div>
            </div>

            <div className="divide-y divide-line-subtle rounded-lg border border-line-subtle bg-surface">
              <div className="flex items-center justify-between gap-4 px-4 py-2.5 text-sm">
                <span className="flex items-center gap-2 text-ink-muted">
                  <Mail className="h-3.5 w-3.5 shrink-0" />
                  Email
                </span>
                <span className="truncate font-medium text-ink">
                  {user?.email || '—'}
                </span>
              </div>
              <div className="flex items-center justify-between gap-4 px-4 py-2.5 text-sm">
                <span className="flex items-center gap-2 text-ink-muted">
                  <Phone className="h-3.5 w-3.5 shrink-0" />
                  Phone
                </span>
                <span className="font-medium text-ink tabular-nums">
                  {displayPhone}
                </span>
              </div>
            </div>
          </div>
        </section>

        {/* Backend Connection Card */}
        <section className={cn(cardClass, 'flex flex-col')}>
          <div className="flex items-center justify-between border-b border-line-subtle px-6 py-4">
            <h2 className="flex items-center gap-2 text-sm font-semibold text-ink">
              <Server className="h-4 w-4 text-accent-text" />
              Backend Connection
            </h2>
            <button
              type="button"
              onClick={() => void checkHealth()}
              disabled={health.status === 'checking'}
              className="inline-flex items-center gap-1.5 rounded-md border border-line bg-card px-2.5 py-1 text-xs font-medium text-ink-secondary transition-colors hover:bg-hover hover:text-ink disabled:opacity-60"
            >
              <RefreshCw
                className={cn(
                  'h-3 w-3',
                  health.status === 'checking' && 'animate-spin',
                )}
              />
              Check
            </button>
          </div>

          <div className="flex flex-1 flex-col justify-center gap-4 p-6">
            <div className="flex flex-wrap items-center justify-between gap-3">
              <div className="flex items-center gap-2 text-sm">
                <span
                  className={cn(
                    'h-2.5 w-2.5 rounded-full',
                    health.status === 'online' && 'bg-emerald-500',
                    health.status === 'degraded' && 'bg-amber-500',
                    health.status === 'unreachable' && 'bg-red-500',
                    health.status === 'checking' &&
                      'animate-pulse bg-ink-muted',
                  )}
                />
                <span className="font-medium text-ink">
                  {health.status === 'checking' && 'Checking connection…'}
                  {health.status === 'online' && 'Connected'}
                  {health.status === 'degraded' && 'Degraded'}
                  {health.status === 'unreachable' && 'Unreachable'}
                </span>
                {health.database && health.status !== 'checking' && (
                  <span className="text-xs text-ink-muted">
                    (DB: {health.database})
                  </span>
                )}
              </div>
              {health.checkedAt && health.status !== 'checking' && (
                <span className="text-xs text-ink-muted tabular-nums">
                  Checked {health.checkedAt}
                </span>
              )}
            </div>

            <div>
              <p className="mb-1.5 text-xs font-medium text-ink-muted">
                Backend API URL
              </p>
              <div className="flex items-center gap-2 rounded-lg border border-line-subtle bg-surface py-2 pl-3.5 pr-2">
                <code className="min-w-0 flex-1 truncate font-mono text-xs text-ink-secondary">
                  {API_BASE_URL}
                </code>
                <button
                  type="button"
                  onClick={() => void handleCopyApiUrl()}
                  aria-label="Copy backend API URL"
                  className="inline-flex h-7 w-7 shrink-0 items-center justify-center rounded-md border border-transparent text-ink-muted transition-colors hover:border-line hover:bg-card hover:text-ink"
                >
                  {copiedUrl ? (
                    <Check className="h-3.5 w-3.5 text-accent-text" />
                  ) : (
                    <Copy className="h-3.5 w-3.5" />
                  )}
                </button>
              </div>
            </div>

            <p className="text-xs text-ink-muted">
              Configured via{' '}
              <code className="rounded bg-surface px-1.5 py-0.5 font-mono text-[11px] text-ink-secondary">
                NEXT_PUBLIC_API_URL
              </code>
              . Status is verified live against{' '}
              <code className="rounded bg-surface px-1.5 py-0.5 font-mono text-[11px] text-ink-secondary">
                GET /api/health
              </code>
              .
            </p>
          </div>
        </section>
      </div>

      {/* Change Password Card */}
      <section className={cardClass}>
        <div className="border-b border-line-subtle px-6 py-4">
          <h2 className="flex items-center gap-2 text-sm font-semibold text-ink">
            <Lock className="h-4 w-4 text-accent-text" />
            Change Password
          </h2>
          <p className="mt-1 text-xs text-ink-muted">
            Update your administrator password. Changes take effect immediately.
          </p>
        </div>

        <form onSubmit={handlePasswordChange} className="space-y-5 p-6">
          <div className="grid grid-cols-1 gap-4 md:grid-cols-3">
            {/* Current Password */}
            <div>
              <label
                htmlFor="current-password"
                className="mb-1.5 block text-xs font-medium text-ink-secondary"
              >
                Current Password
              </label>
              <div className="relative">
                <input
                  id="current-password"
                  type={showCurrent ? 'text' : 'password'}
                  value={currentPassword}
                  onChange={(e) => setCurrentPassword(e.target.value)}
                  autoComplete="current-password"
                  placeholder="Enter current password"
                  required
                  className={cn(inputBaseClass, 'pr-10')}
                />
                <button
                  type="button"
                  onClick={() => setShowCurrent((v) => !v)}
                  aria-label={
                    showCurrent ? 'Hide current password' : 'Show current password'
                  }
                  className="absolute inset-y-0 right-0 flex items-center px-3 text-ink-muted transition-colors hover:text-ink"
                >
                  {showCurrent ? (
                    <EyeOff className="h-4 w-4" />
                  ) : (
                    <Eye className="h-4 w-4" />
                  )}
                </button>
              </div>
            </div>

            {/* New Password */}
            <div>
              <label
                htmlFor="new-password"
                className="mb-1.5 block text-xs font-medium text-ink-secondary"
              >
                New Password
              </label>
              <div className="relative">
                <input
                  id="new-password"
                  type={showNew ? 'text' : 'password'}
                  value={newPassword}
                  onChange={(e) => setNewPassword(e.target.value)}
                  autoComplete="new-password"
                  placeholder="Create new password"
                  required
                  className={cn(
                    inputBaseClass,
                    'pr-10',
                    newPassword.length > 0 && !allRulesMet && inputErrorClass,
                  )}
                />
                <button
                  type="button"
                  onClick={() => setShowNew((v) => !v)}
                  aria-label={
                    showNew ? 'Hide new password' : 'Show new password'
                  }
                  className="absolute inset-y-0 right-0 flex items-center px-3 text-ink-muted transition-colors hover:text-ink"
                >
                  {showNew ? (
                    <EyeOff className="h-4 w-4" />
                  ) : (
                    <Eye className="h-4 w-4" />
                  )}
                </button>
              </div>
            </div>

            {/* Confirm New Password */}
            <div>
              <label
                htmlFor="confirm-password"
                className="mb-1.5 block text-xs font-medium text-ink-secondary"
              >
                Confirm New Password
              </label>
              <div className="relative">
                <input
                  id="confirm-password"
                  type={showConfirm ? 'text' : 'password'}
                  value={confirmPassword}
                  onChange={(e) => setConfirmPassword(e.target.value)}
                  autoComplete="new-password"
                  placeholder="Re-enter new password"
                  required
                  className={cn(
                    inputBaseClass,
                    'pr-10',
                    showMismatchError && inputErrorClass,
                  )}
                />
                <button
                  type="button"
                  onClick={() => setShowConfirm((v) => !v)}
                  aria-label={
                    showConfirm
                      ? 'Hide confirm password'
                      : 'Show confirm password'
                  }
                  className="absolute inset-y-0 right-0 flex items-center px-3 text-ink-muted transition-colors hover:text-ink"
                >
                  {showConfirm ? (
                    <EyeOff className="h-4 w-4" />
                  ) : (
                    <Eye className="h-4 w-4" />
                  )}
                </button>
              </div>
              {showMismatchError && (
                <p className="mt-1.5 text-xs text-destructive-text">
                  Passwords do not match.
                </p>
              )}
            </div>
          </div>

          {/* Inline Password Requirements */}
          <div className="flex flex-wrap items-center gap-x-5 gap-y-2 rounded-lg border border-line-subtle bg-surface px-4 py-3">
            {passwordRules.map((rule) => (
              <div
                key={rule.label}
                className={cn(
                  'flex items-center gap-1.5 text-xs transition-colors',
                  rule.met
                    ? 'text-accent-text'
                    : newPassword.length > 0
                      ? 'text-ink-muted'
                      : 'text-ink-muted',
                )}
              >
                {rule.met ? (
                  <CheckCircle2 className="h-3.5 w-3.5 shrink-0" />
                ) : (
                  <XCircle className="h-3.5 w-3.5 shrink-0 opacity-60" />
                )}
                <span>{rule.label}</span>
              </div>
            ))}
          </div>

          <div className="flex items-center justify-end border-t border-line-subtle pt-4">
            <button
              type="submit"
              disabled={!canSubmitPassword}
              className="inline-flex items-center gap-2 rounded-lg bg-betora px-4 py-2 text-sm font-medium text-primary-foreground shadow-xs transition-colors hover:bg-betora-hover disabled:cursor-not-allowed disabled:opacity-50"
            >
              {savingPassword && <Loader2 className="h-4 w-4 animate-spin" />}
              Update Password
            </button>
          </div>
        </form>
      </section>

      {/* Mobile App Information Card */}
      <section className={cardClass}>
        <div className="border-b border-line-subtle px-6 py-4">
          <h2 className="flex items-center gap-2 text-sm font-semibold text-ink">
            <Smartphone className="h-4 w-4 text-accent-text" />
            Mobile App Information
          </h2>
          <p className="mt-1 text-xs text-ink-muted">
            Manage the contact details and legal information displayed in the
            BETORA mobile application&apos;s About Us screen.
          </p>
        </div>

        {loadingAbout ? (
          <div className="flex items-center justify-center gap-2.5 py-12 text-sm text-ink-muted">
            <Loader2 className="h-4 w-4 animate-spin text-accent-text" />
            Loading saved application information…
          </div>
        ) : (
          <form onSubmit={handleSaveAbout} className="space-y-5 p-6">
            {aboutLoadError && (
              <div className="rounded-lg border border-amber-200 bg-amber-50 px-4 py-2.5 text-xs text-amber-800 dark:border-amber-900/60 dark:bg-amber-950/40 dark:text-amber-300">
                Could not load existing About Us settings from the backend. Please
                check the backend connection before saving.
              </div>
            )}

            <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
              <div>
                <label
                  htmlFor="about-app-name"
                  className="mb-1.5 block text-xs font-medium text-ink-secondary"
                >
                  App Name
                </label>
                <input
                  id="about-app-name"
                  type="text"
                  value={appName}
                  onChange={(e) => setAppName(e.target.value)}
                  placeholder="BETORA"
                  className={inputBaseClass}
                />
              </div>

              <div>
                <label
                  htmlFor="about-support-phone"
                  className="mb-1.5 block text-xs font-medium text-ink-secondary"
                >
                  Phone Support
                </label>
                <input
                  id="about-support-phone"
                  type="tel"
                  value={supportPhone}
                  onChange={(e) => setSupportPhone(e.target.value)}
                  placeholder="+251 9XX XXX XXX"
                  className={cn(
                    inputBaseClass,
                    aboutErrors.supportPhone && inputErrorClass,
                  )}
                />
                {aboutErrors.supportPhone && (
                  <p className="mt-1.5 text-xs text-destructive-text">
                    {aboutErrors.supportPhone}
                  </p>
                )}
              </div>

              <div>
                <label
                  htmlFor="about-support-email"
                  className="mb-1.5 block text-xs font-medium text-ink-secondary"
                >
                  Support Email
                </label>
                <input
                  id="about-support-email"
                  type="email"
                  value={supportEmail}
                  onChange={(e) => setSupportEmail(e.target.value)}
                  placeholder="support@example.com"
                  className={cn(
                    inputBaseClass,
                    aboutErrors.supportEmail && inputErrorClass,
                  )}
                />
                {aboutErrors.supportEmail && (
                  <p className="mt-1.5 text-xs text-destructive-text">
                    {aboutErrors.supportEmail}
                  </p>
                )}
              </div>

              <div>
                <label
                  htmlFor="about-website-url"
                  className="mb-1.5 block text-xs font-medium text-ink-secondary"
                >
                  Website URL
                </label>
                <input
                  id="about-website-url"
                  type="url"
                  value={websiteUrl}
                  onChange={(e) => setWebsiteUrl(e.target.value)}
                  placeholder="https://example.com"
                  className={cn(
                    inputBaseClass,
                    aboutErrors.websiteUrl && inputErrorClass,
                  )}
                />
                {aboutErrors.websiteUrl && (
                  <p className="mt-1.5 text-xs text-destructive-text">
                    {aboutErrors.websiteUrl}
                  </p>
                )}
              </div>
            </div>

            <div className="grid grid-cols-1 gap-4 lg:grid-cols-2">
              <div>
                <label
                  htmlFor="about-privacy-policy"
                  className="mb-1.5 block text-xs font-medium text-ink-secondary"
                >
                  Privacy Policy
                </label>
                <textarea
                  id="about-privacy-policy"
                  rows={5}
                  value={privacyPolicy}
                  onChange={(e) => setPrivacyPolicy(e.target.value)}
                  placeholder="Enter privacy policy text…"
                  className={cn(inputBaseClass, 'resize-y leading-relaxed')}
                />
              </div>

              <div>
                <label
                  htmlFor="about-terms"
                  className="mb-1.5 block text-xs font-medium text-ink-secondary"
                >
                  Terms of Service
                </label>
                <textarea
                  id="about-terms"
                  rows={5}
                  value={termsOfService}
                  onChange={(e) => setTermsOfService(e.target.value)}
                  placeholder="Enter terms of service text…"
                  className={cn(inputBaseClass, 'resize-y leading-relaxed')}
                />
              </div>
            </div>

            <div className="flex items-center justify-end border-t border-line-subtle pt-4">
              <button
                type="submit"
                disabled={savingAbout || hasAboutErrors}
                className="inline-flex items-center gap-2 rounded-lg bg-betora px-4 py-2 text-sm font-medium text-primary-foreground shadow-xs transition-colors hover:bg-betora-hover disabled:cursor-not-allowed disabled:opacity-50"
              >
                {savingAbout && <Loader2 className="h-4 w-4 animate-spin" />}
                Save Changes
              </button>
            </div>
          </form>
        )}
      </section>
    </div>
  );
}
