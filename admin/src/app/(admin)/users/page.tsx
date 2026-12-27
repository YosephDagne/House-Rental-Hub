'use client';

import { useCallback, useEffect, useState } from 'react';
import { RefreshCw, ShieldCheck, UserCheck, UserX } from 'lucide-react';
import { adminService } from '@/services/admin.service';
import { getErrorMessage } from '@/lib/api';
import { formatDate } from '@/lib/format';
import { User } from '@/types';
import { Badge } from '@/components/ui/Badge';
import { ConfirmDialog } from '@/components/ui/ConfirmDialog';
import {
  EmptyState,
  ErrorState,
  LoadingState,
  Pagination,
} from '@/components/ui/StateViews';
import { useToast } from '@/components/ui/Toast';

export default function UsersPage() {
  const { showToast } = useToast();
  const [users, setUsers] = useState<User[]>([]);
  const [page, setPage] = useState(1);
  const [totalPages, setTotalPages] = useState(1);
  const [total, setTotal] = useState(0);
  const [search, setSearch] = useState('');
  const [roleFilter, setRoleFilter] = useState('');
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [confirmUser, setConfirmUser] = useState<User | null>(null);
  const [updating, setUpdating] = useState(false);

  const load = useCallback(
    async (targetPage = page) => {
      setLoading(true);
      setError(null);
      try {
        const res = await adminService.getUsers({
          page: targetPage,
          limit: 15,
          ...(roleFilter ? { role: roleFilter } : {}),
          ...(search.trim() ? { search: search.trim() } : {}),
        });
        setUsers(res.users ?? []);
        setPage(res.page ?? targetPage);
        setTotalPages(res.totalPages ?? 1);
        setTotal(res.total ?? 0);
      } catch (err) {
        setError(getErrorMessage(err, 'Failed to load users.'));
      } finally {
        setLoading(false);
      }
    },
    [page, roleFilter, search],
  );

  useEffect(() => {
    const id = setTimeout(() => {
      void load(1);
    }, 0);
    return () => clearTimeout(id);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [roleFilter]);

  const handleRoleChange = async (user: User, nextRole: string) => {
    const id = user.id || user._id || '';
    try {
      await adminService.updateUser(id, { role: nextRole });
      showToast(`Role updated to ${nextRole}.`);
      await load(page);
    } catch (err) {
      showToast(getErrorMessage(err), 'error');
    }
  };

  const handleToggleVerify = async (user: User) => {
    const id = user.id || user._id || '';
    try {
      await adminService.updateUser(id, {
        isIdentityVerified: !user.isIdentityVerified,
      });
      showToast('Identity verification status updated.');
      await load(page);
    } catch (err) {
      showToast(getErrorMessage(err), 'error');
    }
  };

  const handleConfirmToggleActive = async () => {
    if (!confirmUser) return;
    setUpdating(true);
    try {
      const nextActive = confirmUser.isActive === false;
      await adminService.updateUser(confirmUser.id || confirmUser._id || '', {
        isActive: nextActive,
      });
      showToast(`User ${nextActive ? 'activated' : 'deactivated'}.`);
      setConfirmUser(null);
      await load(page);
    } catch (err) {
      showToast(getErrorMessage(err), 'error');
    } finally {
      setUpdating(false);
    }
  };

  return (
    <div className="space-y-5">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h1 className="text-2xl font-bold tracking-tight text-slate-900 dark:text-white">
            Users
          </h1>
          <p className="mt-1 text-sm text-slate-500 dark:text-zinc-400">
            Search accounts, inspect roles, verify identity, and activate or deactivate users.
          </p>
        </div>
        <button
          type="button"
          onClick={() => load(page)}
          className="inline-flex items-center gap-2 rounded-xl border border-slate-300 bg-white px-3.5 py-2 text-sm font-medium text-slate-700 hover:bg-slate-50 dark:border-zinc-700 dark:bg-zinc-900 dark:text-zinc-200 dark:hover:bg-zinc-800"
        >
          <RefreshCw className="h-4 w-4" />
          Refresh
        </button>
      </div>

      <div className="flex flex-wrap items-center gap-3 rounded-2xl border border-slate-200 bg-white p-4 dark:border-zinc-800 dark:bg-[#141815]">
        <input
          type="text"
          value={search}
          onChange={(e) => setSearch(e.target.value)}
          placeholder="Search name, phone, or email..."
          className="w-full max-w-xs rounded-xl border border-slate-300 bg-white px-3.5 py-2 text-sm dark:border-zinc-700 dark:bg-zinc-900 dark:text-white"
        />
        <select
          value={roleFilter}
          onChange={(e) => setRoleFilter(e.target.value)}
          className="rounded-xl border border-slate-300 bg-white px-3 py-2 text-sm dark:border-zinc-700 dark:bg-zinc-900 dark:text-white"
        >
          <option value="">All Roles</option>
          <option value="TENANT">Tenant</option>
          <option value="BUYER">Buyer</option>
          <option value="LANDLORD">Landlord</option>
          <option value="AGENT">Agent</option>
          <option value="ADMIN">Admin</option>
        </select>
        <button
          type="button"
          onClick={() => load(1)}
          className="rounded-xl bg-[#1a5638] px-4 py-2 text-sm font-semibold text-white hover:bg-[#14432c]"
        >
          Search
        </button>
      </div>

      {error ? (
        <ErrorState message={error} onRetry={() => load(page)} />
      ) : (
        <div className="overflow-hidden rounded-2xl border border-slate-200 bg-white dark:border-zinc-800 dark:bg-[#141815]">
          {loading ? (
            <LoadingState label="Loading users..." />
          ) : users.length === 0 ? (
            <EmptyState title="No users found" />
          ) : (
            <div className="overflow-x-auto">
              <table className="w-full text-left text-sm">
                <thead className="border-b border-slate-200 bg-slate-50 text-xs font-semibold uppercase tracking-wider text-slate-500 dark:border-zinc-800 dark:bg-zinc-900/70 dark:text-zinc-400">
                  <tr>
                    <th className="px-4 py-3">Name</th>
                    <th className="px-4 py-3">Phone</th>
                    <th className="px-4 py-3">Role</th>
                    <th className="px-4 py-3">Identity</th>
                    <th className="px-4 py-3">Status</th>
                    <th className="px-4 py-3">Joined</th>
                    <th className="px-4 py-3 text-right">Actions</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-slate-100 dark:divide-zinc-800">
                  {users.map((u) => {
                    const id = u.id || u._id || '';
                    const isActive = u.isActive !== false;
                    return (
                      <tr key={id} className="hover:bg-slate-50/70 dark:hover:bg-zinc-900/40">
                        <td className="px-4 py-3">
                          <div className="font-semibold text-slate-900 dark:text-white">
                            {u.fullName}
                          </div>
                          <div className="text-xs text-slate-500 dark:text-zinc-400">
                            {u.email || 'No email'}
                          </div>
                        </td>
                        <td className="px-4 py-3 whitespace-nowrap text-slate-700 dark:text-zinc-300">
                          {u.phone || u.phoneNumber || '—'}
                        </td>
                        <td className="px-4 py-3">
                          {u.role === 'ADMIN' ? (
                            <Badge variant="info">ADMIN</Badge>
                          ) : (
                            <select
                              value={u.role}
                              onChange={(e) => handleRoleChange(u, e.target.value)}
                              className="rounded-lg border border-slate-300 bg-white px-2 py-1 text-xs font-medium dark:border-zinc-700 dark:bg-zinc-900 dark:text-white"
                            >
                              <option value="TENANT">TENANT</option>
                              <option value="BUYER">BUYER</option>
                              <option value="LANDLORD">LANDLORD</option>
                              <option value="AGENT">AGENT</option>
                            </select>
                          )}
                        </td>
                        <td className="px-4 py-3">
                          <Badge variant={u.isIdentityVerified ? 'success' : 'neutral'}>
                            {u.isIdentityVerified ? 'Verified' : 'Unverified'}
                          </Badge>
                        </td>
                        <td className="px-4 py-3">
                          <Badge variant={isActive ? 'success' : 'danger'}>
                            {isActive ? 'Active' : 'Disabled'}
                          </Badge>
                        </td>
                        <td className="px-4 py-3 whitespace-nowrap text-slate-500 dark:text-zinc-400">
                          {formatDate(u.createdAt)}
                        </td>
                        <td className="px-4 py-3">
                          <div className="flex items-center justify-end gap-1.5">
                            <button
                              type="button"
                              title={u.isIdentityVerified ? 'Remove Verification' : 'Verify Identity'}
                              onClick={() => handleToggleVerify(u)}
                              className="inline-flex items-center gap-1 rounded-lg border border-slate-300 px-2.5 py-1.5 text-xs font-medium text-slate-700 hover:bg-slate-100 dark:border-zinc-700 dark:text-zinc-200 dark:hover:bg-zinc-800"
                            >
                              <ShieldCheck className="h-3.5 w-3.5" />
                              {u.isIdentityVerified ? 'Unverify' : 'Verify'}
                            </button>
                            <button
                              type="button"
                              onClick={() => setConfirmUser(u)}
                              className={`inline-flex items-center gap-1 rounded-lg border px-2.5 py-1.5 text-xs font-medium ${
                                isActive
                                  ? 'border-red-300 text-red-700 hover:bg-red-50 dark:border-red-900 dark:text-red-300'
                                  : 'border-emerald-300 text-emerald-700 hover:bg-emerald-50 dark:border-emerald-800 dark:text-emerald-300'
                              }`}
                            >
                              {isActive ? (
                                <>
                                  <UserX className="h-3.5 w-3.5" /> Deactivate
                                </>
                              ) : (
                                <>
                                  <UserCheck className="h-3.5 w-3.5" /> Activate
                                </>
                              )}
                            </button>
                          </div>
                        </td>
                      </tr>
                    );
                  })}
                </tbody>
              </table>
            </div>
          )}
          <Pagination
            page={page}
            totalPages={totalPages}
            total={total}
            onPageChange={(next) => load(next)}
          />
        </div>
      )}

      <ConfirmDialog
        open={Boolean(confirmUser)}
        title={
          confirmUser?.isActive !== false
            ? 'Deactivate User Account'
            : 'Activate User Account'
        }
        description={
          confirmUser?.isActive !== false
            ? `Deactivating "${confirmUser?.fullName ?? ''}" will block them from signing in.`
            : `Restore access for "${confirmUser?.fullName ?? ''}"?`
        }
        confirmLabel={
          confirmUser?.isActive !== false ? 'Deactivate' : 'Activate'
        }
        danger={confirmUser?.isActive !== false}
        loading={updating}
        onConfirm={handleConfirmToggleActive}
        onCancel={() => setConfirmUser(null)}
      />
    </div>
  );
}
