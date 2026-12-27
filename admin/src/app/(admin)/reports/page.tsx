'use client';

import { useCallback, useEffect, useState } from 'react';
import { Ban, Check, RefreshCw, X } from 'lucide-react';
import { adminService } from '@/services/admin.service';
import { getErrorMessage } from '@/lib/api';
import { formatDate } from '@/lib/format';
import { ReportItem } from '@/types';
import { Badge, statusBadgeVariant } from '@/components/ui/Badge';
import { ConfirmDialog } from '@/components/ui/ConfirmDialog';
import {
  EmptyState,
  ErrorState,
  LoadingState,
  Pagination,
} from '@/components/ui/StateViews';
import { useToast } from '@/components/ui/Toast';

export default function ReportsPage() {
  const { showToast } = useToast();
  const [reports, setReports] = useState<ReportItem[]>([]);
  const [page, setPage] = useState(1);
  const [totalPages, setTotalPages] = useState(1);
  const [total, setTotal] = useState(0);
  const [statusFilter, setStatusFilter] = useState('');
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [suspendTarget, setSuspendTarget] = useState<ReportItem | null>(null);
  const [processing, setProcessing] = useState(false);

  const load = useCallback(
    async (targetPage = page) => {
      setLoading(true);
      setError(null);
      try {
        const res = await adminService.getReports({
          page: targetPage,
          limit: 15,
          ...(statusFilter ? { status: statusFilter } : {}),
        });
        setReports(res.reports ?? []);
        setPage(res.page ?? targetPage);
        setTotalPages(res.totalPages ?? 1);
        setTotal(res.total ?? 0);
      } catch (err) {
        setError(getErrorMessage(err, 'Failed to load reports.'));
      } finally {
        setLoading(false);
      }
    },
    [page, statusFilter],
  );

  useEffect(() => {
    const id = setTimeout(() => {
      void load(1);
    }, 0);
    return () => clearTimeout(id);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [statusFilter]);

  const handleAction = async (
    report: ReportItem,
    action: 'RESOLVED' | 'DISMISSED',
    suspendProperty = false,
  ) => {
    try {
      await adminService.handleReport(report.id || report._id || '', action, {
        suspendProperty,
      });
      showToast(
        suspendProperty
          ? 'Report resolved and listing suspended.'
          : `Report marked as ${action.toLowerCase()}.`,
      );
      await load(page);
    } catch (err) {
      showToast(getErrorMessage(err), 'error');
    }
  };

  const confirmSuspend = async () => {
    if (!suspendTarget) return;
    setProcessing(true);
    try {
      await handleAction(suspendTarget, 'RESOLVED', true);
      setSuspendTarget(null);
    } finally {
      setProcessing(false);
    }
  };

  return (
    <div className="space-y-5">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h1 className="text-2xl font-bold tracking-tight text-slate-900 dark:text-white">
            Reports &amp; Complaints
          </h1>
          <p className="mt-1 text-sm text-slate-500 dark:text-zinc-400">
            Review reported listings, resolve issues, or suspend offending properties.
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
          <option value="">All Reports</option>
          <option value="PENDING">Pending</option>
          <option value="RESOLVED">Resolved</option>
          <option value="DISMISSED">Dismissed</option>
        </select>
      </div>

      {error ? (
        <ErrorState message={error} onRetry={() => load(page)} />
      ) : (
        <div className="overflow-hidden rounded-2xl border border-slate-200 bg-white dark:border-zinc-800 dark:bg-[#141815]">
          {loading ? (
            <LoadingState label="Loading reports..." />
          ) : reports.length === 0 ? (
            <EmptyState title="No reports found" />
          ) : (
            <div className="overflow-x-auto">
              <table className="w-full text-left text-sm">
                <thead className="border-b border-slate-200 bg-slate-50 text-xs font-semibold uppercase tracking-wider text-slate-500 dark:border-zinc-800 dark:bg-zinc-900/70 dark:text-zinc-400">
                  <tr>
                    <th className="px-4 py-3">Property</th>
                    <th className="px-4 py-3">Reason</th>
                    <th className="px-4 py-3">Details</th>
                    <th className="px-4 py-3">Status</th>
                    <th className="px-4 py-3">Reported</th>
                    <th className="px-4 py-3 text-right">Actions</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-slate-100 dark:divide-zinc-800">
                  {reports.map((r) => {
                    const id = r.id || r._id || '';
                    const propertyLabel =
                      typeof r.property === 'object' && r.property !== null
                        ? r.property.title
                        : String(r.property ?? 'Property');
                    return (
                      <tr key={id} className="hover:bg-slate-50/70 dark:hover:bg-zinc-900/40">
                        <td className="px-4 py-3 font-semibold text-slate-900 dark:text-white">
                          {propertyLabel}
                        </td>
                        <td className="px-4 py-3 text-slate-700 dark:text-zinc-300">
                          {r.reason}
                        </td>
                        <td className="max-w-xs truncate px-4 py-3 text-slate-500 dark:text-zinc-400">
                          {r.description || '—'}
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
                            <button
                              type="button"
                              onClick={() => handleAction(r, 'RESOLVED', false)}
                              className="inline-flex items-center gap-1 rounded-lg bg-[#1a5638] px-2.5 py-1.5 text-xs font-semibold text-white hover:bg-[#14432c]"
                            >
                              <Check className="h-3.5 w-3.5" />
                              Resolve
                            </button>
                            <button
                              type="button"
                              onClick={() => setSuspendTarget(r)}
                              className="inline-flex items-center gap-1 rounded-lg border border-red-300 bg-red-50 px-2.5 py-1.5 text-xs font-semibold text-red-700 hover:bg-red-100 dark:border-red-900 dark:bg-red-950/50 dark:text-red-300"
                            >
                              <Ban className="h-3.5 w-3.5" />
                              Suspend
                            </button>
                            <button
                              type="button"
                              onClick={() => handleAction(r, 'DISMISSED', false)}
                              className="inline-flex items-center gap-1 rounded-lg border border-slate-300 px-2.5 py-1.5 text-xs font-medium text-slate-700 hover:bg-slate-100 dark:border-zinc-700 dark:text-zinc-200 dark:hover:bg-zinc-800"
                            >
                              <X className="h-3.5 w-3.5" />
                              Dismiss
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
        open={Boolean(suspendTarget)}
        title="Suspend Reported Listing"
        description="This will mark the report as resolved and suspend the associated property listing from public discovery."
        confirmLabel="Suspend Listing"
        loading={processing}
        onConfirm={confirmSuspend}
        onCancel={() => setSuspendTarget(null)}
      />
    </div>
  );
}
