'use client';

import { useCallback, useEffect, useState } from 'react';
import { History, RefreshCw } from 'lucide-react';
import { adminService } from '@/services/admin.service';
import { getErrorMessage } from '@/lib/api';
import { formatDateTime } from '@/lib/format';
import { AuditLogItem } from '@/types';
import { Badge } from '@/components/ui/Badge';
import {
  EmptyState,
  ErrorState,
  LoadingState,
  Pagination,
} from '@/components/ui/StateViews';

export default function AuditLogsPage() {
  const [logs, setLogs] = useState<AuditLogItem[]>([]);
  const [page, setPage] = useState(1);
  const [totalPages, setTotalPages] = useState(1);
  const [total, setTotal] = useState(0);
  const [entityFilter, setEntityFilter] = useState('');
  const [actionFilter, setActionFilter] = useState('');
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const load = useCallback(
    async (targetPage = page) => {
      setLoading(true);
      setError(null);
      try {
        const res = await adminService.getAuditLogs({
          page: targetPage,
          limit: 20,
          ...(entityFilter ? { targetEntity: entityFilter } : {}),
          ...(actionFilter.trim() ? { action: actionFilter.trim().toUpperCase() } : {}),
        });
        setLogs(res.logs ?? []);
        setPage(res.page ?? targetPage);
        setTotalPages(res.totalPages ?? 1);
        setTotal(res.total ?? 0);
      } catch (err) {
        setError(getErrorMessage(err, 'Failed to load audit logs.'));
      } finally {
        setLoading(false);
      }
    },
    [page, entityFilter, actionFilter],
  );

  useEffect(() => {
    const id = setTimeout(() => {
      void load(1);
    }, 0);
    return () => clearTimeout(id);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [entityFilter]);

  return (
    <div className="space-y-5">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h1 className="text-2xl font-bold tracking-tight text-ink">
            Audit Logs
          </h1>
          <p className="mt-1 text-sm text-ink-muted">
            Immutable record of administrative actions. Sensitive fields are automatically redacted.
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
          value={entityFilter}
          onChange={(e) => setEntityFilter(e.target.value)}
          className="rounded-xl border border-line bg-input text-ink px-3 py-2 text-sm "
        >
          <option value="">All Entities</option>
          <option value="Property">Property</option>
          <option value="User">User</option>
          <option value="AgentApplication">Agent Application</option>
          <option value="Report">Report</option>
          <option value="Location">Location</option>
          <option value="Amenity">Amenity</option>
          <option value="Notification">Notification</option>
        </select>
        <input
          type="text"
          value={actionFilter}
          onChange={(e) => setActionFilter(e.target.value)}
          placeholder="Exact action (e.g. PROPERTY_APPROVED)"
          className="w-full max-w-xs rounded-xl border border-line bg-input text-ink px-3.5 py-2 text-sm "
        />
        <button
          type="button"
          onClick={() => load(1)}
          className="rounded-xl bg-betora px-4 py-2 text-sm font-semibold text-primary-foreground transition-colors hover:bg-betora-hover"
        >
          Apply
        </button>
      </div>

      {error ? (
        <ErrorState message={error} onRetry={() => load(page)} />
      ) : (
        <div className="overflow-hidden rounded-2xl border border-line-subtle bg-card">
          {loading ? (
            <LoadingState label="Loading audit logs..." />
          ) : logs.length === 0 ? (
            <EmptyState
              title="No audit events yet"
              description="Administrative actions will be recorded here automatically."
            />
          ) : (
            <div className="overflow-x-auto">
              <table className="w-full text-left text-sm">
                <thead className="border-b border-line-subtle bg-surface text-xs font-semibold uppercase tracking-wider text-ink-muted">
                  <tr>
                    <th className="px-4 py-3">Action</th>
                    <th className="px-4 py-3">Entity</th>
                    <th className="px-4 py-3">Target ID</th>
                    <th className="px-4 py-3">Administrator</th>
                    <th className="px-4 py-3">Details</th>
                    <th className="px-4 py-3">Timestamp</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-line-subtle">
                  {logs.map((log, idx) => {
                    const id = log.id || log._id || `${log.action}-${idx}`;
                    const adminLabel =
                      typeof log.adminId === 'object' && log.adminId !== null
                        ? log.adminId.fullName || 'Admin'
                        : String(log.adminId || 'Admin');
                    const detailsObj = log.updatedValue || log.previousValue;
                    return (
                      <tr key={id} className="transition-colors hover:bg-hover/60">
                        <td className="px-4 py-3 whitespace-nowrap">
                          <Badge variant="info">
                            <span className="inline-flex items-center gap-1">
                              <History className="h-3 w-3" />
                              {log.action}
                            </span>
                          </Badge>
                        </td>
                        <td className="px-4 py-3 text-ink-secondary">
                          {log.targetEntity}
                        </td>
                        <td className="px-4 py-3 font-mono text-xs text-ink-muted">
                          {log.targetId}
                        </td>
                        <td className="px-4 py-3 font-medium text-ink">
                          {adminLabel}
                        </td>
                        <td className="max-w-xs truncate px-4 py-3 font-mono text-xs text-ink-muted">
                          {detailsObj ? JSON.stringify(detailsObj) : log.reason || '—'}
                        </td>
                        <td className="px-4 py-3 whitespace-nowrap text-ink-muted">
                          {formatDateTime(log.createdAt)}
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
