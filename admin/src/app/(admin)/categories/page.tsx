'use client';

import { useEffect, useState } from 'react';
import { Info, Tags } from 'lucide-react';
import { adminService } from '@/services/admin.service';
import { getErrorMessage } from '@/lib/api';
import { DashboardStats } from '@/types';
import { ErrorState, LoadingState } from '@/components/ui/StateViews';

const SYSTEM_CATEGORIES = [
  'APARTMENT',
  'HOUSE',
  'VILLA',
  'CONDOMINIUM',
  'STUDIO',
  'ROOM',
  'COMMERCIAL',
  'OFFICE',
  'SHOP',
  'LAND',
];

export default function CategoriesPage() {
  const [stats, setStats] = useState<DashboardStats | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    const load = async () => {
      try {
        setStats(await adminService.getDashboard());
      } catch (err) {
        setError(getErrorMessage(err, 'Failed to load category counts.'));
      } finally {
        setLoading(false);
      }
    };
    void load();
  }, []);

  if (loading) return <LoadingState label="Loading property categories..." />;
  if (error) return <ErrorState message={error} />;

  const countMap = new Map<string, number>();
  for (const item of stats?.properties.byType ?? []) {
    countMap.set(item._id, item.count);
  }

  return (
    <div className="space-y-5">
      <div>
        <h1 className="text-2xl font-bold tracking-tight text-slate-900 dark:text-white">
          Property Categories
        </h1>
        <p className="mt-1 text-sm text-slate-500 dark:text-zinc-400">
          Schema-defined property categories with live active listing counts.
        </p>
      </div>

      <div className="flex items-start gap-2.5 rounded-xl border border-sky-200 bg-sky-50 px-4 py-3 text-xs text-sky-900 dark:border-sky-900/70 dark:bg-sky-950/30 dark:text-sky-200">
        <Info className="h-4 w-4 shrink-0 mt-0.5" />
        <span>
          Read-only view: property types are currently defined as a schema enum in{' '}
          <code>backend/src/models/property.model.ts</code>. Category CRUD endpoints are not yet implemented in the backend.
        </span>
      </div>

      <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-3">
        {SYSTEM_CATEGORIES.map((category) => (
          <div
            key={category}
            className="flex items-center justify-between rounded-2xl border border-slate-200 bg-white p-5 dark:border-zinc-800 dark:bg-[#141815]"
          >
            <div className="flex items-center gap-3">
              <div className="flex h-10 w-10 items-center justify-center rounded-xl bg-[#1a5638]/10 text-[#1a5638] dark:bg-emerald-950 dark:text-emerald-400">
                <Tags className="h-5 w-5" />
              </div>
              <div>
                <div className="text-sm font-semibold text-slate-900 dark:text-white">
                  {category}
                </div>
                <div className="text-xs text-slate-500 dark:text-zinc-400">
                  Active listings
                </div>
              </div>
            </div>
            <span className="text-2xl font-bold text-slate-900 dark:text-white">
              {(countMap.get(category) ?? 0).toLocaleString()}
            </span>
          </div>
        ))}
      </div>
    </div>
  );
}
