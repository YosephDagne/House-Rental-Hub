'use client';

import { useEffect, useState } from 'react';
import { Monitor, Moon, Sun } from 'lucide-react';
import { ThemeMode, useTheme } from '@/context/ThemeContext';
import { cn } from '@/lib/format';

const OPTIONS: { mode: ThemeMode; label: string; icon: typeof Sun }[] = [
  { mode: 'light', label: 'Light', icon: Sun },
  { mode: 'dark', label: 'Dark', icon: Moon },
  { mode: 'system', label: 'System', icon: Monitor },
];

export function ThemeToggle() {
  const { theme, cycleTheme } = useTheme();
  const [mounted, setMounted] = useState(false);

  useEffect(() => {
    const id = window.setTimeout(() => setMounted(true), 0);
    return () => window.clearTimeout(id);
  }, []);

  const active = mounted ? theme : 'system';
  const current =
    OPTIONS.find((opt) => opt.mode === active) ?? OPTIONS[2];
  const Icon = current.icon;

  return (
    <button
      type="button"
      onClick={cycleTheme}
      title={`Theme: ${current.label} (click to switch)`}
      aria-label={`Switch theme, current mode is ${current.label}`}
      className="inline-flex h-8 items-center gap-1.5 rounded-lg border border-line bg-card px-2.5 text-xs font-medium text-ink-secondary transition-colors hover:bg-hover hover:text-ink"
    >
      <Icon className="h-3.5 w-3.5 shrink-0" />
      <span className="hidden sm:inline">{current.label}</span>
    </button>
  );
}

export function ThemeSegmentControl() {
  const { theme, setTheme } = useTheme();
  const [mounted, setMounted] = useState(false);

  useEffect(() => {
    const id = window.setTimeout(() => setMounted(true), 0);
    return () => window.clearTimeout(id);
  }, []);

  const active = mounted ? theme : 'system';

  return (
    <div
      role="radiogroup"
      aria-label="Theme preference"
      className="inline-flex rounded-lg border border-line bg-surface p-1"
    >
      {OPTIONS.map(({ mode, label, icon: Icon }) => {
        const selected = active === mode;
        return (
          <button
            key={mode}
            type="button"
            role="radio"
            aria-checked={selected}
            onClick={() => setTheme(mode)}
            className={cn(
              'inline-flex items-center gap-1.5 rounded-md px-3 py-1.5 text-xs font-medium transition-colors',
              selected
                ? 'bg-card text-ink shadow-xs ring-1 ring-line-subtle'
                : 'text-ink-muted hover:text-ink',
            )}
          >
            <Icon className="h-3.5 w-3.5 shrink-0" />
            <span>{label}</span>
          </button>
        );
      })}
    </div>
  );
}
