import { AlertCircle, ChevronLeft, ChevronRight, Inbox, Loader2 } from 'lucide-react';

export function LoadingState({ label = 'Loading data...' }: { label?: string }) {
  return (
    <div className="flex flex-col items-center justify-center py-16 text-ink-muted">
      <Loader2 className="h-7 w-7 animate-spin text-accent-text" />
      <p className="mt-3 text-sm">{label}</p>
    </div>
  );
}

export function ErrorState({
  message,
  onRetry,
}: {
  message: string;
  onRetry?: () => void;
}) {
  return (
    <div className="flex flex-col items-center justify-center rounded-2xl border border-destructive-border bg-destructive-soft px-6 py-12 text-center">
      <AlertCircle className="h-8 w-8 text-destructive-text" />
      <p className="mt-3 text-sm font-medium text-destructive-text">
        {message}
      </p>
      {onRetry && (
        <button
          type="button"
          onClick={onRetry}
          className="mt-4 rounded-lg bg-destructive px-4 py-2 text-xs font-semibold text-white transition-colors hover:bg-destructive-hover"
        >
          Try Again
        </button>
      )}
    </div>
  );
}

export function EmptyState({
  title,
  description,
}: {
  title: string;
  description?: string;
}) {
  return (
    <div className="flex flex-col items-center justify-center px-6 py-14 text-center">
      <div className="flex h-12 w-12 items-center justify-center rounded-2xl border border-line-subtle bg-surface text-ink-muted">
        <Inbox className="h-6 w-6" />
      </div>
      <h4 className="mt-3 text-sm font-semibold text-ink">
        {title}
      </h4>
      {description && (
        <p className="mt-1 max-w-sm text-xs text-ink-muted">
          {description}
        </p>
      )}
    </div>
  );
}

export function Pagination({
  page,
  totalPages,
  total,
  onPageChange,
}: {
  page: number;
  totalPages: number;
  total: number;
  onPageChange: (nextPage: number) => void;
}) {
  return (
    <div className="flex items-center justify-between border-t border-line-subtle bg-surface/40 px-4 py-3 text-xs text-ink-secondary">
      <span>
        Page <strong className="text-ink">{page}</strong> of{' '}
        <strong className="text-ink">{Math.max(1, totalPages)}</strong> ·{' '}
        {total.toLocaleString()} total
      </span>
      <div className="flex items-center gap-1.5">
        <button
          type="button"
          disabled={page <= 1}
          onClick={() => onPageChange(page - 1)}
          className="inline-flex items-center gap-1 rounded-lg border border-line bg-card px-2.5 py-1.5 font-medium text-ink-secondary transition-colors hover:bg-hover hover:text-ink disabled:opacity-40"
        >
          <ChevronLeft className="h-3.5 w-3.5" />
          Prev
        </button>
        <button
          type="button"
          disabled={page >= totalPages}
          onClick={() => onPageChange(page + 1)}
          className="inline-flex items-center gap-1 rounded-lg border border-line bg-card px-2.5 py-1.5 font-medium text-ink-secondary transition-colors hover:bg-hover hover:text-ink disabled:opacity-40"
        >
          Next
          <ChevronRight className="h-3.5 w-3.5" />
        </button>
      </div>
    </div>
  );
}
