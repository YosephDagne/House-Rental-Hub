import { NextResponse } from 'next/server';
import {
  BACKEND_API_URL,
  clearAuthCookies,
  getAuthCookies,
  refreshBackendTokens,
  setAuthCookies,
} from '@/lib/server-auth';

export async function GET() {
  const { accessToken, refreshToken } = await getAuthCookies();
  if (!accessToken && !refreshToken) {
    return NextResponse.json(
      { success: false, message: 'Not authenticated.' },
      { status: 401 },
    );
  }

  let activeAccess = accessToken;
  let rotatedRefresh: string | undefined;

  const fetchMe = (token: string) =>
    fetch(`${BACKEND_API_URL}/api/auth/me`, {
      headers: { Authorization: `Bearer ${token}`, Accept: 'application/json' },
      cache: 'no-store',
    });

  let backendRes = activeAccess ? await fetchMe(activeAccess) : null;

  if ((!backendRes || backendRes.status === 401) && refreshToken) {
    const refreshed = await refreshBackendTokens(refreshToken);
    if (refreshed) {
      activeAccess = refreshed.accessToken;
      rotatedRefresh = refreshed.refreshToken;
      backendRes = await fetchMe(activeAccess);
    }
  }

  if (!backendRes || !backendRes.ok) {
    const response = NextResponse.json(
      { success: false, message: 'Session expired.' },
      { status: 401 },
    );
    clearAuthCookies(response);
    return response;
  }

  const data = await backendRes.json();
  const user = data?.data?.user ?? data?.user;
  if (!user || String(user.role || '').toUpperCase() !== 'ADMIN') {
    const response = NextResponse.json(
      { success: false, message: 'Access denied. Administrator role is required.' },
      { status: 403 },
    );
    clearAuthCookies(response);
    return response;
  }

  const response = NextResponse.json({ success: true, data: { user } });
  if (activeAccess && activeAccess !== accessToken) {
    setAuthCookies(response, activeAccess, rotatedRefresh);
  }
  return response;
}
