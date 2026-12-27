'use client';

import { useCallback, useEffect, useState } from 'react';
import { Pencil, Plus, RefreshCw, Sparkles, Trash2, X } from 'lucide-react';
import { adminService } from '@/services/admin.service';
import { getErrorMessage } from '@/lib/api';
import { AmenityItem } from '@/types';
import { ConfirmDialog } from '@/components/ui/ConfirmDialog';
import { EmptyState, ErrorState, LoadingState } from '@/components/ui/StateViews';
import { useToast } from '@/components/ui/Toast';

const CATEGORIES = ['utilities', 'security', 'comfort', 'outdoor', 'building'];

export default function AmenitiesPage() {
  const { showToast } = useToast();
  const [amenities, setAmenities] = useState<AmenityItem[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const [modalOpen, setModalOpen] = useState(false);
  const [editing, setEditing] = useState<AmenityItem | null>(null);
  const [name, setName] = useState('');
  const [nameAmharic, setNameAmharic] = useState('');
  const [category, setCategory] = useState('utilities');
  const [saving, setSaving] = useState(false);

  const [deleteTarget, setDeleteTarget] = useState<AmenityItem | null>(null);
  const [deleting, setDeleting] = useState(false);

  const load = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      setAmenities(await adminService.getAdminAmenities());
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

  const openCreate = () => {
    setEditing(null);
    setName('');
    setNameAmharic('');
    setCategory('utilities');
    setModalOpen(true);
  };

  const openEdit = (a: AmenityItem) => {
    setEditing(a);
    setName(a.name);
    setNameAmharic(a.nameAmharic || '');
    setCategory(a.category || 'utilities');
    setModalOpen(true);
  };

  const handleSave = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!name.trim()) {
      showToast('Amenity name is required.', 'error');
      return;
    }
    setSaving(true);
    try {
      if (editing) {
        await adminService.updateAmenity(editing.id || editing._id || '', {
          name: name.trim(),
          nameAmharic: nameAmharic.trim(),
          category,
        });
        showToast('Amenity updated.');
      } else {
        await adminService.createAmenity({
          name: name.trim(),
          nameAmharic: nameAmharic.trim(),
          category,
        });
        showToast('Amenity created.');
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
      await adminService.deleteAmenity(deleteTarget.id || deleteTarget._id || '');
      showToast('Amenity deleted.');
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
            Amenities
          </h1>
          <p className="mt-1 text-sm text-slate-500 dark:text-zinc-400">
            Create, edit, and remove property amenities stored in MongoDB.
          </p>
        </div>
        <div className="flex items-center gap-2">
          <button
            type="button"
            onClick={openCreate}
            className="inline-flex items-center gap-2 rounded-xl bg-[#1a5638] px-3.5 py-2 text-sm font-semibold text-white hover:bg-[#14432c]"
          >
            <Plus className="h-4 w-4" />
            Add Amenity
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

      {error ? (
        <ErrorState message={error} onRetry={load} />
      ) : loading ? (
        <LoadingState label="Loading amenities..." />
      ) : amenities.length === 0 ? (
        <EmptyState title="No amenities found" />
      ) : (
        <div className="grid grid-cols-1 gap-3 sm:grid-cols-2 md:grid-cols-3 lg:grid-cols-4">
          {amenities.map((amenity, idx) => (
            <div
              key={amenity.id || amenity._id || `${amenity.name}-${idx}`}
              className="flex items-center justify-between gap-2 rounded-xl border border-slate-200 bg-white px-4 py-3 dark:border-zinc-800 dark:bg-[#141815]"
            >
              <div className="flex min-w-0 items-center gap-3">
                <Sparkles className="h-4 w-4 shrink-0 text-[#1a5638] dark:text-emerald-400" />
                <div className="min-w-0">
                  <div className="truncate text-sm font-medium text-slate-900 dark:text-white">
                    {amenity.name}
                  </div>
                  <div className="text-xs capitalize text-slate-500 dark:text-zinc-400">
                    {amenity.category || 'general'}
                  </div>
                </div>
              </div>
              <div className="flex shrink-0 items-center gap-1">
                <button
                  type="button"
                  onClick={() => openEdit(amenity)}
                  className="rounded-lg p-1.5 text-slate-500 hover:bg-slate-100 dark:text-zinc-400 dark:hover:bg-zinc-800"
                  title="Edit"
                >
                  <Pencil className="h-3.5 w-3.5" />
                </button>
                <button
                  type="button"
                  onClick={() => setDeleteTarget(amenity)}
                  className="rounded-lg p-1.5 text-red-600 hover:bg-red-50 dark:text-red-400 dark:hover:bg-red-950/40"
                  title="Delete"
                >
                  <Trash2 className="h-3.5 w-3.5" />
                </button>
              </div>
            </div>
          ))}
        </div>
      )}

      {modalOpen && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4">
          <div className="w-full max-w-md rounded-2xl border border-slate-200 bg-white p-6 shadow-xl dark:border-zinc-800 dark:bg-[#141815]">
            <div className="mb-4 flex items-center justify-between">
              <h2 className="text-lg font-bold text-slate-900 dark:text-white">
                {editing ? 'Edit Amenity' : 'Add Amenity'}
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
              <div>
                <label className="mb-1 block text-xs font-medium text-slate-600 dark:text-zinc-400">
                  Name (English) *
                </label>
                <input
                  type="text"
                  required
                  value={name}
                  onChange={(e) => setName(e.target.value)}
                  className="w-full rounded-xl border border-slate-300 bg-white px-3 py-2 text-sm dark:border-zinc-700 dark:bg-zinc-900 dark:text-white"
                />
              </div>
              <div>
                <label className="mb-1 block text-xs font-medium text-slate-600 dark:text-zinc-400">
                  Name (Amharic)
                </label>
                <input
                  type="text"
                  value={nameAmharic}
                  onChange={(e) => setNameAmharic(e.target.value)}
                  className="w-full rounded-xl border border-slate-300 bg-white px-3 py-2 text-sm dark:border-zinc-700 dark:bg-zinc-900 dark:text-white"
                />
              </div>
              <div>
                <label className="mb-1 block text-xs font-medium text-slate-600 dark:text-zinc-400">
                  Category
                </label>
                <select
                  value={category}
                  onChange={(e) => setCategory(e.target.value)}
                  className="w-full rounded-xl border border-slate-300 bg-white px-3 py-2 text-sm capitalize dark:border-zinc-700 dark:bg-zinc-900 dark:text-white"
                >
                  {CATEGORIES.map((c) => (
                    <option key={c} value={c}>
                      {c}
                    </option>
                  ))}
                </select>
              </div>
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
        title="Delete Amenity"
        description={`Delete "${deleteTarget?.name ?? ''}"? Amenities currently used by properties cannot be deleted.`}
        confirmLabel="Delete"
        loading={deleting}
        onConfirm={handleConfirmDelete}
        onCancel={() => setDeleteTarget(null)}
      />
    </div>
  );
}
