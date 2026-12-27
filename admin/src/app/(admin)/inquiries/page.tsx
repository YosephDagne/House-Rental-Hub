'use client';

import { useCallback, useEffect, useState } from 'react';
import { RefreshCw } from 'lucide-react';
import { adminService } from '@/services/admin.service';
import { getErrorMessage } from '@/lib/api';
import { formatDateTime } from '@/lib/format';
import { Badge, statusBadgeVariant } from '@/components/ui/Badge';
import {
  EmptyState,
  ErrorState,
  LoadingState,
  Pagination,
} from '@/components/ui/StateViews';
import { useToast } from '@/components/ui/Toast';

const INQUIRY_STATUSES = [
  'NEW',
  'CONTACTED',
  'VIEWING_REQUESTED',
  'VIEWING_CONFIRMED',
  'COMPLETED',
  'REJECTED',
  'CANCELLED',
];

interface AdminInquiryItem {
  id?: string;
  _id?: string;
  type?: string;
  message: string;
  status: string;
  contactPhone?: string;
  property?: { title?: string } | string;
  sender?: { fullName?: string; phone?: string } | string;
  receiver?: { fullName?: string; phone?: string } | string;
  createdAt?: string;
}

export default function InquiriesPage() {
  const { showToast } = useToast();
  const [inquiries, setInquiries] = useState<AdminInquiryItem[]>([]);
  const [page, setPage] = useState(1);
  const [totalPages, setTotalPages] = useState(1);
  const [total, setTotal] = useState(0);
  const [statusFilter, setStatusFilter] = useState('');
  const [searchFilter, setSearchFilter] = useState('');
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const load = useCallback(
    async (targetPage = page) => {
      setLoading(true);
      setError(null);
      try {
        const res = await adminService.getInquiries({
          page: targetPage,
          limit: 15,
          ...(statusFilter ? { status: statusFilter } : {}),
          ...(searchFilter.trim() ? { search: searchFilter.trim() } : {}),
        });
        setInquiries(res.inquiries ?? []);
        setPage(res.page ?? targetPage);
        setTotalPages(res.totalPages ?? 1);
        setTotal(res.total ?? 0);
      } catch (err) {
        setError(getErrorMessage(err, 'Failed to load inquiries.'));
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

  const handleStatusChange = async (item: AdminInquiryItem, nextStatus: string) => {
    const id = item.id || item._id || '';
    try {
      await adminService.updateInquiryStatus(id, nextStatus);
      showToast('Inquiry status updated.');
      await load(page);
    } catch (err) {
      showToast(getErrorMessage(err), 'error');
    }
  };

  return (
    <div className="space-y-5">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h1 className="text-2xl font-bold tracking-tight text-slate-900 dark:text-white">
            Inquiries
          </h1>
          <p className="mt-1 text-sm text-slate-500 dark:text-zinc-400">
            Review and manage property inquiries and viewing requests across the marketplace.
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
          {INQUIRY_STATUSES.map((s) => (
            <option key={s} value={s}>
              {s.replace(/_/g, ' ')}
            </option>
          ))}
        </select>
        <input
          type="text"
          value={searchFilter}
          onChange={(e) => setSearchFilter(e.target.value)}
          placeholder="Search message or phone..."
          className="w-full max-w-xs rounded-xl border border-slate-300 bg-white px-3.5 py-2 text-sm dark:border-zinc-700 dark:bg-zinc-900 dark:text-white"
        />
        <button
          type="button"
          onClick={() => load(1)}
          className="rounded-xl bg-betora px-4 py-2 text-sm font-semibold text-white hover:bg-[#14432c]"
        >
          Search
        </button>
      </div>

      {error ? (
        <ErrorState message={error} onRetry={() => load(page)} />
      ) : (
        <div className="overflow-hidden rounded-2xl border border-slate-200 bg-white dark:border-zinc-800 dark:bg-[#141815]">
          {loading ? (
            <LoadingState label="Loading inquiries..." />
          ) : inquiries.length === 0 ? (
            <EmptyState title="No inquiries found" />
          ) : (
            <div className="overflow-x-auto">
              <table className="w-full text-left text-sm">
                <thead className="border-b border-slate-200 bg-slate-50 text-xs font-semibold uppercase tracking-wider text-slate-500 dark:border-zinc-800 dark:bg-zinc-900/70 dark:text-zinc-400">
                  <tr>
                    <th className="px-4 py-3">Property</th>
                    <th className="px-4 py-3">Sender</th>
                    <th className="px-4 py-3">Owner / Agent</th>
                    <th className="px-4 py-3">Message</th>
                    <th className="px-4 py-3">Status</th>
                    <th className="px-4 py-3">Sent</th>
                    <th className="px-4 py-3 text-right">Update</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-slate-100 dark:divide-zinc-800">
                  {inquiries.map((inq) => {
                    const id = inq.id || inq._id || '';
                    const propLabel =
                      typeof inq.property === 'object' && inq.property
                        ? inq.property.title || 'Property'
                        : 'Property';
                    const senderLabel =
                      typeof inq.sender === 'object' && inq.sender
                        ? inq.sender.fullName || inq.sender.phone || 'User'
                        : 'User';
                    const receiverLabel =
                      typeof inq.receiver === 'object' && inq.receiver
                        ? inq.receiver.fullName || inq.receiver.phone || 'Owner'
                        : 'Owner';
                    return (
                      <tr key={id} className="hover:bg-slate-50/70 dark:hover:bg-zinc-900/40">
                        <td className="max-w-xs truncate px-4 py-3 font-semibold text-slate-900 dark:text-white">
                          {propLabel}
                        </td>
                        <td className="px-4 py-3 text-slate-700 dark:text-zinc-300">
                          {senderLabel}
                        </td>
                        <td className="px-4 py-3 text-slate-700 dark:text-zinc-300">
                          {receiverLabel}
                        </td>
                        <td className="max-w-xs truncate px-4 py-3 text-slate-500 dark:text-zinc-400">
                          {inq.message}
                        </td>
                        <td className="px-4 py-3">
                          <Badge variant={statusBadgeVariant(inq.status)}>
                            {inq.status}
                          </Badge>
                        </td>
                        <td className="px-4 py-3 whitespace-nowrap text-slate-500 dark:text-zinc-400">
                          {formatDateTime(inq.createdAt)}
                        </td>
                        <td className="px-4 py-3 text-right">
                          <select
                            value={inq.status}
                            onChange={(e) => handleStatusChange(inq, e.target.value)}
                            className="rounded-lg border border-slate-300 bg-white px-2 py-1 text-xs dark:border-zinc-700 dark:bg-zinc-900 dark:text-white"
                          >
                            {INQUIRY_STATUSES.map((s) => (
                              <option key={s} value={s}>
                                {s}
                              </option>
                            ))}
                          </select>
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
    </div>
  );
}
