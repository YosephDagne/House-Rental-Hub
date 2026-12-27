'use client';

import { useCallback, useEffect, useState } from 'react';
import {
  Check,
  Eye,
  Megaphone,
  Pencil,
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
  const [searchFilter, setSearchFilter] = useState('');
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [deleteTarget, setDeleteTarget] = useState<Property | null>(null);
  const [deleting, setDeleting] = useState(false);

  // View Details modal state
  const [viewTarget, setViewTarget] = useState<Property | null>(null);

  // Approve confirmation dialog state
  const [approveTarget, setApproveTarget] = useState<Property | null>(null);
  const [approving, setApproving] = useState(false);

  // Reject modal (mandatory reason) state
  const [rejectTarget, setRejectTarget] = useState<Property | null>(null);
  const [rejectReason, setRejectReason] = useState('');
  const [rejecting, setRejecting] = useState(false);

  // Edit modal state
  const [editTarget, setEditTarget] = useState<Property | null>(null);
  const [editTitle, setEditTitle] = useState('');
  const [editStatus, setEditStatus] = useState('ACTIVE');
  const [editPrice, setEditPrice] = useState('');
  const [editBedrooms, setEditBedrooms] = useState('');
  const [editBathrooms, setEditBathrooms] = useState('');
  const [editNote, setEditNote] = useState('');
  const [savingEdit, setSavingEdit] = useState(false);

  const openEdit = (p: Property) => {
    setEditTarget(p);
    setEditTitle(p.title);
    setEditStatus(p.status);
    setEditPrice(String(p.price?.amount ?? p.monthlyRent ?? 0));
    setEditBedrooms(String(p.bedrooms ?? 0));
    setEditBathrooms(String(p.bathrooms ?? 0));
    setEditNote(p.verificationNote || '');
  };

  const handleSaveEdit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!editTarget) return;
    setSavingEdit(true);
    try {
      await adminService.updateProperty(editTarget.id || editTarget._id || '', {
        title: editTitle.trim(),
        status: editStatus,
        priceAmount: Number(editPrice),
        bedrooms: Number(editBedrooms),
        bathrooms: Number(editBathrooms),
        verificationNote: editNote.trim(),
      });
      showToast('Property updated.');
      setEditTarget(null);
      await load(page);
    } catch (err) {
      showToast(getErrorMessage(err), 'error');
    } finally {
      setSavingEdit(false);
    }
  };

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
          ...(searchFilter.trim() ? { search: searchFilter.trim() } : {}),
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
    [page, statusFilter, cityFilter, searchFilter],
  );

  useEffect(() => {
    const id = setTimeout(() => {
      void load(1);
    }, 0);
    return () => clearTimeout(id);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [statusFilter]);

  const handleConfirmApprove = async () => {
    if (!approveTarget) return;
    setApproving(true);
    try {
      await adminService.verifyProperty(
        approveTarget.id || approveTarget._id || '',
        'APPROVE',
      );
      showToast('Property approved and published.');
      setApproveTarget(null);
      setViewTarget(null);
      await load(page);
    } catch (err) {
      showToast(getErrorMessage(err), 'error');
    } finally {
      setApproving(false);
    }
  };

  const handleConfirmReject = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!rejectTarget) return;
    const reason = rejectReason.trim();
    if (!reason) {
      showToast('Please enter a rejection reason.', 'error');
      return;
    }
    setRejecting(true);
    try {
      await adminService.verifyProperty(
        rejectTarget.id || rejectTarget._id || '',
        'REJECT',
        reason,
      );
      showToast('Property rejected and owner notified.');
      setRejectTarget(null);
      setRejectReason('');
      setViewTarget(null);
      await load(page);
    } catch (err) {
      showToast(getErrorMessage(err), 'error');
    } finally {
      setRejecting(false);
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
          <option value="ACTIVE">Approved (Active)</option>
          <option value="PENDING_REVIEW">Pending Review</option>
          <option value="REJECTED">Rejected</option>
          <option value="SOLD">Sold</option>
          <option value="RENTED">Rented</option>
          <option value="DRAFT">Draft</option>
          <option value="INACTIVE">Inactive</option>
          <option value="SUSPENDED">Suspended</option>
        </select>
        <input
          type="text"
          value={searchFilter}
          onChange={(e) => setSearchFilter(e.target.value)}
          placeholder="Search title or area..."
          className="w-full max-w-xs rounded-xl border border-slate-300 bg-white px-3.5 py-2 text-sm dark:border-zinc-700 dark:bg-zinc-900 dark:text-white"
        />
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
                              title="View Details"
                              onClick={() => setViewTarget(p)}
                              className="rounded-lg border border-slate-300 p-1.5 text-slate-600 hover:bg-slate-100 dark:border-zinc-700 dark:text-zinc-300 dark:hover:bg-zinc-800"
                            >
                              <Eye className="h-4 w-4" />
                            </button>
                            <button
                              type="button"
                              title="Approve"
                              onClick={() => setApproveTarget(p)}
                              className="rounded-lg border border-emerald-300 bg-emerald-50 p-1.5 text-emerald-700 hover:bg-emerald-100 dark:border-emerald-800 dark:bg-emerald-950/60 dark:text-emerald-300"
                            >
                              <Check className="h-4 w-4" />
                            </button>
                            <button
                              type="button"
                              title="Reject"
                              onClick={() => {
                                setRejectTarget(p);
                                setRejectReason(p.verificationNote || '');
                              }}
                              className="rounded-lg border border-amber-300 bg-amber-50 p-1.5 text-amber-700 hover:bg-amber-100 dark:border-amber-800 dark:bg-amber-950/60 dark:text-amber-300"
                            >
                              <X className="h-4 w-4" />
                            </button>
                            <button
                              type="button"
                              title="Edit Property"
                              onClick={() => openEdit(p)}
                              className="rounded-lg border border-slate-300 p-1.5 text-slate-600 hover:bg-slate-100 dark:border-zinc-700 dark:text-zinc-300 dark:hover:bg-zinc-800"
                            >
                              <Pencil className="h-4 w-4" />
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

      {editTarget && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4">
          <div className="w-full max-w-md rounded-2xl border border-slate-200 bg-white p-6 shadow-xl dark:border-zinc-800 dark:bg-[#141815]">
            <div className="mb-4 flex items-center justify-between">
              <h2 className="text-lg font-bold text-slate-900 dark:text-white">
                Edit Property
              </h2>
              <button
                type="button"
                onClick={() => setEditTarget(null)}
                className="rounded-lg p-1 text-slate-500 hover:bg-slate-100 dark:hover:bg-zinc-800"
              >
                <X className="h-5 w-5" />
              </button>
            </div>
            <form onSubmit={handleSaveEdit} className="space-y-3">
              <div>
                <label className="mb-1 block text-xs font-medium text-slate-600 dark:text-zinc-400">Title</label>
                <input
                  type="text"
                  required
                  value={editTitle}
                  onChange={(e) => setEditTitle(e.target.value)}
                  className="w-full rounded-xl border border-slate-300 bg-white px-3 py-2 text-sm dark:border-zinc-700 dark:bg-zinc-900 dark:text-white"
                />
              </div>
              <div className="grid grid-cols-2 gap-3">
                <div>
                  <label className="mb-1 block text-xs font-medium text-slate-600 dark:text-zinc-400">Status</label>
                  <select
                    value={editStatus}
                    onChange={(e) => setEditStatus(e.target.value)}
                    className="w-full rounded-xl border border-slate-300 bg-white px-3 py-2 text-sm dark:border-zinc-700 dark:bg-zinc-900 dark:text-white"
                  >
                    <option value="ACTIVE">Active</option>
                    <option value="PENDING_REVIEW">Pending Review</option>
                    <option value="REJECTED">Rejected</option>
                    <option value="INACTIVE">Inactive</option>
                    <option value="SUSPENDED">Suspended</option>
                    <option value="RENTED">Rented</option>
                    <option value="SOLD">Sold</option>
                  </select>
                </div>
                <div>
                  <label className="mb-1 block text-xs font-medium text-slate-600 dark:text-zinc-400">Price (ETB)</label>
                  <input
                    type="number"
                    min={0}
                    required
                    value={editPrice}
                    onChange={(e) => setEditPrice(e.target.value)}
                    className="w-full rounded-xl border border-slate-300 bg-white px-3 py-2 text-sm dark:border-zinc-700 dark:bg-zinc-900 dark:text-white"
                  />
                </div>
              </div>
              <div className="grid grid-cols-2 gap-3">
                <div>
                  <label className="mb-1 block text-xs font-medium text-slate-600 dark:text-zinc-400">Bedrooms</label>
                  <input
                    type="number"
                    min={0}
                    value={editBedrooms}
                    onChange={(e) => setEditBedrooms(e.target.value)}
                    className="w-full rounded-xl border border-slate-300 bg-white px-3 py-2 text-sm dark:border-zinc-700 dark:bg-zinc-900 dark:text-white"
                  />
                </div>
                <div>
                  <label className="mb-1 block text-xs font-medium text-slate-600 dark:text-zinc-400">Bathrooms</label>
                  <input
                    type="number"
                    min={0}
                    value={editBathrooms}
                    onChange={(e) => setEditBathrooms(e.target.value)}
                    className="w-full rounded-xl border border-slate-300 bg-white px-3 py-2 text-sm dark:border-zinc-700 dark:bg-zinc-900 dark:text-white"
                  />
                </div>
              </div>
              <div>
                <label className="mb-1 block text-xs font-medium text-slate-600 dark:text-zinc-400">Verification Note</label>
                <input
                  type="text"
                  value={editNote}
                  onChange={(e) => setEditNote(e.target.value)}
                  className="w-full rounded-xl border border-slate-300 bg-white px-3 py-2 text-sm dark:border-zinc-700 dark:bg-zinc-900 dark:text-white"
                />
              </div>
              <div className="flex justify-end gap-2 pt-2">
                <button
                  type="button"
                  onClick={() => setEditTarget(null)}
                  className="rounded-xl border border-slate-300 px-4 py-2 text-sm font-medium text-slate-700 dark:border-zinc-700 dark:text-zinc-300"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={savingEdit}
                  className="rounded-xl bg-[#1a5638] px-4 py-2 text-sm font-semibold text-white hover:bg-[#14432c] disabled:opacity-60"
                >
                  {savingEdit ? 'Saving...' : 'Save Changes'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {viewTarget && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4">
          <div className="max-h-[90vh] w-full max-w-2xl overflow-y-auto rounded-2xl border border-slate-200 bg-white p-6 shadow-xl dark:border-zinc-800 dark:bg-[#141815]">
            <div className="mb-4 flex items-start justify-between gap-3">
              <div>
                <h2 className="text-lg font-bold text-slate-900 dark:text-white">
                  {viewTarget.title}
                </h2>
                <div className="mt-1 flex flex-wrap items-center gap-2 text-xs text-slate-500 dark:text-zinc-400">
                  <Badge variant={statusBadgeVariant(viewTarget.status)}>
                    {viewTarget.status}
                  </Badge>
                  <span>{viewTarget.propertyType}</span>
                  <span>·</span>
                  <span>{viewTarget.listingType}</span>
                  <span>·</span>
                  <span>{formatEtb(viewTarget.price?.amount ?? viewTarget.monthlyRent ?? 0)}</span>
                </div>
              </div>
              <button
                type="button"
                onClick={() => setViewTarget(null)}
                className="rounded-lg p-1 text-slate-500 hover:bg-slate-100 dark:hover:bg-zinc-800"
              >
                <X className="h-5 w-5" />
              </button>
            </div>

            {viewTarget.images && viewTarget.images.length > 0 && (
              <div className="mb-4 grid grid-cols-2 gap-2 sm:grid-cols-3">
                {viewTarget.images.map((img, i) => (
                  // eslint-disable-next-line @next/next/no-img-element
                  <img
                    key={`${img.url}-${i}`}
                    src={img.url}
                    alt={`${viewTarget.title} ${i + 1}`}
                    className="h-28 w-full rounded-xl object-cover"
                  />
                ))}
              </div>
            )}

            <div className="space-y-3 text-sm">
              <p className="text-slate-700 dark:text-zinc-300">
                {viewTarget.description || 'No description provided.'}
              </p>
              <div className="grid grid-cols-2 gap-3 rounded-xl bg-slate-50 p-3 text-xs dark:bg-zinc-900">
                <div>
                  <span className="text-slate-500 dark:text-zinc-400">Location</span>
                  <div className="font-medium text-slate-900 dark:text-white">
                    {[viewTarget.location?.neighborhood, viewTarget.location?.subCity, viewTarget.location?.city, viewTarget.location?.region].filter(Boolean).join(', ') || '—'}
                  </div>
                </div>
                <div>
                  <span className="text-slate-500 dark:text-zinc-400">Owner / Agent</span>
                  <div className="font-medium text-slate-900 dark:text-white">
                    {viewTarget.owner?.fullName || '—'} ({viewTarget.owner?.phone || viewTarget.owner?.email || 'No contact'})
                  </div>
                </div>
                <div>
                  <span className="text-slate-500 dark:text-zinc-400">Specs</span>
                  <div className="font-medium text-slate-900 dark:text-white">
                    {viewTarget.bedrooms} bd · {viewTarget.bathrooms} ba · {viewTarget.area} m²
                  </div>
                </div>
                {viewTarget.verificationNote && (
                  <div>
                    <span className="text-slate-500 dark:text-zinc-400">Moderation Note</span>
                    <div className="font-medium text-amber-700 dark:text-amber-300">
                      {viewTarget.verificationNote}
                    </div>
                  </div>
                )}
              </div>
            </div>

            <div className="mt-5 flex justify-end gap-2">
              <button
                type="button"
                onClick={() => {
                  setRejectTarget(viewTarget);
                  setRejectReason(viewTarget.verificationNote || '');
                }}
                className="rounded-xl border border-amber-300 bg-amber-50 px-4 py-2 text-sm font-semibold text-amber-800 hover:bg-amber-100 dark:border-amber-800 dark:bg-amber-950/60 dark:text-amber-300"
              >
                Reject
              </button>
              <button
                type="button"
                onClick={() => setApproveTarget(viewTarget)}
                className="rounded-xl bg-[#1a5638] px-4 py-2 text-sm font-semibold text-white hover:bg-[#14432c]"
              >
                Approve &amp; Publish
              </button>
            </div>
          </div>
        </div>
      )}

      {rejectTarget && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4">
          <div className="w-full max-w-md rounded-2xl border border-slate-200 bg-white p-6 shadow-xl dark:border-zinc-800 dark:bg-[#141815]">
            <h2 className="text-lg font-bold text-slate-900 dark:text-white">
              Reject Property
            </h2>
            <p className="mt-1 text-sm text-slate-500 dark:text-zinc-400">
              Provide a clear reason for rejecting &ldquo;{rejectTarget.title}&rdquo;. The owner will be notified.
            </p>
            <form onSubmit={handleConfirmReject} className="mt-4 space-y-3">
              <textarea
                rows={3}
                required
                value={rejectReason}
                onChange={(e) => setRejectReason(e.target.value)}
                placeholder="e.g., Photos are blurry or price appears incomplete."
                className="w-full rounded-xl border border-slate-300 bg-white px-3 py-2 text-sm dark:border-zinc-700 dark:bg-zinc-900 dark:text-white"
              />
              <div className="flex justify-end gap-2">
                <button
                  type="button"
                  onClick={() => {
                    setRejectTarget(null);
                    setRejectReason('');
                  }}
                  className="rounded-xl border border-slate-300 px-4 py-2 text-sm font-medium text-slate-700 dark:border-zinc-700 dark:text-zinc-300"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={rejecting}
                  className="rounded-xl bg-red-600 px-4 py-2 text-sm font-semibold text-white hover:bg-red-700 disabled:opacity-60"
                >
                  {rejecting ? 'Rejecting...' : 'Confirm Reject'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      <ConfirmDialog
        open={Boolean(approveTarget)}
        title="Approve & Publish Property"
        description={`Approve "${approveTarget?.title ?? ''}" and make it publicly visible on BETORA?`}
        confirmLabel="Approve Property"
        danger={false}
        loading={approving}
        onConfirm={handleConfirmApprove}
        onCancel={() => setApproveTarget(null)}
      />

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
