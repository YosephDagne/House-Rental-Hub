'use client';

import { useCallback, useEffect, useState } from 'react';
import { RefreshCw } from 'lucide-react';
import { adminService } from '@/services/admin.service';
import { getErrorMessage } from '@/lib/api';
import { AgentItem } from '@/types';
import { Badge } from '@/components/ui/Badge';
import {
  EmptyState,
  ErrorState,
  LoadingState,
  Pagination,
} from '@/components/ui/StateViews';

export default function AgentsPage() {
  const [agents, setAgents] = useState<AgentItem[]>([]);
  const [page, setPage] = useState(1);
  const [totalPages, setTotalPages] = useState(1);
  const [total, setTotal] = useState(0);
  const [search, setSearch] = useState('');
  const [verifiedOnly, setVerifiedOnly] = useState(false);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const load = useCallback(
    async (targetPage = page) => {
      setLoading(true);
      setError(null);
      try {
        const res = await adminService.getAgents({
          page: targetPage,
          limit: 15,
          ...(search.trim() ? { search: search.trim() } : {}),
          ...(verifiedOnly ? { verifiedOnly: true } : {}),
        });
        setAgents(res.agents ?? []);
        setPage(res.page ?? targetPage);
        setTotalPages(res.totalPages ?? 1);
        setTotal(res.total ?? 0);
      } catch (err) {
        setError(getErrorMessage(err, 'Failed to load agents.'));
      } finally {
        setLoading(false);
      }
    },
    [page, search, verifiedOnly],
  );

  useEffect(() => {
    const id = setTimeout(() => {
      void load(1);
    }, 0);
    return () => clearTimeout(id);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [verifiedOnly]);

  return (
    <div className="space-y-5">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h1 className="text-2xl font-bold tracking-tight text-ink">
            Agents &amp; Landlords
          </h1>
          <p className="mt-1 text-sm text-ink-muted">
            Directory powered by <code>/api/agents</code> with live listing counts and views.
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
        <input
          type="text"
          value={search}
          onChange={(e) => setSearch(e.target.value)}
          placeholder="Search agent, agency, or city..."
          className="w-full max-w-xs rounded-xl border border-line bg-input text-ink px-3.5 py-2 text-sm "
        />
        <label className="inline-flex items-center gap-2 text-sm text-ink-secondary">
          <input
            type="checkbox"
            checked={verifiedOnly}
            onChange={(e) => setVerifiedOnly(e.target.checked)}
            className="h-4 w-4 accent-betora"
          />
          Verified only
        </label>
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
            <LoadingState label="Loading agents..." />
          ) : agents.length === 0 ? (
            <EmptyState title="No agents found" />
          ) : (
            <div className="overflow-x-auto">
              <table className="w-full text-left text-sm">
                <thead className="border-b border-line-subtle bg-surface text-xs font-semibold uppercase tracking-wider text-ink-muted">
                  <tr>
                    <th className="px-4 py-3">Agent</th>
                    <th className="px-4 py-3">Agency</th>
                    <th className="px-4 py-3">Role</th>
                    <th className="px-4 py-3">City</th>
                    <th className="px-4 py-3">Verified</th>
                    <th className="px-4 py-3">Listings</th>
                    <th className="px-4 py-3">Views</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-line-subtle">
                  {agents.map((a) => (
                    <tr key={a.id} className="transition-colors hover:bg-hover/60">
                      <td className="px-4 py-3">
                        <div className="font-semibold text-ink">
                          {a.fullName}
                        </div>
                        <div className="text-xs text-ink-muted">
                          {a.phone}
                        </div>
                      </td>
                      <td className="px-4 py-3 text-ink-secondary">
                        {a.agencyName || '—'}
                      </td>
                      <td className="px-4 py-3">
                        <Badge variant="neutral">{a.role}</Badge>
                      </td>
                      <td className="px-4 py-3 text-ink-secondary">
                        {a.city || '—'}
                      </td>
                      <td className="px-4 py-3">
                        <Badge variant={a.isIdentityVerified ? 'success' : 'neutral'}>
                          {a.isIdentityVerified ? 'Verified' : 'Standard'}
                        </Badge>
                      </td>
                      <td className="px-4 py-3 font-semibold text-ink">
                        {a.activeListings}
                      </td>
                      <td className="px-4 py-3 text-ink-secondary">
                        {a.totalViews.toLocaleString()}
                      </td>
                    </tr>
                  ))}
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
