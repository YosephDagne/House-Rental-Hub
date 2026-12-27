'use client';

import { useCallback, useEffect, useState } from 'react';
import { Bell, CheckCheck, RefreshCw, Send, Trash2 } from 'lucide-react';
import { adminService } from '@/services/admin.service';
import { getErrorMessage } from '@/lib/api';
import { formatDateTime } from '@/lib/format';
import { NotificationItem } from '@/types';
import { Badge } from '@/components/ui/Badge';
import { EmptyState, ErrorState, LoadingState } from '@/components/ui/StateViews';
import { useToast } from '@/components/ui/Toast';

export default function NotificationsPage() {
  const { showToast } = useToast();
  const [items, setItems] = useState<NotificationItem[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [title, setTitle] = useState('');
  const [body, setBody] = useState('');
  const [targetUserId, setTargetUserId] = useState('');
  const [broadcast, setBroadcast] = useState(true);
  const [sending, setSending] = useState(false);

  const handleSend = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!title.trim() || !body.trim()) {
      showToast('Title and message are required.', 'error');
      return;
    }
    setSending(true);
    try {
      const res = await adminService.sendAdminNotification({
        title: title.trim(),
        body: body.trim(),
        broadcast,
        ...(!broadcast && targetUserId.trim() ? { userId: targetUserId.trim() } : {}),
      });
      showToast(`Notification delivered to ${res.deliveredCount} user(s).`);
      setTitle('');
      setBody('');
      setTargetUserId('');
      await load();
    } catch (err) {
      showToast(getErrorMessage(err), 'error');
    } finally {
      setSending(false);
    }
  };

  const load = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const res = await adminService.getNotifications();
      setItems(res.notifications ?? []);
    } catch (err) {
      setError(getErrorMessage(err, 'Failed to load notifications.'));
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

  const handleMarkRead = async (id: string) => {
    try {
      await adminService.markNotificationRead(id);
      await load();
    } catch (err) {
      showToast(getErrorMessage(err), 'error');
    }
  };

  const handleMarkAll = async () => {
    try {
      await adminService.markAllNotificationsRead();
      showToast('All notifications marked as read.');
      await load();
    } catch (err) {
      showToast(getErrorMessage(err), 'error');
    }
  };

  const handleDelete = async (id: string) => {
    try {
      await adminService.deleteNotification(id);
      showToast('Notification deleted.');
      await load();
    } catch (err) {
      showToast(getErrorMessage(err), 'error');
    }
  };

  return (
    <div className="space-y-5">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h1 className="text-2xl font-bold tracking-tight text-slate-900 dark:text-white">
            Notifications
          </h1>
          <p className="mt-1 text-sm text-slate-500 dark:text-zinc-400">
            View and manage administrator account notifications.
          </p>
        </div>
        <div className="flex items-center gap-2">
          <button
            type="button"
            onClick={handleMarkAll}
            className="inline-flex items-center gap-2 rounded-xl bg-[#1a5638] px-3.5 py-2 text-sm font-semibold text-white hover:bg-[#14432c]"
          >
            <CheckCheck className="h-4 w-4" />
            Mark All Read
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

      {/* Compose / Broadcast Form */}
      <form
        onSubmit={handleSend}
        className="space-y-3 rounded-2xl border border-slate-200 bg-white p-5 dark:border-zinc-800 dark:bg-[#141815]"
      >
        <div className="flex flex-wrap items-center justify-between gap-2">
          <h2 className="flex items-center gap-2 text-sm font-semibold text-slate-900 dark:text-white">
            <Send className="h-4 w-4 text-[#1a5638] dark:text-emerald-400" />
            Send System Notification
          </h2>
          <label className="inline-flex items-center gap-2 text-xs font-medium text-slate-600 dark:text-zinc-300">
            <input
              type="checkbox"
              checked={broadcast}
              onChange={(e) => setBroadcast(e.target.checked)}
              className="rounded border-slate-300"
            />
            Broadcast to all active users
          </label>
        </div>
        <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
          <input
            type="text"
            value={title}
            onChange={(e) => setTitle(e.target.value)}
            placeholder="Notification title"
            required
            className="rounded-xl border border-slate-300 bg-white px-3.5 py-2 text-sm dark:border-zinc-700 dark:bg-zinc-900 dark:text-white"
          />
          {!broadcast && (
            <input
              type="text"
              value={targetUserId}
              onChange={(e) => setTargetUserId(e.target.value)}
              placeholder="Target User ID"
              required
              className="rounded-xl border border-slate-300 bg-white px-3.5 py-2 text-sm font-mono dark:border-zinc-700 dark:bg-zinc-900 dark:text-white"
            />
          )}
        </div>
        <textarea
          value={body}
          onChange={(e) => setBody(e.target.value)}
          placeholder="Write your message..."
          rows={2}
          required
          className="w-full rounded-xl border border-slate-300 bg-white px-3.5 py-2 text-sm dark:border-zinc-700 dark:bg-zinc-900 dark:text-white"
        />
        <div className="flex justify-end">
          <button
            type="submit"
            disabled={sending}
            className="inline-flex items-center gap-2 rounded-xl bg-[#1a5638] px-4 py-2 text-sm font-semibold text-white hover:bg-[#14432c] disabled:opacity-60"
          >
            <Send className="h-4 w-4" />
            {sending ? 'Sending...' : broadcast ? 'Broadcast' : 'Send to User'}
          </button>
        </div>
      </form>

      {loading ? (
        <LoadingState label="Loading notifications..." />
      ) : error ? (
        <ErrorState message={error} onRetry={load} />
      ) : items.length === 0 ? (
        <div className="rounded-2xl border border-slate-200 bg-white dark:border-zinc-800 dark:bg-[#141815]">
          <EmptyState
            title="No notifications"
            description="System and account notifications will appear here."
          />
        </div>
      ) : (
        <div className="divide-y divide-slate-100 rounded-2xl border border-slate-200 bg-white dark:divide-zinc-800 dark:border-zinc-800 dark:bg-[#141815]">
          {items.map((n) => {
            const id = n.id || n._id || '';
            return (
              <div
                key={id}
                className="flex flex-wrap items-start justify-between gap-4 p-4 sm:flex-nowrap"
              >
                <div className="flex items-start gap-3">
                  <div
                    className={`mt-0.5 flex h-9 w-9 shrink-0 items-center justify-center rounded-xl ${
                      n.isRead
                        ? 'bg-slate-100 text-slate-500 dark:bg-zinc-800 dark:text-zinc-400'
                        : 'bg-[#1a5638]/15 text-[#1a5638] dark:bg-emerald-950 dark:text-emerald-400'
                    }`}
                  >
                    <Bell className="h-4 w-4" />
                  </div>
                  <div>
                    <div className="flex items-center gap-2">
                      <span className="text-sm font-semibold text-slate-900 dark:text-white">
                        {n.title}
                      </span>
                      {!n.isRead && <Badge variant="success">New</Badge>}
                    </div>
                    <p className="mt-0.5 text-sm text-slate-600 dark:text-zinc-400">
                      {n.body}
                    </p>
                    <p className="mt-1 text-xs text-slate-400 dark:text-zinc-500">
                      {formatDateTime(n.createdAt)}
                    </p>
                  </div>
                </div>
                <div className="flex items-center gap-1.5">
                  {!n.isRead && (
                    <button
                      type="button"
                      onClick={() => handleMarkRead(id)}
                      className="rounded-lg border border-slate-300 px-2.5 py-1 text-xs font-medium text-slate-700 hover:bg-slate-100 dark:border-zinc-700 dark:text-zinc-200 dark:hover:bg-zinc-800"
                    >
                      Mark Read
                    </button>
                  )}
                  <button
                    type="button"
                    onClick={() => handleDelete(id)}
                    className="rounded-lg border border-red-300 bg-red-50 p-1.5 text-red-700 hover:bg-red-100 dark:border-red-900 dark:bg-red-950/50 dark:text-red-300"
                    aria-label="Delete notification"
                  >
                    <Trash2 className="h-3.5 w-3.5" />
                  </button>
                </div>
              </div>
            );
          })}
        </div>
      )}
    </div>
  );
}
