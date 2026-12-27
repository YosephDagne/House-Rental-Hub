'use client';

import { useCallback, useEffect, useState } from 'react';
import { Info, MapPin, RefreshCw } from 'lucide-react';
import { adminService } from '@/services/admin.service';
import { getErrorMessage } from '@/lib/api';
import { LocationItem } from '@/types';
import { EmptyState, ErrorState, LoadingState } from '@/components/ui/StateViews';

export default function LocationsPage() {
  const [regions, setRegions] = useState<LocationItem[]>([]);
  const [cities, setCities] = useState<LocationItem[]>([]);
  const [subCities, setSubCities] = useState<LocationItem[]>([]);
  const [selectedRegion, setSelectedRegion] = useState('');
  const [selectedCity, setSelectedCity] = useState('');
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const loadRegions = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const data = await adminService.getRegions();
      setRegions(data);
    } catch (err) {
      setError(getErrorMessage(err, 'Failed to load regions.'));
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    const id = setTimeout(() => {
      void loadRegions();
    }, 0);
    return () => clearTimeout(id);
  }, [loadRegions]);

  const selectRegion = async (name: string) => {
    setSelectedRegion(name);
    setSelectedCity('');
    setSubCities([]);
    try {
      const data = await adminService.getCities(name);
      setCities(data);
    } catch {
      setCities([]);
    }
  };

  const selectCity = async (name: string) => {
    setSelectedCity(name);
    try {
      const data = await adminService.getSubCities(name);
      setSubCities(data);
    } catch {
      setSubCities([]);
    }
  };

  const itemName = (item: LocationItem | string) =>
    typeof item === 'string' ? item : item.name;

  return (
    <div className="space-y-5">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h1 className="text-2xl font-bold tracking-tight text-slate-900 dark:text-white">
            Locations
          </h1>
          <p className="mt-1 text-sm text-slate-500 dark:text-zinc-400">
            Browse seeded Ethiopian regions, cities, and sub-cities.
          </p>
        </div>
        <button
          type="button"
          onClick={loadRegions}
          className="inline-flex items-center gap-2 rounded-xl border border-slate-300 bg-white px-3.5 py-2 text-sm font-medium text-slate-700 hover:bg-slate-50 dark:border-zinc-700 dark:bg-zinc-900 dark:text-zinc-200 dark:hover:bg-zinc-800"
        >
          <RefreshCw className="h-4 w-4" />
          Refresh
        </button>
      </div>

      <div className="flex items-start gap-2.5 rounded-xl border border-sky-200 bg-sky-50 px-4 py-3 text-xs text-sky-900 dark:border-sky-900/70 dark:bg-sky-950/30 dark:text-sky-200">
        <Info className="h-4 w-4 shrink-0 mt-0.5" />
        <span>
          Read-only view: the backend currently exposes GET endpoints for{' '}
          <code>/api/locations/*</code>. Admin create/update/delete endpoints are not yet implemented in the backend.
        </span>
      </div>

      {loading ? (
        <LoadingState label="Loading Ethiopian locations..." />
      ) : error ? (
        <ErrorState message={error} onRetry={loadRegions} />
      ) : (
        <div className="grid grid-cols-1 gap-5 md:grid-cols-3">
          {/* Regions */}
          <div className="rounded-2xl border border-slate-200 bg-white p-4 dark:border-zinc-800 dark:bg-[#141815]">
            <h2 className="mb-3 flex items-center gap-2 text-sm font-semibold text-slate-900 dark:text-white">
              <MapPin className="h-4 w-4 text-[#1a5638] dark:text-emerald-400" />
              Regions ({regions.length})
            </h2>
            {regions.length === 0 ? (
              <EmptyState title="No regions seeded" />
            ) : (
              <div className="max-h-96 space-y-1.5 overflow-y-auto">
                {regions.map((r, i) => {
                  const name = itemName(r);
                  const active = selectedRegion === name;
                  return (
                    <button
                      key={`${name}-${i}`}
                      type="button"
                      onClick={() => selectRegion(name)}
                      className={`w-full rounded-xl px-3 py-2 text-left text-sm font-medium ${
                        active
                          ? 'bg-[#1a5638] text-white'
                          : 'bg-slate-50 text-slate-700 hover:bg-slate-100 dark:bg-zinc-900 dark:text-zinc-300 dark:hover:bg-zinc-800'
                      }`}
                    >
                      {name}
                    </button>
                  );
                })}
              </div>
            )}
          </div>

          {/* Cities */}
          <div className="rounded-2xl border border-slate-200 bg-white p-4 dark:border-zinc-800 dark:bg-[#141815]">
            <h2 className="mb-3 text-sm font-semibold text-slate-900 dark:text-white">
              Cities {selectedRegion ? `in ${selectedRegion}` : ''}
            </h2>
            {!selectedRegion ? (
              <EmptyState title="Select a region" description="Choose a region to view its cities." />
            ) : cities.length === 0 ? (
              <EmptyState title="No cities found" />
            ) : (
              <div className="max-h-96 space-y-1.5 overflow-y-auto">
                {cities.map((c, i) => {
                  const name = itemName(c);
                  const active = selectedCity === name;
                  return (
                    <button
                      key={`${name}-${i}`}
                      type="button"
                      onClick={() => selectCity(name)}
                      className={`w-full rounded-xl px-3 py-2 text-left text-sm font-medium ${
                        active
                          ? 'bg-[#1a5638] text-white'
                          : 'bg-slate-50 text-slate-700 hover:bg-slate-100 dark:bg-zinc-900 dark:text-zinc-300 dark:hover:bg-zinc-800'
                      }`}
                    >
                      {name}
                    </button>
                  );
                })}
              </div>
            )}
          </div>

          {/* Sub-cities */}
          <div className="rounded-2xl border border-slate-200 bg-white p-4 dark:border-zinc-800 dark:bg-[#141815]">
            <h2 className="mb-3 text-sm font-semibold text-slate-900 dark:text-white">
              Sub-Cities {selectedCity ? `in ${selectedCity}` : ''}
            </h2>
            {!selectedCity ? (
              <EmptyState title="Select a city" description="Choose a city to view its sub-cities." />
            ) : subCities.length === 0 ? (
              <EmptyState title="No sub-cities found" />
            ) : (
              <div className="max-h-96 space-y-1.5 overflow-y-auto">
                {subCities.map((sc, i) => {
                  const name = itemName(sc);
                  return (
                    <div
                      key={`${name}-${i}`}
                      className="rounded-xl bg-slate-50 px-3 py-2 text-sm text-slate-700 dark:bg-zinc-900 dark:text-zinc-300"
                    >
                      {name}
                    </div>
                  );
                })}
              </div>
            )}
          </div>
        </div>
      )}
    </div>
  );
}
