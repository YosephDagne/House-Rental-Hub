'use client';

import { useCallback, useEffect, useState } from 'react';
import { Pencil, Plus, RefreshCw, Trash2, X } from 'lucide-react';
import { adminService } from '@/services/admin.service';
import { getErrorMessage } from '@/lib/api';
import { LocationItem } from '@/types';
import { Badge } from '@/components/ui/Badge';
import { ConfirmDialog } from '@/components/ui/ConfirmDialog';
import { EmptyState, ErrorState, LoadingState } from '@/components/ui/StateViews';
import { useToast } from '@/components/ui/Toast';

type LocType = 'REGION' | 'CITY' | 'SUB_CITY' | 'WOREDA' | 'NEIGHBORHOOD';

export default function LocationsPage() {
  const { showToast } = useToast();
  const [locations, setLocations] = useState<LocationItem[]>([]);
  const [typeFilter, setTypeFilter] = useState('');
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  // Create / Edit modal state
  const [modalOpen, setModalOpen] = useState(false);
  const [editing, setEditing] = useState<LocationItem | null>(null);
  const [formType, setFormType] = useState<LocType>('CITY');
  const [formName, setFormName] = useState('');
  const [formNameAm, setFormNameAm] = useState('');
  const [formRegion, setFormRegion] = useState('');
  const [formCity, setFormCity] = useState('');
  const [saving, setSaving] = useState(false);

  const [deleteTarget, setDeleteTarget] = useState<LocationItem | null>(null);
  const [deleting, setDeleting] = useState(false);

  const load = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const data = await adminService.getAdminLocations(
        typeFilter ? { type: typeFilter } : undefined,
      );
      setLocations(data);
    } catch (err) {
      setError(getErrorMessage(err, 'Failed to load locations.'));
    } finally {
      setLoading(false);
    }
  }, [typeFilter]);

  useEffect(() => {
    const id = setTimeout(() => {
      void load();
    }, 0);
    return () => clearTimeout(id);
  }, [load]);

  const openCreate = () => {
    setEditing(null);
    setFormType('CITY');
    setFormName('');
    setFormNameAm('');
    setFormRegion('');
    setFormCity('');
    setModalOpen(true);
  };

  const openEdit = (loc: LocationItem) => {
    setEditing(loc);
    setFormType((loc.type as LocType) || 'CITY');
    setFormName(loc.name);
    setFormNameAm(loc.nameAmharic || '');
    setFormRegion(loc.region || '');
    setFormCity(loc.city || '');
    setModalOpen(true);
  };

  const handleSave = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!formName.trim()) {
      showToast('Location name is required.', 'error');
      return;
    }
    setSaving(true);
    try {
      if (editing) {
        await adminService.updateLocation(editing.id || editing._id || '', {
          name: formName.trim(),
          nameAmharic: formNameAm.trim(),
        });
        showToast('Location updated.');
      } else {
        await adminService.createLocation({
          type: formType,
          name: formName.trim(),
          nameAmharic: formNameAm.trim(),
          region: formRegion.trim(),
          city: formCity.trim(),
        });
        showToast('Location created.');
      }
      setModalOpen(false);
      await load();
    } catch (err) {
      showToast(getErrorMessage(err), 'error');
    } finally {
      setSaving(false);
    }
  };

  const handleConfirmDelete = async () => {
    if (!deleteTarget) return;
    setDeleting(true);
    try {
      await adminService.deleteLocation(deleteTarget.id || deleteTarget._id || '');
      showToast('Location deleted.');
      setDeleteTarget(null);
      await load();
    } catch (err) {
      showToast(getErrorMessage(err), 'error');
    } finally {
      setDeleting(false);
    }
  };

  return (
    <div className="space-y-5">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h1 className="text-2xl font-bold tracking-tight text-slate-900 dark:text-white">
            Locations
          </h1>
          <p className="mt-1 text-sm text-slate-500 dark:text-zinc-400">
            Manage Ethiopian regions, cities, sub-cities, woredas, and neighborhoods.
          </p>
        </div>
        <div className="flex items-center gap-2">
          <button
            type="button"
            onClick={openCreate}
            className="inline-flex items-center gap-2 rounded-xl bg-[#1a5638] px-3.5 py-2 text-sm font-semibold text-white hover:bg-[#14432c]"
          >
            <Plus className="h-4 w-4" />
            Add Location
          </button>
          <button
            type="button"
            onClick={load}
            className="inline-flex items-center gap-2 rounded-xl border border-slate-300 bg-white px-3.5 py-2 text-sm font-medium text-slate-700 hover:bg-slate-50 dark:border-zinc-700 dark:bg-zinc-900 dark:text-zinc-200 dark:hover:bg-zinc-800"
          >
            <RefreshCw className="h-4 w-4" />
            Refresh
          </button>
        </div>
      </div>

      <div className="flex flex-wrap items-center gap-3 rounded-2xl border border-slate-200 bg-white p-4 dark:border-zinc-800 dark:bg-[#141815]">
        <select
          value={typeFilter}
          onChange={(e) => setTypeFilter(e.target.value)}
          className="rounded-xl border border-slate-300 bg-white px-3 py-2 text-sm dark:border-zinc-700 dark:bg-zinc-900 dark:text-white"
        >
          <option value="">All Levels</option>
          <option value="REGION">Region</option>
          <option value="CITY">City</option>
          <option value="SUB_CITY">Sub-City</option>
          <option value="WOREDA">Woreda</option>
          <option value="NEIGHBORHOOD">Neighborhood</option>
        </select>
        <span className="text-xs text-slate-500 dark:text-zinc-400">
          {locations.length} record(s)
        </span>
      </div>

      {error ? (
        <ErrorState message={error} onRetry={load} />
      ) : (
        <div className="overflow-hidden rounded-2xl border border-slate-200 bg-white dark:border-zinc-800 dark:bg-[#141815]">
          {loading ? (
            <LoadingState label="Loading locations..." />
          ) : locations.length === 0 ? (
            <EmptyState title="No locations found" />
          ) : (
            <div className="overflow-x-auto">
              <table className="w-full text-left text-sm">
                <thead className="border-b border-slate-200 bg-slate-50 text-xs font-semibold uppercase tracking-wider text-slate-500 dark:border-zinc-800 dark:bg-zinc-900/70 dark:text-zinc-400">
                  <tr>
                    <th className="px-4 py-3">Name</th>
                    <th className="px-4 py-3">Amharic</th>
                    <th className="px-4 py-3">Level</th>
                    <th className="px-4 py-3">Region</th>
                    <th className="px-4 py-3">City</th>
                    <th className="px-4 py-3 text-right">Actions</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-slate-100 dark:divide-zinc-800">
                  {locations.map((loc) => {
                    const id = loc.id || loc._id || loc.name;
                    return (
                      <tr key={id} className="hover:bg-slate-50/70 dark:hover:bg-zinc-900/40">
                        <td className="px-4 py-3 font-semibold text-slate-900 dark:text-white">
                          {loc.name}
                        </td>
                        <td className="px-4 py-3 text-slate-600 dark:text-zinc-400">
                          {loc.nameAmharic || '—'}
                        </td>
                        <td className="px-4 py-3">
                          <Badge variant="neutral">{loc.type || 'LOCATION'}</Badge>
                        </td>
                        <td className="px-4 py-3 text-slate-700 dark:text-zinc-300">
                          {loc.region || '—'}
                        </td>
                        <td className="px-4 py-3 text-slate-700 dark:text-zinc-300">
                          {loc.city || '—'}
                        </td>
                        <td className="px-4 py-3">
                          <div className="flex items-center justify-end gap-1.5">
                            <button
                              type="button"
                              onClick={() => openEdit(loc)}
                              className="rounded-lg border border-slate-300 p-1.5 text-slate-600 hover:bg-slate-100 dark:border-zinc-700 dark:text-zinc-300 dark:hover:bg-zinc-800"
                              title="Edit"
                            >
                              <Pencil className="h-4 w-4" />
                            </button>
                            <button
                              type="button"
                              onClick={() => setDeleteTarget(loc)}
                              className="rounded-lg border border-red-300 bg-red-50 p-1.5 text-red-700 hover:bg-red-100 dark:border-red-900 dark:bg-red-950/50 dark:text-red-300"
                              title="Delete"
                            >
                              <Trash2 className="h-4 w-4" />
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
        </div>
      )}

      {modalOpen && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4">
          <div className="w-full max-w-md rounded-2xl border border-slate-200 bg-white p-6 shadow-xl dark:border-zinc-800 dark:bg-[#141815]">
            <div className="mb-4 flex items-center justify-between">
              <h2 className="text-lg font-bold text-slate-900 dark:text-white">
                {editing ? 'Edit Location' : 'Add Location'}
              </h2>
              <button
                type="button"
                onClick={() => setModalOpen(false)}
                className="rounded-lg p-1 text-slate-500 hover:bg-slate-100 dark:hover:bg-zinc-800"
              >
                <X className="h-5 w-5" />
              </button>
            </div>
            <form onSubmit={handleSave} className="space-y-3.5">
              {!editing && (
                <div>
                  <label className="mb-1 block text-xs font-medium text-slate-600 dark:text-zinc-400">
                    Level
                  </label>
                  <select
                    value={formType}
                    onChange={(e) => setFormType(e.target.value as LocType)}
                    className="w-full rounded-xl border border-slate-300 bg-white px-3 py-2 text-sm dark:border-zinc-700 dark:bg-zinc-900 dark:text-white"
                  >
                    <option value="REGION">Region</option>
                    <option value="CITY">City</option>
                    <option value="SUB_CITY">Sub-City</option>
                    <option value="WOREDA">Woreda</option>
                    <option value="NEIGHBORHOOD">Neighborhood</option>
                  </select>
                </div>
              )}
              <div>
                <label className="mb-1 block text-xs font-medium text-slate-600 dark:text-zinc-400">
                  Name (English) *
                </label>
                <input
                  type="text"
                  required
                  value={formName}
                  onChange={(e) => setFormName(e.target.value)}
                  className="w-full rounded-xl border border-slate-300 bg-white px-3 py-2 text-sm dark:border-zinc-700 dark:bg-zinc-900 dark:text-white"
                />
              </div>
              <div>
                <label className="mb-1 block text-xs font-medium text-slate-600 dark:text-zinc-400">
                  Name (Amharic)
                </label>
                <input
                  type="text"
                  value={formNameAm}
                  onChange={(e) => setFormNameAm(e.target.value)}
                  className="w-full rounded-xl border border-slate-300 bg-white px-3 py-2 text-sm dark:border-zinc-700 dark:bg-zinc-900 dark:text-white"
                />
              </div>
              {!editing && (
                <>
                  <div>
                    <label className="mb-1 block text-xs font-medium text-slate-600 dark:text-zinc-400">
                      Region
                    </label>
                    <input
                      type="text"
                      value={formRegion}
                      onChange={(e) => setFormRegion(e.target.value)}
                      placeholder="e.g. Addis Ababa"
                      className="w-full rounded-xl border border-slate-300 bg-white px-3 py-2 text-sm dark:border-zinc-700 dark:bg-zinc-900 dark:text-white"
                    />
                  </div>
                  <div>
                    <label className="mb-1 block text-xs font-medium text-slate-600 dark:text-zinc-400">
                      City
                    </label>
                    <input
                      type="text"
                      value={formCity}
                      onChange={(e) => setFormCity(e.target.value)}
                      placeholder="e.g. Addis Ababa"
                      className="w-full rounded-xl border border-slate-300 bg-white px-3 py-2 text-sm dark:border-zinc-700 dark:bg-zinc-900 dark:text-white"
                    />
                  </div>
                </>
              )}
              <div className="flex justify-end gap-2 pt-2">
                <button
                  type="button"
                  onClick={() => setModalOpen(false)}
                  className="rounded-xl border border-slate-300 px-4 py-2 text-sm font-medium text-slate-700 dark:border-zinc-700 dark:text-zinc-300"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={saving}
                  className="rounded-xl bg-[#1a5638] px-4 py-2 text-sm font-semibold text-white hover:bg-[#14432c] disabled:opacity-60"
                >
                  {saving ? 'Saving...' : 'Save'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      <ConfirmDialog
        open={Boolean(deleteTarget)}
        title="Delete Location"
        description={`Delete "${deleteTarget?.name ?? ''}"? Locations referenced by properties or child records cannot be deleted.`}
        confirmLabel="Delete"
        loading={deleting}
        onConfirm={handleConfirmDelete}
        onCancel={() => setDeleteTarget(null)}
      />
    </div>
  );
}
