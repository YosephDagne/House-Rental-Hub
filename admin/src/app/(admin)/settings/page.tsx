'use client';

import { useEffect, useState } from 'react';
import { Info, Loader2, Lock, Server, ShieldCheck } from 'lucide-react';
import { useAuth } from '@/context/AuthContext';
import { API_BASE_URL, getErrorMessage } from '@/lib/api';
import { authService } from '@/services/auth.service';
import { adminService } from '@/services/admin.service';
import { useToast } from '@/components/ui/Toast';

export default function SettingsPage() {
  const { user } = useAuth();
  const { showToast } = useToast();

  const [currentPassword, setCurrentPassword] = useState('');
  const [newPassword, setNewPassword] = useState('');
  const [confirmPassword, setConfirmPassword] = useState('');
  const [saving, setSaving] = useState(false);

  // About Us / App Support Info state
  const [appName, setAppName] = useState('BETORA');
  const [supportPhone, setSupportPhone] = useState('');
  const [supportEmail, setSupportEmail] = useState('');
  const [websiteUrl, setWebsiteUrl] = useState('');
  const [privacyPolicy, setPrivacyPolicy] = useState('');
  const [termsOfService, setTermsOfService] = useState('');
  const [savingAbout, setSavingAbout] = useState(false);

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
      })
      .catch(() => {});
    return () => {
      active = false;
    };
  }, []);

  const handleSaveAbout = async (e: React.FormEvent) => {
    e.preventDefault();
    setSavingAbout(true);
    try {
      await adminService.updateAboutSettings({
        appName,
        supportPhone,
        supportEmail,
        websiteUrl,
        privacyPolicy,
        termsOfService,
      });
      showToast('About Us information saved and synced to the mobile app.');
    } catch (err) {
      showToast(getErrorMessage(err, 'Failed to save About Us info.'), 'error');
    } finally {
      setSavingAbout(false);
    }
  };

  const handlePasswordChange = async (e: React.FormEvent) => {
    e.preventDefault();
    if (newPassword !== confirmPassword) {
      showToast('New password and confirmation do not match.', 'error');
      return;
    }
    setSaving(true);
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
    } catch (err) {
      showToast(getErrorMessage(err, 'Failed to change password.'), 'error');
    } finally {
      setSaving(false);
    }
  };

  return (
    <div className="max-w-3xl space-y-6">
      <div>
        <h1 className="text-2xl font-bold tracking-tight text-slate-900 dark:text-white">
          Settings
        </h1>
        <p className="mt-1 text-sm text-slate-500 dark:text-zinc-400">
          Administrator profile, environment configuration, and password management.
        </p>
      </div>

      {/* Admin Profile Card */}
      <div className="rounded-2xl border border-slate-200 bg-white p-6 dark:border-zinc-800 dark:bg-[#141815]">
        <h2 className="mb-4 flex items-center gap-2 text-base font-semibold text-slate-900 dark:text-white">
          <ShieldCheck className="h-4 w-4 text-[#1a5638] dark:text-emerald-400" />
          Administrator Account
        </h2>
        <div className="grid grid-cols-1 gap-4 text-sm sm:grid-cols-2">
          <div>
            <div className="text-xs text-slate-500 dark:text-zinc-400">Full Name</div>
            <div className="mt-0.5 font-semibold text-slate-900 dark:text-white">
              {user?.fullName || '—'}
            </div>
          </div>
          <div>
            <div className="text-xs text-slate-500 dark:text-zinc-400">Role</div>
            <div className="mt-0.5 font-semibold text-[#1a5638] dark:text-emerald-400">
              {user?.role || 'ADMIN'}
            </div>
          </div>
          <div>
            <div className="text-xs text-slate-500 dark:text-zinc-400">Phone</div>
            <div className="mt-0.5 font-medium text-slate-900 dark:text-white">
              {user?.phone || user?.phoneNumber || '—'}
            </div>
          </div>
          <div>
            <div className="text-xs text-slate-500 dark:text-zinc-400">Email</div>
            <div className="mt-0.5 font-medium text-slate-900 dark:text-white">
              {user?.email || '—'}
            </div>
          </div>
        </div>
      </div>

      {/* Environment Card */}
      <div className="rounded-2xl border border-slate-200 bg-white p-6 dark:border-zinc-800 dark:bg-[#141815]">
        <h2 className="mb-3 flex items-center gap-2 text-base font-semibold text-slate-900 dark:text-white">
          <Server className="h-4 w-4 text-[#1a5638] dark:text-emerald-400" />
          Backend Connection
        </h2>
        <div className="rounded-xl bg-slate-50 px-4 py-3 text-sm font-mono text-slate-700 dark:bg-zinc-900 dark:text-zinc-300">
          {API_BASE_URL}
        </div>
        <p className="mt-2 text-xs text-slate-500 dark:text-zinc-400">
          Configured via <code>NEXT_PUBLIC_API_URL</code>.
        </p>
      </div>

      {/* Change Password Card */}
      <div className="rounded-2xl border border-slate-200 bg-white p-6 dark:border-zinc-800 dark:bg-[#141815]">
        <h2 className="mb-4 flex items-center gap-2 text-base font-semibold text-slate-900 dark:text-white">
          <Lock className="h-4 w-4 text-[#1a5638] dark:text-emerald-400" />
          Change Password
        </h2>
        <form onSubmit={handlePasswordChange} className="space-y-4">
          <div>
            <label className="mb-1.5 block text-sm font-medium text-slate-700 dark:text-zinc-300">
              Current Password
            </label>
            <input
              type="password"
              value={currentPassword}
              onChange={(e) => setCurrentPassword(e.target.value)}
              required
              className="w-full rounded-xl border border-slate-300 bg-white px-3.5 py-2.5 text-sm dark:border-zinc-700 dark:bg-zinc-900 dark:text-white"
            />
          </div>
          <div>
            <label className="mb-1.5 block text-sm font-medium text-slate-700 dark:text-zinc-300">
              New Password (8+ chars, uppercase, lowercase, number)
            </label>
            <input
              type="password"
              value={newPassword}
              onChange={(e) => setNewPassword(e.target.value)}
              required
              className="w-full rounded-xl border border-slate-300 bg-white px-3.5 py-2.5 text-sm dark:border-zinc-700 dark:bg-zinc-900 dark:text-white"
            />
          </div>
          <div>
            <label className="mb-1.5 block text-sm font-medium text-slate-700 dark:text-zinc-300">
              Confirm New Password
            </label>
            <input
              type="password"
              value={confirmPassword}
              onChange={(e) => setConfirmPassword(e.target.value)}
              required
              className="w-full rounded-xl border border-slate-300 bg-white px-3.5 py-2.5 text-sm dark:border-zinc-700 dark:bg-zinc-900 dark:text-white"
            />
          </div>
          <button
            type="submit"
            disabled={saving}
            className="inline-flex items-center gap-2 rounded-xl bg-[#1a5638] px-5 py-2.5 text-sm font-semibold text-white hover:bg-[#14432c] disabled:opacity-60"
          >
            {saving && <Loader2 className="h-4 w-4 animate-spin" />}
            Update Password
          </button>
        </form>
      </div>

      {/* About Us / Mobile App Support Info */}
      <div className="rounded-2xl border border-slate-200 bg-white p-6 dark:border-zinc-800 dark:bg-[#141815]">
        <h2 className="mb-1 flex items-center gap-2 text-base font-semibold text-slate-900 dark:text-white">
          <Info className="h-4 w-4 text-[#1a5638] dark:text-emerald-400" />
          About Us &amp; Support Info (Mobile App)
        </h2>
        <p className="mb-4 text-xs text-slate-500 dark:text-zinc-400">
          Changes saved here appear dynamically in the mobile app&apos;s About Us screen.
        </p>
        <form onSubmit={handleSaveAbout} className="space-y-4">
          <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
            <div>
              <label className="mb-1.5 block text-sm font-medium text-slate-700 dark:text-zinc-300">
                App Name
              </label>
              <input
                type="text"
                value={appName}
                onChange={(e) => setAppName(e.target.value)}
                className="w-full rounded-xl border border-slate-300 bg-white px-3.5 py-2.5 text-sm dark:border-zinc-700 dark:bg-zinc-900 dark:text-white"
              />
            </div>
            <div>
              <label className="mb-1.5 block text-sm font-medium text-slate-700 dark:text-zinc-300">
                Phone Support
              </label>
              <input
                type="text"
                value={supportPhone}
                onChange={(e) => setSupportPhone(e.target.value)}
                placeholder="+251 ..."
                className="w-full rounded-xl border border-slate-300 bg-white px-3.5 py-2.5 text-sm dark:border-zinc-700 dark:bg-zinc-900 dark:text-white"
              />
            </div>
            <div>
              <label className="mb-1.5 block text-sm font-medium text-slate-700 dark:text-zinc-300">
                Support Email
              </label>
              <input
                type="email"
                value={supportEmail}
                onChange={(e) => setSupportEmail(e.target.value)}
                placeholder="support@..."
                className="w-full rounded-xl border border-slate-300 bg-white px-3.5 py-2.5 text-sm dark:border-zinc-700 dark:bg-zinc-900 dark:text-white"
              />
            </div>
            <div>
              <label className="mb-1.5 block text-sm font-medium text-slate-700 dark:text-zinc-300">
                Website URL
              </label>
              <input
                type="text"
                value={websiteUrl}
                onChange={(e) => setWebsiteUrl(e.target.value)}
                placeholder="https://..."
                className="w-full rounded-xl border border-slate-300 bg-white px-3.5 py-2.5 text-sm dark:border-zinc-700 dark:bg-zinc-900 dark:text-white"
              />
            </div>
          </div>
          <div>
            <label className="mb-1.5 block text-sm font-medium text-slate-700 dark:text-zinc-300">
              Privacy Policy
            </label>
            <textarea
              rows={3}
              value={privacyPolicy}
              onChange={(e) => setPrivacyPolicy(e.target.value)}
              placeholder="Enter privacy policy text..."
              className="w-full rounded-xl border border-slate-300 bg-white px-3.5 py-2.5 text-sm dark:border-zinc-700 dark:bg-zinc-900 dark:text-white"
            />
          </div>
          <div>
            <label className="mb-1.5 block text-sm font-medium text-slate-700 dark:text-zinc-300">
              Terms of Service
            </label>
            <textarea
              rows={3}
              value={termsOfService}
              onChange={(e) => setTermsOfService(e.target.value)}
              placeholder="Enter terms of service text..."
              className="w-full rounded-xl border border-slate-300 bg-white px-3.5 py-2.5 text-sm dark:border-zinc-700 dark:bg-zinc-900 dark:text-white"
            />
          </div>
          <button
            type="submit"
            disabled={savingAbout}
            className="inline-flex items-center gap-2 rounded-xl bg-[#1a5638] px-5 py-2.5 text-sm font-semibold text-white hover:bg-[#14432c] disabled:opacity-60"
          >
            {savingAbout && <Loader2 className="h-4 w-4 animate-spin" />}
            Save About Us Info
          </button>
        </form>
      </div>
    </div>
  );
}
