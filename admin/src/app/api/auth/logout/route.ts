import { NextResponse } from 'next/server';
import {
  BACKEND_API_URL,
  clearAuthCookies,
  getAuthCookies,
} from '@/lib/server-auth';

export async function POST() {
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
    });
  } catch {
    // Always clear cookies locally even if backend revoke call fails
  }

  const response = NextResponse.json({ success: true });
  clearAuthCookies(response);
  return response;
}
