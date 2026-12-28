import { NextRequest, NextResponse } from 'next/server';
import {
  BACKEND_API_URL,
  clearAuthCookies,
  getAuthCookies,
  verifySameOrigin,
} from '@/lib/server-auth';

export async function POST(request: NextRequest) {
  if (!verifySameOrigin(request)) {
    return NextResponse.json(
      { success: false, message: 'Cross-site request blocked (CSRF protection).' },
      { status: 403 },
    );
  }
  const { accessToken, refreshToken } = await getAuthCookies();

  try {
    await fetch(`${BACKEND_API_URL}/api/auth/logout`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Accept: 'application/json',
        ...(accessToken ? { Authorization: `Bearer ${accessToken}` } : {}),
      },
      body: JSON.stringify(refreshToken ? { refreshToken } : {}),
      cache: 'no-store',
      signal: AbortSignal.timeout(10000),
    });
  } catch {
    // Always clear cookies locally even if backend revoke call fails
  }

  const response = NextResponse.json({ success: true });
  clearAuthCookies(response);
  return response;
}
