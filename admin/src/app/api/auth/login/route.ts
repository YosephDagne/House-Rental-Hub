import { NextRequest, NextResponse } from 'next/server';
import {
  BACKEND_API_URL,
  setAuthCookies,
  verifySameOrigin,
} from '@/lib/server-auth';

export async function POST(request: NextRequest) {
  if (!verifySameOrigin(request)) {
    return NextResponse.json(
      { success: false, message: 'Cross-site request blocked (CSRF protection).' },
      { status: 403 },
    );
  }
  try {
    const body = await request.json();
    const res = await fetch(`${BACKEND_API_URL}/api/auth/login`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', Accept: 'application/json' },
      body: JSON.stringify(body),
      cache: 'no-store',
      signal: AbortSignal.timeout(15000),
    });

    const data = await res.json().catch(() => ({}));
    if (!res.ok) {
      return NextResponse.json(data, { status: res.status });
    }

    const payload = data?.data ?? data;
    const user = payload?.user;
    const accessToken: string | undefined = payload?.accessToken ?? payload?.token;
    const refreshToken: string | undefined = payload?.refreshToken;

    if (!user || !accessToken) {
      return NextResponse.json(
        { success: false, message: 'Invalid authentication response from server.' },
        { status: 502 },
      );
    }

    if (String(user.role || '').toUpperCase() !== 'ADMIN') {
      return NextResponse.json(
        { success: false, message: 'Access denied. Administrator role is required.' },
        { status: 403 },
      );
    }

    // Never expose JWTs to browser JavaScript
    const response = NextResponse.json(
      { success: true, data: { user } },
      { status: 200 },
    );
    setAuthCookies(response, accessToken, refreshToken);
    return response;
  } catch {
    return NextResponse.json(
      { success: false, message: 'Unable to reach authentication server.' },
      { status: 502 },
    );
  }
}
