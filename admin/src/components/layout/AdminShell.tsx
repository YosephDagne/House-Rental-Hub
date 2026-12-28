'use client';

import { useState } from 'react';
import Link from 'next/link';
import { usePathname, useRouter } from 'next/navigation';
import {
  BadgeCheck,
  Bell,
  Building2,
  ClipboardList,
  Flag,
  History,
  LayoutDashboard,
  LogOut,
  MapPin,
  Menu,
  MessageSquare,
  Settings,
  ShieldCheck,
  Sparkles,
  Tags,
  Users,
  X,
} from 'lucide-react';
import { useAuth } from '@/context/AuthContext';
import { cn } from '@/lib/format';
import { LoadingState } from '@/components/ui/StateViews';
import { ThemeToggle } from '@/components/ui/ThemeToggle';
import { useEffect } from 'react';

const NAV_ITEMS = [
  { href: '/dashboard', label: 'Dashboard', icon: LayoutDashboard },
  { href: '/properties', label: 'Properties', icon: Building2 },
  { href: '/users', label: 'Users', icon: Users },
  { href: '/agent-applications', label: 'Agent Applications', icon: BadgeCheck },
  { href: '/agents', label: 'Agents', icon: ShieldCheck },
  { href: '/rental-requests', label: 'Rental Requests', icon: ClipboardList },
  { href: '/inquiries', label: 'Inquiries', icon: MessageSquare },
  { href: '/reports', label: 'Reports', icon: Flag },
  { href: '/locations', label: 'Locations', icon: MapPin },
  { href: '/categories', label: 'Categories', icon: Tags },
  { href: '/amenities', label: 'Amenities', icon: Sparkles },
  { href: '/notifications', label: 'Notifications', icon: Bell },
  { href: '/audit-logs', label: 'Audit Logs', icon: History },
  { href: '/settings', label: 'Settings', icon: Settings },
] as const;

export function AdminShell({ children }: { children: React.ReactNode }) {
  const { user, isLoading, isAuthenticated, logout } = useAuth();
  const pathname = usePathname();
  const router = useRouter();
  const [sidebarOpen, setSidebarOpen] = useState(false);

  useEffect(() => {
    if (!isLoading && !isAuthenticated) {
      router.replace('/login');
    }
  }, [isLoading, isAuthenticated, router]);

  if (isLoading) {
    return (
      <div className="flex min-h-screen items-center justify-center bg-page">
        <LoadingState label="Verifying administrator session..." />
      </div>
    );
  }

  if (!isAuthenticated || !user) {
    return null;
  }

  const handleLogout = async () => {
    await logout();
    router.replace('/login');
  };

  return (
    <div className="flex min-h-screen bg-page">
      {/* Mobile backdrop */}
      {sidebarOpen && (
        <div
          className="fixed inset-0 z-30 bg-black/55 backdrop-blur-[1px] lg:hidden"
          onClick={() => setSidebarOpen(false)}
        />
      )}

      {/* Sidebar */}
      <aside
        className={cn(
          'fixed inset-y-0 left-0 z-40 flex w-64 flex-col border-r border-line-subtle bg-sidebar transition-transform duration-200 lg:static lg:translate-x-0',
          sidebarOpen ? 'translate-x-0' : '-translate-x-full',
        )}
      >
        <div className="flex h-16 items-center justify-between border-b border-line-subtle px-5">
          <Link href="/dashboard" className="flex items-center gap-2.5">
            <div className="flex h-9 w-9 items-center justify-center rounded-xl bg-betora text-sm font-extrabold text-primary-foreground shadow-xs">
              B
            </div>
            <div>
              <div className="text-sm font-bold tracking-tight text-ink">
                BETORA
              </div>
              <div className="text-[11px] font-medium text-ink-muted">
                Admin Portal
              </div>
            </div>
          </Link>
          <button
            type="button"
            className="rounded-lg p-1.5 text-ink-muted transition-colors hover:bg-hover hover:text-ink lg:hidden"
            onClick={() => setSidebarOpen(false)}
            aria-label="Close navigation"
          >
            <X className="h-5 w-5" />
          </button>
        </div>

        <nav className="flex-1 space-y-1 overflow-y-auto px-3 py-4">
          {NAV_ITEMS.map(({ href, label, icon: Icon }) => {
            const active = pathname === href || pathname.startsWith(`${href}/`);
            return (
              <Link
                key={href}
                href={href}
                onClick={() => setSidebarOpen(false)}
                className={cn(
                  'flex items-center gap-3 rounded-xl px-3.5 py-2.5 text-sm font-medium transition-colors',
                  active
                    ? 'bg-betora text-primary-foreground shadow-xs'
                    : 'text-ink-secondary hover:bg-hover hover:text-ink',
                )}
              >
                <Icon className="h-4 w-4 shrink-0" />
                <span className="truncate">{label}</span>
              </Link>
            );
          })}
        </nav>

        <div className="border-t border-line-subtle p-4">
          <div className="mb-3 flex items-center gap-3">
            <div className="flex h-9 w-9 shrink-0 items-center justify-center rounded-full bg-betora-soft text-xs font-bold text-accent-text">
              {user.fullName.slice(0, 2).toUpperCase()}
            </div>
            <div className="min-w-0">
              <div className="truncate text-sm font-semibold text-ink">
                {user.fullName}
              </div>
              <div className="truncate text-xs text-ink-muted">
                {user.email || user.phone}
              </div>
            </div>
          </div>
          <button
            type="button"
            onClick={handleLogout}
            className="flex w-full items-center justify-center gap-2 rounded-xl border border-line bg-card px-3 py-2 text-xs font-semibold text-ink-secondary transition-colors hover:bg-hover hover:text-ink"
          >
            <LogOut className="h-3.5 w-3.5" />
            Sign Out
          </button>
        </div>
      </aside>

      {/* Main Content */}
      <div className="flex min-w-0 flex-1 flex-col">
        <header className="sticky top-0 z-20 flex h-16 items-center justify-between border-b border-line-subtle bg-header px-4 backdrop-blur-xs sm:px-6 lg:px-8">
          <div className="flex items-center gap-3">
            <button
              type="button"
              onClick={() => setSidebarOpen(true)}
              className="rounded-lg p-2 text-ink-secondary transition-colors hover:bg-hover hover:text-ink lg:hidden"
              aria-label="Open navigation"
            >
              <Menu className="h-5 w-5" />
            </button>
            <span className="text-sm font-semibold text-ink">
              {NAV_ITEMS.find((i) => pathname.startsWith(i.href))?.label ??
                'Dashboard'}
            </span>
          </div>
          <div className="flex items-center gap-2.5">
            <ThemeToggle />
            <span className="rounded-full bg-betora-soft px-3 py-1 text-xs font-semibold text-accent-text">
              ADMIN
            </span>
          </div>
        </header>

        <main className="flex-1 p-4 sm:p-6 lg:p-8">{children}</main>
      </div>
    </div>
  );
}
