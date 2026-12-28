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
          <h1 className="text-2xl font-bold tracking-tight text-ink">
            Reports &amp; Complaints
          </h1>
          <p className="mt-1 text-sm text-ink-muted">
            Review reported listings, resolve issues, or suspend offending properties.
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
          <option value="">All Reports</option>
          <option value="PENDING">Pending</option>
          <option value="RESOLVED">Resolved</option>
          <option value="DISMISSED">Dismissed</option>
        </select>
      </div>

      {error ? (
        <ErrorState message={error} onRetry={() => load(page)} />
      ) : (
        <div className="overflow-hidden rounded-2xl border border-line-subtle bg-card">
          {loading ? (
            <LoadingState label="Loading reports..." />
          ) : reports.length === 0 ? (
            <EmptyState title="No reports found" />
          ) : (
            <div className="overflow-x-auto">
              <table className="w-full text-left text-sm">
                <thead className="border-b border-line-subtle bg-surface text-xs font-semibold uppercase tracking-wider text-ink-muted">
                  <tr>
                    <th className="px-4 py-3">Property</th>
                    <th className="px-4 py-3">Reason</th>
                    <th className="px-4 py-3">Details</th>
                    <th className="px-4 py-3">Status</th>
                    <th className="px-4 py-3">Reported</th>
                    <th className="px-4 py-3 text-right">Actions</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-line-subtle">
                  {reports.map((r) => {
                    const id = r.id || r._id || '';
                    const propertyLabel =
                      typeof r.property === 'object' && r.property !== null
                        ? r.property.title
                        : String(r.property ?? 'Property');
                    return (
                      <tr key={id} className="transition-colors hover:bg-hover/60">
                        <td className="px-4 py-3 font-semibold text-ink">
                          {propertyLabel}
                        </td>
                        <td className="px-4 py-3 text-ink-secondary">
                          {r.reason}
                        </td>
                        <td className="max-w-xs truncate px-4 py-3 text-ink-muted">
                          {r.description || '—'}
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
                            <button
                              type="button"
                              onClick={() => handleAction(r, 'RESOLVED', false)}
                              className="inline-flex items-center gap-1 rounded-lg bg-betora px-2.5 py-1.5 text-xs font-semibold text-primary-foreground transition-colors hover:bg-betora-hover"
                            >
                              <Check className="h-3.5 w-3.5" />
                              Resolve
                            </button>
                            <button
                              type="button"
                              onClick={() => setSuspendTarget(r)}
                              className="inline-flex items-center gap-1 rounded-lg border border-destructive-border bg-destructive-soft px-2.5 py-1.5 text-xs font-semibold text-destructive-text transition-colors hover:opacity-90"
                            >
                              <Ban className="h-3.5 w-3.5" />
                              Suspend
                            </button>
                            <button
                              type="button"
                              onClick={() => handleAction(r, 'DISMISSED', false)}
                              className="inline-flex items-center gap-1 rounded-lg border border-line bg-card px-2.5 py-1.5 text-xs font-medium text-ink-secondary transition-colors hover:bg-hover hover:text-ink"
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
