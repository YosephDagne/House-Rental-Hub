'use client';

import { useState } from 'react';
import { Loader2, Lock, Server, ShieldCheck } from 'lucide-react';
import { useAuth } from '@/context/AuthContext';
import { API_BASE_URL, getErrorMessage } from '@/lib/api';
import { authService } from '@/services/auth.service';
import { useToast } from '@/components/ui/Toast';

export default function SettingsPage() {
  const { user } = useAuth();
  const { showToast } = useToast();

  const [currentPassword, setCurrentPassword] = useState('');
  const [newPassword, setNewPassword] = useState('');
  const [confirmPassword, setConfirmPassword] = useState('');
  const [saving, setSaving] = useState(false);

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
    </div>
  );
}
