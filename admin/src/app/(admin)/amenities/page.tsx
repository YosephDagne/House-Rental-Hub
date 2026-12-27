'use client';

import { useCallback, useEffect, useState } from 'react';
import { Info, RefreshCw, Sparkles } from 'lucide-react';
import { adminService } from '@/services/admin.service';
import { getErrorMessage } from '@/lib/api';
import { AmenityItem } from '@/types';
import { EmptyState, ErrorState, LoadingState } from '@/components/ui/StateViews';

export default function AmenitiesPage() {
  const [amenities, setAmenities] = useState<AmenityItem[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const load = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      setAmenities(await adminService.getAmenities());
    } catch (err) {
      setError(getErrorMessage(err, 'Failed to load amenities.'));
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

  return (
    <div className="space-y-5">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h1 className="text-2xl font-bold tracking-tight text-slate-900 dark:text-white">
            Amenities
          </h1>
          <p className="mt-1 text-sm text-slate-500 dark:text-zinc-400">
            Seeded property amenities loaded from <code>/api/locations/amenities</code>.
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

      <div className="flex items-start gap-2.5 rounded-xl border border-sky-200 bg-sky-50 px-4 py-3 text-xs text-sky-900 dark:border-sky-900/70 dark:bg-sky-950/30 dark:text-sky-200">
        <Info className="h-4 w-4 shrink-0 mt-0.5" />
        <span>
          Read-only view: the backend currently exposes GET{' '}
          <code>/api/locations/amenities</code>. Admin CRUD endpoints for amenities are not yet implemented.
        </span>
      </div>

      {loading ? (
        <LoadingState label="Loading amenities..." />
      ) : error ? (
        <ErrorState message={error} onRetry={load} />
      ) : amenities.length === 0 ? (
        <EmptyState title="No amenities found" />
      ) : (
        <div className="grid grid-cols-1 gap-3 sm:grid-cols-2 md:grid-cols-3 lg:grid-cols-4">
          {amenities.map((amenity, idx) => (
            <div
              key={amenity.id || amenity._id || `${amenity.name}-${idx}`}
              className="flex items-center gap-3 rounded-xl border border-slate-200 bg-white px-4 py-3 dark:border-zinc-800 dark:bg-[#141815]"
            >
              <Sparkles className="h-4 w-4 shrink-0 text-[#1a5638] dark:text-emerald-400" />
              <div className="min-w-0">
                <div className="truncate text-sm font-medium text-slate-900 dark:text-white">
                  {amenity.name}
                </div>
                {amenity.category && (
                  <div className="text-xs capitalize text-slate-500 dark:text-zinc-400">
                    {amenity.category}
                  </div>
                )}
              </div>
            </div>
          ))}
        </div>
      )}
    </div>
  );
}
