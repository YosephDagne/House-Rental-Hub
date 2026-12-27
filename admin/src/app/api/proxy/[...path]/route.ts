import { NextRequest, NextResponse } from 'next/server';
import {
  BACKEND_API_URL,
  clearAuthCookies,
  getAuthCookies,
  refreshBackendTokens,
  setAuthCookies,
} from '@/lib/server-auth';

async function proxyRequest(
  request: NextRequest,
  context: { params: Promise<{ path: string[] }> },
) {
  const { path } = await context.params;
  const subPath = (path || []).join('/');
  const targetUrl = `${BACKEND_API_URL}/api/${subPath}${request.nextUrl.search}`;

  const { accessToken, refreshToken } = await getAuthCookies();
  if (!accessToken && !refreshToken) {
    return NextResponse.json(
      { success: false, message: 'Authentication required.' },
      { status: 401 },
    );
  }

  const method = request.method.toUpperCase();
  const hasBody = method !== 'GET' && method !== 'HEAD';
  const rawBody = hasBody ? await request.arrayBuffer() : undefined;
  const contentType = request.headers.get('content-type') || undefined;
  const accept = request.headers.get('accept') || 'application/json';

  const forward = (token: string) =>
    fetch(targetUrl, {
      method,
      headers: {
        Authorization: `Bearer ${token}`,
        Accept: accept,
        ...(contentType ? { 'Content-Type': contentType } : {}),
      },
      body: hasBody ? rawBody : undefined,
      cache: 'no-store',
    });

  let activeAccess = accessToken;
  let rotatedRefresh: string | undefined;
  let backendRes = activeAccess ? await forward(activeAccess) : null;

  if ((!backendRes || backendRes.status === 401) && refreshToken) {
    const refreshed = await refreshBackendTokens(refreshToken);
    if (refreshed) {
      activeAccess = refreshed.accessToken;
      rotatedRefresh = refreshed.refreshToken;
      backendRes = await forward(activeAccess);
    }
  }

  if (!backendRes) {
    const response = NextResponse.json(
      { success: false, message: 'Session expired.' },
      { status: 401 },
    );
    clearAuthCookies(response);
    return response;
  }

  const resContentType = backendRes.headers.get('content-type') || 'application/json';
  const resBody = await backendRes.arrayBuffer();
  const response = new NextResponse(resBody, {
    status: backendRes.status,
    headers: {
      'Content-Type': resContentType,
      'Cache-Control': backendRes.headers.get('cache-control') || 'no-store',
    },
  });

  if (backendRes.status === 401) {
    clearAuthCookies(response);
  } else if (activeAccess && activeAccess !== accessToken) {
    setAuthCookies(response, activeAccess, rotatedRefresh);
  }

  return response;
}

export const GET = proxyRequest;
export const POST = proxyRequest;
export const PUT = proxyRequest;
export const PATCH = proxyRequest;
export const DELETE = proxyRequest;
