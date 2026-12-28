'use client';

import { useCallback, useEffect, useState } from 'react';
import { Check, FileText, RefreshCw, X } from 'lucide-react';
import { adminService } from '@/services/admin.service';
import { getErrorMessage } from '@/lib/api';
import { formatDate } from '@/lib/format';
import { AgentApplication } from '@/types';
import { Badge, statusBadgeVariant } from '@/components/ui/Badge';
import {
  EmptyState,
  ErrorState,
  LoadingState,
  Pagination,
} from '@/components/ui/StateViews';
import { useToast } from '@/components/ui/Toast';

export default function AgentApplicationsPage() {
  const { showToast } = useToast();
  const [apps, setApps] = useState<AgentApplication[]>([]);
  const [page, setPage] = useState(1);
  const [totalPages, setTotalPages] = useState(1);
  const [total, setTotal] = useState(0);
  const [statusFilter, setStatusFilter] = useState('');
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const load = useCallback(
    async (targetPage = page) => {
      setLoading(true);
      setError(null);
      try {
        const res = await adminService.getAgentApplications({
          page: targetPage,
          limit: 15,
          ...(statusFilter ? { status: statusFilter } : {}),
        });
        setApps(res.applications ?? []);
        setPage(res.page ?? targetPage);
        setTotalPages(res.totalPages ?? 1);
        setTotal(res.total ?? 0);
      } catch (err) {
        setError(getErrorMessage(err, 'Failed to load agent applications.'));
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

  const handleReview = async (
    applicationId: string,
    action: 'APPROVE' | 'REJECT',
  ) => {
    try {
      await adminService.reviewAgentApplication(applicationId, action);
      showToast(
        action === 'APPROVE'
          ? 'Application approved and user upgraded to AGENT.'
          : 'Application rejected.',
      );
      await load(page);
    } catch (err) {
      showToast(getErrorMessage(err), 'error');
    }
  };

  const handleViewDoc = async (
    applicationId: string,
    kind: 'identity' | 'license',
  ) => {
    try {
      const access = await adminService.openAgentDocument(applicationId, kind);
      window.open(access.url, '_blank', 'noopener,noreferrer');
      if (access.mode === 'blob') {
        setTimeout(() => URL.revokeObjectURL(access.url), 60000);
      }
    } catch (err) {
      showToast(getErrorMessage(err, 'Could not open private document.'), 'error');
    }
  };

  return (
    <div className="space-y-5">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h1 className="text-2xl font-bold tracking-tight text-ink">
            Agent Applications
          </h1>
          <p className="mt-1 text-sm text-ink-muted">
            Securely inspect private identity documents and approve or decline agent requests.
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
          <option value="PENDING">Pending</option>
          <option value="APPROVED">Approved</option>
          <option value="REJECTED">Rejected</option>
        </select>
      </div>

      {error ? (
        <ErrorState message={error} onRetry={() => load(page)} />
      ) : (
        <div className="overflow-hidden rounded-2xl border border-line-subtle bg-card">
          {loading ? (
            <LoadingState label="Loading agent applications..." />
          ) : apps.length === 0 ? (
            <EmptyState title="No agent applications found" />
          ) : (
            <div className="overflow-x-auto">
              <table className="w-full text-left text-sm">
                <thead className="border-b border-line-subtle bg-surface text-xs font-semibold uppercase tracking-wider text-ink-muted">
                  <tr>
                    <th className="px-4 py-3">Applicant</th>
                    <th className="px-4 py-3">Agency</th>
                    <th className="px-4 py-3">License No.</th>
                    <th className="px-4 py-3">City</th>
                    <th className="px-4 py-3">Documents</th>
                    <th className="px-4 py-3">Status</th>
                    <th className="px-4 py-3">Submitted</th>
                    <th className="px-4 py-3 text-right">Actions</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-line-subtle">
                  {apps.map((app) => {
                    const id = app.id || app._id || '';
                    return (
                      <tr key={id} className="transition-colors hover:bg-hover/60">
                        <td className="px-4 py-3">
                          <div className="font-semibold text-ink">
                            {app.fullName}
                          </div>
                          <div className="text-xs text-ink-muted">
                            {app.phone}
                          </div>
                        </td>
                        <td className="px-4 py-3 text-ink-secondary">
                          {app.agencyName}
                        </td>
                        <td className="px-4 py-3 text-ink-secondary">
                          {app.licenseNumber}
                        </td>
                        <td className="px-4 py-3 text-ink-secondary">
                          {app.city}
                        </td>
                        <td className="px-4 py-3">
                          <div className="flex flex-wrap gap-1.5">
                            {app.hasIdentityDocument && (
                              <button
                                type="button"
                                onClick={() => handleViewDoc(id, 'identity')}
                                className="inline-flex items-center gap-1 rounded-lg border border-line bg-card px-2.5 py-1 text-xs font-medium text-accent-text transition-colors hover:bg-hover"
                              >
                                <FileText className="h-3.5 w-3.5" />
                                ID Doc
                              </button>
                            )}
                            {app.hasLicenseDocument && (
                              <button
                                type="button"
                                onClick={() => handleViewDoc(id, 'license')}
                                className="inline-flex items-center gap-1 rounded-lg border border-line bg-card px-2.5 py-1 text-xs font-medium text-ink-secondary transition-colors hover:bg-hover hover:text-ink"
                              >
                                <FileText className="h-3.5 w-3.5" />
                                License
                              </button>
                            )}
                            {!app.hasIdentityDocument && !app.hasLicenseDocument && (
                              <span className="text-xs text-ink-muted">None</span>
                            )}
                          </div>
                        </td>
                        <td className="px-4 py-3">
                          <Badge variant={statusBadgeVariant(app.status)}>
                            {app.status}
                          </Badge>
                        </td>
                        <td className="px-4 py-3 whitespace-nowrap text-ink-muted">
                          {formatDate(app.createdAt)}
                        </td>
                        <td className="px-4 py-3">
                          <div className="flex items-center justify-end gap-1.5">
                            <button
                              type="button"
                              onClick={() => handleReview(id, 'APPROVE')}
                              className="inline-flex items-center gap-1 rounded-lg bg-betora px-2.5 py-1.5 text-xs font-semibold text-primary-foreground transition-colors hover:bg-betora-hover"
                            >
                              <Check className="h-3.5 w-3.5" />
                              Approve
                            </button>
                            <button
                              type="button"
                              onClick={() => handleReview(id, 'REJECT')}
                              className="inline-flex items-center gap-1 rounded-lg border border-destructive-border bg-destructive-soft px-2.5 py-1.5 text-xs font-semibold text-destructive-text transition-colors hover:opacity-90"
                            >
                              <X className="h-3.5 w-3.5" />
                              Reject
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
    </div>
  );
}
