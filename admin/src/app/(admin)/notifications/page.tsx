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
          <h1 className="text-2xl font-bold tracking-tight text-ink">
            Notifications
          </h1>
          <p className="mt-1 text-sm text-ink-muted">
            View and manage administrator account notifications.
          </p>
        </div>
        <div className="flex items-center gap-2">
          <button
            type="button"
            onClick={handleMarkAll}
            className="inline-flex items-center gap-2 rounded-xl bg-betora px-3.5 py-2 text-sm font-semibold text-primary-foreground transition-colors hover:bg-betora-hover"
          >
            <CheckCheck className="h-4 w-4" />
            Mark All Read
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

      {/* Compose / Broadcast Form */}
      <form
        onSubmit={handleSend}
        className="space-y-3 rounded-2xl border border-line-subtle bg-card p-5"
      >
        <div className="flex flex-wrap items-center justify-between gap-2">
          <h2 className="flex items-center gap-2 text-sm font-semibold text-ink">
            <Send className="h-4 w-4 text-accent-text" />
            Send System Notification
          </h2>
          <label className="inline-flex items-center gap-2 text-xs font-medium text-ink-secondary">
            <input
              type="checkbox"
              checked={broadcast}
              onChange={(e) => setBroadcast(e.target.checked)}
              className="rounded border-line accent-betora"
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
            className="rounded-xl border border-line bg-input text-ink px-3.5 py-2 text-sm "
          />
          {!broadcast && (
            <input
              type="text"
              value={targetUserId}
              onChange={(e) => setTargetUserId(e.target.value)}
              placeholder="Target User ID"
              required
              className="rounded-xl border border-line bg-input text-ink px-3.5 py-2 text-sm font-mono "
            />
          )}
        </div>
        <textarea
          value={body}
          onChange={(e) => setBody(e.target.value)}
          placeholder="Write your message..."
          rows={2}
          required
          className="w-full rounded-xl border border-line bg-input text-ink px-3.5 py-2 text-sm "
        />
        <div className="flex justify-end">
          <button
            type="submit"
            disabled={sending}
            className="inline-flex items-center gap-2 rounded-xl bg-betora px-4 py-2 text-sm font-semibold text-primary-foreground transition-colors hover:bg-betora-hover disabled:opacity-60"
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
        <div className="rounded-2xl border border-line-subtle bg-card">
          <EmptyState
            title="No notifications"
            description="System and account notifications will appear here."
          />
        </div>
      ) : (
        <div className="divide-y divide-line-subtle rounded-2xl border border-line-subtle bg-card">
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
                        ? 'bg-surface text-ink-muted'
                        : 'bg-betora-soft text-accent-text'
                    }`}
                  >
                    <Bell className="h-4 w-4" />
                  </div>
                  <div>
                    <div className="flex items-center gap-2">
                      <span className="text-sm font-semibold text-ink">
                        {n.title}
                      </span>
                      {!n.isRead && <Badge variant="success">New</Badge>}
                    </div>
                    <p className="mt-0.5 text-sm text-ink-secondary">
                      {n.body}
                    </p>
                    <p className="mt-1 text-xs text-ink-muted">
                      {formatDateTime(n.createdAt)}
                    </p>
                  </div>
                </div>
                <div className="flex items-center gap-1.5">
                  {!n.isRead && (
                    <button
                      type="button"
                      onClick={() => handleMarkRead(id)}
                      className="rounded-lg border border-line bg-card px-2.5 py-1 text-xs font-medium text-ink-secondary transition-colors hover:bg-hover hover:text-ink"
                    >
                      Mark Read
                    </button>
                  )}
                  <button
                    type="button"
                    onClick={() => handleDelete(id)}
                    className="rounded-lg border border-destructive-border bg-destructive-soft p-1.5 text-destructive-text transition-colors hover:opacity-90"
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
