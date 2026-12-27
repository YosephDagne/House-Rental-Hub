'use client';

import { useCallback, useEffect, useState } from 'react';
import {
  Check,
  Megaphone,
  RefreshCw,
  Star,
  Trash2,
  X,
} from 'lucide-react';
import { adminService } from '@/services/admin.service';
import { getErrorMessage } from '@/lib/api';
import { formatEtb } from '@/lib/format';
import { Property } from '@/types';
import { Badge, statusBadgeVariant } from '@/components/ui/Badge';
import { ConfirmDialog } from '@/components/ui/ConfirmDialog';
import {
  EmptyState,
  ErrorState,
  LoadingState,
  Pagination,
} from '@/components/ui/StateViews';
import { useToast } from '@/components/ui/Toast';

export default function PropertiesPage() {
  const { showToast } = useToast();
  const [properties, setProperties] = useState<Property[]>([]);
  const [page, setPage] = useState(1);
  const [totalPages, setTotalPages] = useState(1);
  const [total, setTotal] = useState(0);
  const [statusFilter, setStatusFilter] = useState('');
  const [cityFilter, setCityFilter] = useState('');
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [deleteTarget, setDeleteTarget] = useState<Property | null>(null);
  const [deleting, setDeleting] = useState(false);

  const load = useCallback(
    async (targetPage = page) => {
      setLoading(true);
      setError(null);
      try {
        const res = await adminService.getProperties({
          page: targetPage,
          limit: 15,
          ...(statusFilter ? { status: statusFilter } : {}),
          ...(cityFilter.trim() ? { city: cityFilter.trim() } : {}),
        });
        setProperties(res.properties ?? []);
        setPage(res.page ?? targetPage);
        setTotalPages(res.totalPages ?? 1);
        setTotal(res.total ?? 0);
      } catch (err) {
        setError(getErrorMessage(err, 'Failed to load properties.'));
      } finally {
        setLoading(false);
      }
    },
    [page, statusFilter, cityFilter],
  );

  useEffect(() => {
    const id = setTimeout(() => {
      void load(1);
    }, 0);
    return () => clearTimeout(id);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [statusFilter]);

  const handleVerify = async (property: Property, action: 'APPROVE' | 'REJECT') => {
    const id = property.id || property._id || '';
    try {
      await adminService.verifyProperty(id, action);
      showToast(`Property ${action === 'APPROVE' ? 'approved' : 'rejected'}.`);
      await load(page);
    } catch (err) {
      showToast(getErrorMessage(err), 'error');
    }
  };

  const handlePromotion = async (
    property: Property,
    field: 'isFeatured' | 'isSponsored',
    value: boolean,
  ) => {
    const id = property.id || property._id || '';
    try {
      await adminService.updatePropertyPromotion(id, { [field]: value });
      showToast('Property promotion updated.');
      await load(page);
    } catch (err) {
      showToast(getErrorMessage(err), 'error');
    }
  };

  const handleConfirmDelete = async () => {
    if (!deleteTarget) return;
    setDeleting(true);
    try {
      await adminService.deleteProperty(deleteTarget.id || deleteTarget._id || '');
      showToast('Property deleted.');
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
            Properties
          </h1>
          <p className="mt-1 text-sm text-slate-500 dark:text-zinc-400">
            Moderate listings, approve/reject submissions, and manage Featured &amp; Sponsored placement.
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

      {/* Filters */}
      <div className="flex flex-wrap items-center gap-3 rounded-2xl border border-slate-200 bg-white p-4 dark:border-zinc-800 dark:bg-[#141815]">
        <select
          value={statusFilter}
          onChange={(e) => setStatusFilter(e.target.value)}
          className="rounded-xl border border-slate-300 bg-white px-3 py-2 text-sm dark:border-zinc-700 dark:bg-zinc-900 dark:text-white"
        >
          <option value="">All Statuses</option>
          <option value="ACTIVE">Active</option>
          <option value="PENDING_REVIEW">Pending Review</option>
          <option value="DRAFT">Draft</option>
          <option value="INACTIVE">Inactive</option>
          <option value="SUSPENDED">Suspended</option>
        </select>
        <input
          type="text"
          value={cityFilter}
          onChange={(e) => setCityFilter(e.target.value)}
          placeholder="Filter by city..."
          className="w-full max-w-xs rounded-xl border border-slate-300 bg-white px-3.5 py-2 text-sm dark:border-zinc-700 dark:bg-zinc-900 dark:text-white"
        />
        <button
          type="button"
          onClick={() => load(1)}
          className="rounded-xl bg-[#1a5638] px-4 py-2 text-sm font-semibold text-white hover:bg-[#14432c]"
        >
          Apply
        </button>
      </div>

      {error ? (
        <ErrorState message={error} onRetry={() => load(page)} />
      ) : (
        <div className="overflow-hidden rounded-2xl border border-slate-200 bg-white dark:border-zinc-800 dark:bg-[#141815]">
          {loading ? (
            <LoadingState label="Loading properties..." />
          ) : properties.length === 0 ? (
            <EmptyState
              title="No properties found"
              description="Try adjusting your status or city filter."
            />
          ) : (
            <div className="overflow-x-auto">
              <table className="w-full text-left text-sm">
                <thead className="border-b border-slate-200 bg-slate-50 text-xs font-semibold uppercase tracking-wider text-slate-500 dark:border-zinc-800 dark:bg-zinc-900/70 dark:text-zinc-400">
                  <tr>
                    <th className="px-4 py-3">Property</th>
                    <th className="px-4 py-3">Type</th>
                    <th className="px-4 py-3">City</th>
                    <th className="px-4 py-3">Price</th>
                    <th className="px-4 py-3">Promotion</th>
                    <th className="px-4 py-3">Status</th>
                    <th className="px-4 py-3 text-right">Actions</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-slate-100 dark:divide-zinc-800">
                  {properties.map((p) => {
                    const id = p.id || p._id || '';
                    const priceAmount = p.price?.amount ?? p.monthlyRent ?? 0;
                    return (
                      <tr key={id} className="hover:bg-slate-50/70 dark:hover:bg-zinc-900/40">
                        <td className="px-4 py-3">
                          <div className="max-w-xs truncate font-semibold text-slate-900 dark:text-white">
                            {p.title}
                          </div>
                          <div className="text-xs text-slate-500 dark:text-zinc-400">
                            {p.listingType} · {p.bedrooms} bd · {p.bathrooms} ba
                          </div>
                        </td>
                        <td className="px-4 py-3 text-slate-700 dark:text-zinc-300">
                          {p.propertyType}
                        </td>
                        <td className="px-4 py-3 text-slate-700 dark:text-zinc-300">
                          {p.location?.city || '—'}
                        </td>
                        <td className="px-4 py-3 font-medium whitespace-nowrap text-slate-900 dark:text-white">
                          {formatEtb(priceAmount)}
                        </td>
                        <td className="px-4 py-3">
                          <div className="flex flex-wrap gap-1.5">
                            {p.isFeatured && <Badge variant="success">Featured</Badge>}
                            {p.isSponsored && <Badge variant="warning">Sponsored</Badge>}
                            {!p.isFeatured && !p.isSponsored && (
                              <span className="text-xs text-slate-400">—</span>
                            )}
                          </div>
                        </td>
                        <td className="px-4 py-3">
                          <Badge variant={statusBadgeVariant(p.status)}>
                            {p.status}
                          </Badge>
                        </td>
                        <td className="px-4 py-3">
                          <div className="flex items-center justify-end gap-1.5">
                            <button
                              type="button"
                              title={p.isFeatured ? 'Remove Featured' : 'Mark Featured'}
                              onClick={() => handlePromotion(p, 'isFeatured', !p.isFeatured)}
                              className={`rounded-lg border p-1.5 ${
                                p.isFeatured
                                  ? 'border-emerald-300 bg-emerald-50 text-emerald-700 dark:border-emerald-800 dark:bg-emerald-950/60 dark:text-emerald-300'
                                  : 'border-slate-300 text-slate-500 hover:bg-slate-100 dark:border-zinc-700 dark:text-zinc-400 dark:hover:bg-zinc-800'
                              }`}
                            >
                              <Star className="h-4 w-4" />
                            </button>
                            <button
                              type="button"
                              title={p.isSponsored ? 'Remove Sponsored' : 'Mark Sponsored'}
                              onClick={() => handlePromotion(p, 'isSponsored', !p.isSponsored)}
                              className={`rounded-lg border p-1.5 ${
                                p.isSponsored
                                  ? 'border-amber-300 bg-amber-50 text-amber-700 dark:border-amber-800 dark:bg-amber-950/60 dark:text-amber-300'
                                  : 'border-slate-300 text-slate-500 hover:bg-slate-100 dark:border-zinc-700 dark:text-zinc-400 dark:hover:bg-zinc-800'
                              }`}
                            >
                              <Megaphone className="h-4 w-4" />
                            </button>
                            <button
                              type="button"
                              title="Approve"
                              onClick={() => handleVerify(p, 'APPROVE')}
                              className="rounded-lg border border-emerald-300 bg-emerald-50 p-1.5 text-emerald-700 hover:bg-emerald-100 dark:border-emerald-800 dark:bg-emerald-950/60 dark:text-emerald-300"
                            >
                              <Check className="h-4 w-4" />
                            </button>
                            <button
                              type="button"
                              title="Reject"
                              onClick={() => handleVerify(p, 'REJECT')}
                              className="rounded-lg border border-amber-300 bg-amber-50 p-1.5 text-amber-700 hover:bg-amber-100 dark:border-amber-800 dark:bg-amber-950/60 dark:text-amber-300"
                            >
                              <X className="h-4 w-4" />
                            </button>
                            <button
                              type="button"
                              title="Delete"
                              onClick={() => setDeleteTarget(p)}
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
        title="Delete Property Listing"
        description={`Are you sure you want to permanently delete "${deleteTarget?.title ?? ''}"?`}
        confirmLabel="Delete Property"
        loading={deleting}
        onConfirm={handleConfirmDelete}
        onCancel={() => setDeleteTarget(null)}
      />
    </div>
  );
}
