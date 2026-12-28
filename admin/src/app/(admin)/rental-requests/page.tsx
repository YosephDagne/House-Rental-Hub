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
          <h1 className="text-2xl font-bold tracking-tight text-ink">
            Rental Requests
          </h1>
          <p className="mt-1 text-sm text-ink-muted">
            Manage community housing and roommate requests submitted from the mobile app.
          </p>
        </div>
        <button
          type="button"
          onClick={() => load(page)}
          className="inline-flex items-center gap-2 rounded-xl border border-line bg-card px-3.5 py-2 text-sm font-medium text-ink-secondary transition-colors hover:bg-hover hover:text-ink"
        >
          <RefreshCw className="h-4 w-4" />
          Refresh
        </button>
      </div>

      <div className="flex flex-wrap items-center gap-3 rounded-2xl border border-line-subtle bg-card p-4">
        <select
          value={statusFilter}
          onChange={(e) => setStatusFilter(e.target.value)}
          className="rounded-xl border border-line bg-input text-ink px-3 py-2 text-sm "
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
          className="w-full max-w-xs rounded-xl border border-line bg-input text-ink px-3.5 py-2 text-sm "
        />
        <button
          type="button"
          onClick={() => load(1)}
          className="rounded-xl bg-betora px-4 py-2 text-sm font-semibold text-primary-foreground transition-colors hover:bg-betora-hover"
        >
          Search
        </button>
      </div>

      {error ? (
        <ErrorState message={error} onRetry={() => load(page)} />
      ) : (
        <div className="overflow-hidden rounded-2xl border border-line-subtle bg-card">
          {loading ? (
            <LoadingState label="Loading rental requests..." />
          ) : requests.length === 0 ? (
            <EmptyState title="No rental requests found" />
          ) : (
            <div className="overflow-x-auto">
              <table className="w-full text-left text-sm">
                <thead className="border-b border-line-subtle bg-surface text-xs font-semibold uppercase tracking-wider text-ink-muted">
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
                <tbody className="divide-y divide-line-subtle">
                  {requests.map((r) => {
                    const id = r.id || r._id || '';
                    return (
                      <tr key={id} className="transition-colors hover:bg-hover/60">
                        <td className="px-4 py-3">
                          <div className="max-w-xs truncate font-semibold text-ink">
                            {r.title}
                          </div>
                          <div className="max-w-xs truncate text-xs text-ink-muted">
                            {r.user?.fullName || 'User'}
                          </div>
                        </td>
                        <td className="px-4 py-3 text-ink-secondary">
                          {r.propertyType}
                        </td>
                        <td className="px-4 py-3 text-ink-secondary">
                          {r.city}
                        </td>
                        <td className="px-4 py-3 whitespace-nowrap font-medium text-ink">
                          {formatEtb(r.maxBudget)}
                        </td>
                        <td className="px-4 py-3 whitespace-nowrap text-ink-secondary">
                          {r.contactPhone}
                        </td>
                        <td className="px-4 py-3">
                          <Badge variant={statusBadgeVariant(r.status)}>
                            {r.status}
                          </Badge>
                        </td>
                        <td className="px-4 py-3 whitespace-nowrap text-ink-muted">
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
                              className="rounded-lg border border-line bg-input text-ink px-2 py-1 text-xs "
                            >
                              <option value="ACTIVE">Active</option>
                              <option value="FULFILLED">Fulfilled</option>
                              <option value="CANCELLED">Cancelled</option>
                            </select>
                            <button
                              type="button"
                              title="Delete"
                              onClick={() => setDeleteTarget(r)}
                              className="rounded-lg border border-destructive-border bg-destructive-soft p-1.5 text-destructive-text transition-colors hover:opacity-90"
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
