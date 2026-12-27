'use client';

import { useCallback, useEffect, useState } from 'react';
import { RefreshCw, Trash2 } from 'lucide-react';
import { adminService } from '@/services/admin.service';
import { getErrorMessage } from '@/lib/api';
import { formatDate, formatEtb } from '@/lib/format';
import { RentalRequest } from '@/types';
import { Badge, statusBadgeVariant } from '@/components/ui/Badge';
import { ConfirmDialog } from '@/components/ui/ConfirmDialog';
import {
  EmptyState,
  ErrorState,
  LoadingState,
  Pagination,
} from '@/components/ui/StateViews';
import { useToast } from '@/components/ui/Toast';

export default function RentalRequestsPage() {
  const { showToast } = useToast();
  const [requests, setRequests] = useState<RentalRequest[]>([]);
  const [page, setPage] = useState(1);
  const [totalPages, setTotalPages] = useState(1);
  const [total, setTotal] = useState(0);
  const [statusFilter, setStatusFilter] = useState('');
  const [searchFilter, setSearchFilter] = useState('');
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [deleteTarget, setDeleteTarget] = useState<RentalRequest | null>(null);
  const [deleting, setDeleting] = useState(false);

  const load = useCallback(
    async (targetPage = page) => {
      setLoading(true);
      setError(null);
      try {
        const res = await adminService.getRentalRequests({
          page: targetPage,
          limit: 15,
          ...(statusFilter ? { status: statusFilter } : {}),
          ...(searchFilter.trim() ? { search: searchFilter.trim() } : {}),
        });
        setRequests(res.requests ?? []);
        setPage(res.page ?? targetPage);
        setTotalPages(res.totalPages ?? 1);
        setTotal(res.total ?? 0);
      } catch (err) {
        setError(getErrorMessage(err, 'Failed to load rental requests.'));
      } finally {
        setLoading(false);
      }
    },
    [page, statusFilter, searchFilter],
  );

  useEffect(() => {
    const id = setTimeout(() => {
      void load(1);
    }, 0);
    return () => clearTimeout(id);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [statusFilter]);

  const handleStatusChange = async (
    request: RentalRequest,
    nextStatus: 'ACTIVE' | 'FULFILLED' | 'CANCELLED',
  ) => {
    try {
      await adminService.updateRentalRequestStatus(
        request.id || request._id || '',
        nextStatus,
      );
      showToast('Rental request status updated.');
      await load(page);
    } catch (err) {
      showToast(getErrorMessage(err), 'error');
    }
  };

  const handleConfirmDelete = async () => {
    if (!deleteTarget) return;
    setDeleting(true);
    try {
      await adminService.deleteRentalRequest(
        deleteTarget.id || deleteTarget._id || '',
      );
      showToast('Rental request deleted.');
      setDeleteTarget(null);
      await load(page);
    } catch (err) {
      showToast(getErrorMessage(err), 'error');
    } finally {
      setDeleting(false);
    }
  };

  return (
    <div className="space-y-5">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h1 className="text-2xl font-bold tracking-tight text-slate-900 dark:text-white">
            Rental Requests
          </h1>
          <p className="mt-1 text-sm text-slate-500 dark:text-zinc-400">
            Manage community housing and roommate requests submitted from the mobile app.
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
        <select
          value={statusFilter}
          onChange={(e) => setStatusFilter(e.target.value)}
          className="rounded-xl border border-slate-300 bg-white px-3 py-2 text-sm dark:border-zinc-700 dark:bg-zinc-900 dark:text-white"
        >
          <option value="">All Statuses</option>
          <option value="ACTIVE">Active</option>
          <option value="FULFILLED">Fulfilled</option>
          <option value="CANCELLED">Cancelled</option>
        </select>
        <input
          type="text"
          value={searchFilter}
          onChange={(e) => setSearchFilter(e.target.value)}
          placeholder="Search title, city, or area..."
          className="w-full max-w-xs rounded-xl border border-slate-300 bg-white px-3.5 py-2 text-sm dark:border-zinc-700 dark:bg-zinc-900 dark:text-white"
        />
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
            <LoadingState label="Loading rental requests..." />
          ) : requests.length === 0 ? (
            <EmptyState title="No rental requests found" />
          ) : (
            <div className="overflow-x-auto">
              <table className="w-full text-left text-sm">
                <thead className="border-b border-slate-200 bg-slate-50 text-xs font-semibold uppercase tracking-wider text-slate-500 dark:border-zinc-800 dark:bg-zinc-900/70 dark:text-zinc-400">
                  <tr>
                    <th className="px-4 py-3">Request</th>
                    <th className="px-4 py-3">Category</th>
                    <th className="px-4 py-3">City</th>
                    <th className="px-4 py-3">Max Budget</th>
                    <th className="px-4 py-3">Contact</th>
                    <th className="px-4 py-3">Status</th>
                    <th className="px-4 py-3">Posted</th>
                    <th className="px-4 py-3 text-right">Actions</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-slate-100 dark:divide-zinc-800">
                  {requests.map((r) => {
                    const id = r.id || r._id || '';
                    return (
                      <tr key={id} className="hover:bg-slate-50/70 dark:hover:bg-zinc-900/40">
                        <td className="px-4 py-3">
                          <div className="max-w-xs truncate font-semibold text-slate-900 dark:text-white">
                            {r.title}
                          </div>
                          <div className="max-w-xs truncate text-xs text-slate-500 dark:text-zinc-400">
                            {r.user?.fullName || 'User'}
                          </div>
                        </td>
                        <td className="px-4 py-3 text-slate-700 dark:text-zinc-300">
                          {r.propertyType}
                        </td>
                        <td className="px-4 py-3 text-slate-700 dark:text-zinc-300">
                          {r.city}
                        </td>
                        <td className="px-4 py-3 whitespace-nowrap font-medium text-slate-900 dark:text-white">
                          {formatEtb(r.maxBudget)}
                        </td>
                        <td className="px-4 py-3 whitespace-nowrap text-slate-700 dark:text-zinc-300">
                          {r.contactPhone}
                        </td>
                        <td className="px-4 py-3">
                          <Badge variant={statusBadgeVariant(r.status)}>
                            {r.status}
                          </Badge>
                        </td>
                        <td className="px-4 py-3 whitespace-nowrap text-slate-500 dark:text-zinc-400">
                          {formatDate(r.createdAt)}
                        </td>
                        <td className="px-4 py-3">
                          <div className="flex items-center justify-end gap-1.5">
                            <select
                              value={r.status}
                              onChange={(e) =>
                                handleStatusChange(
                                  r,
                                  e.target.value as 'ACTIVE' | 'FULFILLED' | 'CANCELLED',
                                )
                              }
                              className="rounded-lg border border-slate-300 bg-white px-2 py-1 text-xs dark:border-zinc-700 dark:bg-zinc-900 dark:text-white"
                            >
                              <option value="ACTIVE">Active</option>
                              <option value="FULFILLED">Fulfilled</option>
                              <option value="CANCELLED">Cancelled</option>
                            </select>
                            <button
                              type="button"
                              title="Delete"
                              onClick={() => setDeleteTarget(r)}
                              className="rounded-lg border border-red-300 bg-red-50 p-1.5 text-red-700 hover:bg-red-100 dark:border-red-900 dark:bg-red-950/50 dark:text-red-300"
                            >
                              <Trash2 className="h-4 w-4" />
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
        open={Boolean(deleteTarget)}
        title="Delete Rental Request"
        description={`Delete "${deleteTarget?.title ?? ''}" permanently?`}
        confirmLabel="Delete Request"
        loading={deleting}
        onConfirm={handleConfirmDelete}
        onCancel={() => setDeleteTarget(null)}
      />
    </div>
  );
}
