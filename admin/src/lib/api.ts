import axios, { AxiosError } from 'axios';

export const API_BASE_URL = (
  process.env.NEXT_PUBLIC_API_URL || 'http://localhost:5000'
).replace(/\/$/, '');

let onUnauthorizedCallback: (() => void) | null = null;

export function registerUnauthorizedHandler(handler: () => void): void {
  onUnauthorizedCallback = handler;
}

/**
 * Legacy no-ops preserved so imports stay clean.
 * Admin JWTs are now stored strictly in HttpOnly cookies set by the Next.js BFF.
 */
export function getAccessToken(): string | null {
  return null;
}

export function getRefreshToken(): string | null {
  return null;
}

export function getStoredUser<T = unknown>(): T | null {
  return null;
}

export function setAuthSession(): void {
  // Handled by HttpOnly cookies via /api/auth/login
}

export function clearAuthSession(): void {
  if (typeof window === 'undefined') return;
  // Clean up any legacy tokens left over from earlier versions
  localStorage.removeItem('betora_admin_access_token');
  localStorage.removeItem('betora_admin_refresh_token');
  localStorage.removeItem('betora_admin_user');
  sessionStorage.removeItem('betora_admin_access_token');
  sessionStorage.removeItem('betora_admin_refresh_token');
  sessionStorage.removeItem('betora_admin_user');
}

export const apiClient = axios.create({
  baseURL: '',
  withCredentials: true,
  headers: {
    'Content-Type': 'application/json',
    Accept: 'application/json',
  },
  timeout: 20000,
});

// Route /api/* calls through the same-origin Next.js BFF proxy (/api/proxy/*)
// so HttpOnly cookies authenticate every request without exposing JWTs to JS.
apiClient.interceptors.request.use((config) => {
  const url = config.url ?? '';
  if (
    url.startsWith('/api/') &&
    !url.startsWith('/api/proxy/') &&
    !url.startsWith('/api/auth/login') &&
    !url.startsWith('/api/auth/logout') &&
    !url.startsWith('/api/auth/me')
  ) {
    config.url = `/api/proxy/${url.slice('/api/'.length)}`;
  }
  return config;
});

apiClient.interceptors.response.use(
  (response) => response,
  (error: AxiosError) => {
    const url = error.config?.url ?? '';
    const isAuthCheck =
      url.includes('/api/auth/login') ||
      url.includes('/api/auth/logout') ||
      url.includes('/api/auth/me');

    if (error.response?.status === 401 && !isAuthCheck) {
      clearAuthSession();
      onUnauthorizedCallback?.();
    }
    return Promise.reject(error);
  },
);

export function getErrorMessage(
  error: unknown,
  fallback = 'Something went wrong. Please try again.',
): string {
  if (axios.isAxiosError(error)) {
    const data = error.response?.data as
      | { message?: string; error?: string }
      | undefined;
    return data?.message || data?.error || error.message || fallback;
  }
  if (error instanceof Error) return error.message;
  return fallback;
}
