import { cookies } from 'next/headers';
import { NextRequest, NextResponse } from 'next/server';

export function verifySameOrigin(request: NextRequest): boolean {
  const origin = request.headers.get('origin');
  if (!origin) return true; // Non-browser clients / same-origin requests without Origin header
  try {
    const originHost = new URL(origin).host.toLowerCase();
    const requestHost = (
      request.headers.get('x-forwarded-host') ||
      request.headers.get('host') ||
      request.nextUrl.host
    ).toLowerCase();
    return originHost === requestHost;
  } catch {
    return false;
  }
}

export const BACKEND_API_URL = (
  process.env.API_BASE_URL ||
  process.env.NEXT_PUBLIC_API_URL ||
  'http://localhost:5000'
).replace(/\/$/, '');

export const ACCESS_COOKIE = 'betora_admin_access';
export const REFRESH_COOKIE = 'betora_admin_refresh';

const isProd = process.env.NODE_ENV === 'production';

export function setAuthCookies(
  response: NextResponse,
  accessToken: string,
  refreshToken?: string,
): void {
  response.cookies.set(ACCESS_COOKIE, accessToken, {
    httpOnly: true,
    secure: isProd,
    sameSite: 'lax',
    path: '/',
    maxAge: 60 * 60, // 1 hour max; JWT itself enforces 15m expiry
  });
  if (refreshToken) {
    response.cookies.set(REFRESH_COOKIE, refreshToken, {
      httpOnly: true,
      secure: isProd,
      sameSite: 'lax',
      path: '/',
      maxAge: 60 * 60 * 24 * 30, // 30 days
    });
  }
}

export function clearAuthCookies(response: NextResponse): void {
  response.cookies.set(ACCESS_COOKIE, '', {
    httpOnly: true,
    secure: isProd,
    sameSite: 'lax',
    path: '/',
    maxAge: 0,
  });
  response.cookies.set(REFRESH_COOKIE, '', {
    httpOnly: true,
    secure: isProd,
    sameSite: 'lax',
    path: '/',
    maxAge: 0,
  });
}

export async function getAuthCookies(): Promise<{
  accessToken?: string;
  refreshToken?: string;
}> {
  const store = await cookies();
  return {
    accessToken: store.get(ACCESS_COOKIE)?.value,
    refreshToken: store.get(REFRESH_COOKIE)?.value,
  };
}

export async function refreshBackendTokens(refreshToken: string): Promise<{
  accessToken: string;
  refreshToken?: string;
  user?: Record<string, unknown>;
} | null> {
  try {
    const res = await fetch(`${BACKEND_API_URL}/api/auth/refresh`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', Accept: 'application/json' },
      body: JSON.stringify({ refreshToken }),
      cache: 'no-store',
      signal: AbortSignal.timeout(15000),
    });
    if (!res.ok) return null;
    const json = await res.json();
    const payload = json?.data ?? json;
    const accessToken: string | undefined = payload?.accessToken ?? payload?.token;
    if (!accessToken) return null;
    return {
      accessToken,
      refreshToken: payload?.refreshToken,
      user: payload?.user,
    };
  } catch {
    return null;
  }
}
