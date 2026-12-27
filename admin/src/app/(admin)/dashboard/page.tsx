'use client';

import { useCallback, useEffect, useState } from 'react';
import {
  Building2,
  CheckCircle2,
  Clock,
  Flag,
  MessageSquare,
  RefreshCw,
  Users,
} from 'lucide-react';
import { adminService } from '@/services/admin.service';
import { getErrorMessage } from '@/lib/api';
import { DashboardStats } from '@/types';
import { ErrorState, LoadingState } from '@/components/ui/StateViews';

export default function DashboardPage() {
  const [stats, setStats] = useState<DashboardStats | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const load = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const data = await adminService.getDashboard();
      setStats(data);
    } catch (err) {
      setError(getErrorMessage(err, 'Failed to load dashboard statistics.'));
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    const id = setTimeout(() => {
      void load();
    }, 0);
    return () => clearTimeout(id);
  }, [load]);

  if (loading && !stats) return <LoadingState label="Loading marketplace statistics..." />;
  if (error && !stats) return <ErrorState message={error} onRetry={load} />;
  if (!stats) return null;

  const cards = [
    { label: 'Active Users', value: stats.users.total, icon: Users },
    { label: 'Total Properties', value: stats.properties.total, icon: Building2 },
    { label: 'Active Listings', value: stats.properties.active, icon: CheckCircle2 },
    { label: 'Pending Review', value: stats.properties.pendingReview, icon: Clock },
    { label: 'Rejected Listings', value: stats.properties.rejected ?? 0, icon: Flag },
    { label: 'Pending Agent Apps', value: stats.agentApplications?.pending ?? 0, icon: Users },
    { label: 'Active Rental Requests', value: stats.rentalRequests?.active ?? 0, icon: MessageSquare },
    { label: 'Total Inquiries', value: stats.inquiries.total, icon: MessageSquare },
    { label: 'Pending Reports', value: stats.reports.pending, icon: Flag },
  ];

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h1 className="text-2xl font-bold tracking-tight text-slate-900 dark:text-white">
            Dashboard Overview
          </h1>
          <p className="mt-1 text-sm text-slate-500 dark:text-zinc-400">
            Real-time marketplace metrics from MongoDB
          </p>
        </div>
        <button
          type="button"
          onClick={load}
          className="inline-flex items-center gap-2 rounded-xl border border-slate-300 bg-white px-3.5 py-2 text-sm font-medium text-slate-700 hover:bg-slate-50 dark:border-zinc-700 dark:bg-zinc-900 dark:text-zinc-200 dark:hover:bg-zinc-800"
        >
          <RefreshCw className="h-4 w-4" />
          Refresh
        </button>
      </div>

      {/* KPI Grid */}
      <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 xl:grid-cols-3">
        {cards.map(({ label, value, icon: Icon }) => (
          <div
            key={label}
            className="flex items-center justify-between rounded-2xl border border-slate-200 bg-white p-5 dark:border-zinc-800 dark:bg-[#141815]"
          >
            <div>
              <p className="text-sm font-medium text-slate-500 dark:text-zinc-400">
                {label}
              </p>
              <p className="mt-1.5 text-3xl font-bold text-slate-900 dark:text-white">
                {value.toLocaleString()}
              </p>
            </div>
            <div className="flex h-12 w-12 items-center justify-center rounded-2xl bg-[#1a5638]/10 text-[#1a5638] dark:bg-emerald-950 dark:text-emerald-400">
              <Icon className="h-6 w-6" />
            </div>
          </div>
        ))}
      </div>

      {/* Breakdowns */}
      <div className="grid grid-cols-1 gap-5 lg:grid-cols-2">
        <div className="rounded-2xl border border-slate-200 bg-white p-5 dark:border-zinc-800 dark:bg-[#141815]">
          <h2 className="mb-4 text-base font-semibold text-slate-900 dark:text-white">
            Users by Role
          </h2>
          <div className="divide-y divide-slate-100 dark:divide-zinc-800">
            {Object.entries(stats.users.byRole).length > 0 ? (
              Object.entries(stats.users.byRole).map(([role, count]) => (
                <div
                  key={role}
                  className="flex items-center justify-between py-2.5 text-sm"
                >
                  <span className="font-medium text-slate-700 dark:text-zinc-300">
                    {role}
                  </span>
                  <span className="font-bold text-slate-900 dark:text-white">
                    {count.toLocaleString()}
                  </span>
                </div>
              ))
            ) : (
              <p className="py-4 text-sm text-slate-500 dark:text-zinc-400">
                No user role data available.
              </p>
            )}
          </div>
        </div>

        <div className="rounded-2xl border border-slate-200 bg-white p-5 dark:border-zinc-800 dark:bg-[#141815]">
          <h2 className="mb-4 text-base font-semibold text-slate-900 dark:text-white">
            Top Cities (Active Listings)
          </h2>
          <div className="divide-y divide-slate-100 dark:divide-zinc-800">
            {stats.properties.topCities.length > 0 ? (
              stats.properties.topCities.map((city) => (
                <div
                  key={city._id || 'unknown'}
                  className="flex items-center justify-between py-2.5 text-sm"
                >
                  <span className="font-medium text-slate-700 dark:text-zinc-300">
                    {city._id || 'Unspecified'}
                  </span>
                  <span className="font-bold text-slate-900 dark:text-white">
                    {city.count.toLocaleString()}
                  </span>
                </div>
              ))
            ) : (
              <p className="py-4 text-sm text-slate-500 dark:text-zinc-400">
                No active city data available.
              </p>
            )}
          </div>
        </div>
      </div>

      <div className="rounded-2xl border border-slate-200 bg-white p-5 dark:border-zinc-800 dark:bg-[#141815]">
        <h2 className="mb-4 text-base font-semibold text-slate-900 dark:text-white">
          Active Listings by Property Type
        </h2>
        <div className="grid grid-cols-2 gap-3 sm:grid-cols-4">
          {stats.properties.byType.length > 0 ? (
            stats.properties.byType.map((item) => (
              <div
                key={item._id}
                className="rounded-xl border border-slate-200 bg-slate-50 p-3.5 dark:border-zinc-800 dark:bg-zinc-900"
              >
                <div className="text-xs font-medium text-slate-500 dark:text-zinc-400">
                  {item._id}
                </div>
                <div className="mt-1 text-xl font-bold text-slate-900 dark:text-white">
                  {item.count.toLocaleString()}
                </div>
              </div>
            ))
          ) : (
            <p className="text-sm text-slate-500 dark:text-zinc-400">
              No active listings yet.
            </p>
          )}
        </div>
      </div>
    </div>
  );
}
