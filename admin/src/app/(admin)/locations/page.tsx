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
          <h1 className="text-2xl font-bold tracking-tight text-ink">
            Locations
          </h1>
          <p className="mt-1 text-sm text-ink-muted">
            Manage Ethiopian regions, cities, sub-cities, woredas, and neighborhoods.
          </p>
        </div>
        <div className="flex items-center gap-2">
          <button
            type="button"
            onClick={openCreate}
            className="inline-flex items-center gap-2 rounded-xl bg-betora px-3.5 py-2 text-sm font-semibold text-primary-foreground transition-colors hover:bg-betora-hover"
          >
            <Plus className="h-4 w-4" />
            Add Location
          </button>
          <button
            type="button"
            onClick={load}
            className="inline-flex items-center gap-2 rounded-xl border border-line bg-card px-3.5 py-2 text-sm font-medium text-ink-secondary transition-colors hover:bg-hover hover:text-ink"
          >
            <RefreshCw className="h-4 w-4" />
            Refresh
          </button>
        </div>
      </div>

      <div className="flex flex-wrap items-center gap-3 rounded-2xl border border-line-subtle bg-card p-4">
        <select
          value={typeFilter}
          onChange={(e) => setTypeFilter(e.target.value)}
          className="rounded-xl border border-line bg-input text-ink px-3 py-2 text-sm "
        >
          <option value="">All Levels</option>
          <option value="REGION">Region</option>
          <option value="CITY">City</option>
          <option value="SUB_CITY">Sub-City</option>
          <option value="WOREDA">Woreda</option>
          <option value="NEIGHBORHOOD">Neighborhood</option>
        </select>
        <span className="text-xs text-ink-muted">
          {locations.length} record(s)
        </span>
      </div>

      {error ? (
        <ErrorState message={error} onRetry={load} />
      ) : (
        <div className="overflow-hidden rounded-2xl border border-line-subtle bg-card">
          {loading ? (
            <LoadingState label="Loading locations..." />
          ) : locations.length === 0 ? (
            <EmptyState title="No locations found" />
          ) : (
            <div className="overflow-x-auto">
              <table className="w-full text-left text-sm">
                <thead className="border-b border-line-subtle bg-surface text-xs font-semibold uppercase tracking-wider text-ink-muted">
                  <tr>
                    <th className="px-4 py-3">Name</th>
                    <th className="px-4 py-3">Amharic</th>
                    <th className="px-4 py-3">Level</th>
                    <th className="px-4 py-3">Region</th>
                    <th className="px-4 py-3">City</th>
                    <th className="px-4 py-3 text-right">Actions</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-line-subtle">
                  {locations.map((loc) => {
                    const id = loc.id || loc._id || loc.name;
                    return (
                      <tr key={id} className="transition-colors hover:bg-hover/60">
                        <td className="px-4 py-3 font-semibold text-ink">
                          {loc.name}
                        </td>
                        <td className="px-4 py-3 text-ink-secondary">
                          {loc.nameAmharic || '—'}
                        </td>
                        <td className="px-4 py-3">
                          <Badge variant="neutral">{loc.type || 'LOCATION'}</Badge>
                        </td>
                        <td className="px-4 py-3 text-ink-secondary">
                          {loc.region || '—'}
                        </td>
                        <td className="px-4 py-3 text-ink-secondary">
                          {loc.city || '—'}
                        </td>
                        <td className="px-4 py-3">
                          <div className="flex items-center justify-end gap-1.5">
                            <button
                              type="button"
                              onClick={() => openEdit(loc)}
                              className="rounded-lg border border-line bg-card p-1.5 text-ink-secondary transition-colors hover:bg-hover hover:text-ink"
                              title="Edit"
                            >
                              <Pencil className="h-4 w-4" />
                            </button>
                            <button
                              type="button"
                              onClick={() => setDeleteTarget(loc)}
                              className="rounded-lg border border-destructive-border bg-destructive-soft p-1.5 text-destructive-text transition-colors hover:opacity-90"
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
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/55 p-4 backdrop-blur-xs">
          <div className="w-full max-w-md rounded-2xl border border-line-subtle bg-card p-6 shadow-xl ">
            <div className="mb-4 flex items-center justify-between">
              <h2 className="text-lg font-bold text-ink">
                {editing ? 'Edit Location' : 'Add Location'}
              </h2>
              <button
                type="button"
                onClick={() => setModalOpen(false)}
                className="rounded-lg p-1 text-ink-muted transition-colors hover:bg-hover hover:text-ink"
              >
                <X className="h-5 w-5" />
              </button>
            </div>
            <form onSubmit={handleSave} className="space-y-3.5">
              {!editing && (
                <div>
                  <label className="mb-1 block text-xs font-medium text-ink-secondary">
                    Level
                  </label>
                  <select
                    value={formType}
                    onChange={(e) => setFormType(e.target.value as LocType)}
                    className="w-full rounded-xl border border-line bg-input text-ink px-3 py-2 text-sm "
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
                <label className="mb-1 block text-xs font-medium text-ink-secondary">
                  Name (English) *
                </label>
                <input
                  type="text"
                  required
                  value={formName}
                  onChange={(e) => setFormName(e.target.value)}
                  className="w-full rounded-xl border border-line bg-input text-ink px-3 py-2 text-sm "
                />
              </div>
              <div>
                <label className="mb-1 block text-xs font-medium text-ink-secondary">
                  Name (Amharic)
                </label>
                <input
                  type="text"
                  value={formNameAm}
                  onChange={(e) => setFormNameAm(e.target.value)}
                  className="w-full rounded-xl border border-line bg-input text-ink px-3 py-2 text-sm "
                />
              </div>
              {!editing && (
                <>
                  <div>
                    <label className="mb-1 block text-xs font-medium text-ink-secondary">
                      Region
                    </label>
                    <input
                      type="text"
                      value={formRegion}
                      onChange={(e) => setFormRegion(e.target.value)}
                      placeholder="e.g. Addis Ababa"
                      className="w-full rounded-xl border border-line bg-input text-ink px-3 py-2 text-sm "
                    />
                  </div>
                  <div>
                    <label className="mb-1 block text-xs font-medium text-ink-secondary">
                      City
                    </label>
                    <input
                      type="text"
                      value={formCity}
                      onChange={(e) => setFormCity(e.target.value)}
                      placeholder="e.g. Addis Ababa"
                      className="w-full rounded-xl border border-line bg-input text-ink px-3 py-2 text-sm "
                    />
                  </div>
                </>
              )}
              <div className="flex justify-end gap-2 pt-2">
                <button
                  type="button"
                  onClick={() => setModalOpen(false)}
                  className="rounded-xl border border-line bg-card px-4 py-2 text-sm font-medium text-ink-secondary transition-colors hover:bg-hover hover:text-ink"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={saving}
                  className="rounded-xl bg-betora px-4 py-2 text-sm font-semibold text-primary-foreground transition-colors hover:bg-betora-hover disabled:opacity-60"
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
