import { apiClient, clearAuthSession } from '@/lib/api';
import { User } from '@/types';

export interface LoginResult {
  user: User;
}

export const authService = {
  async login(identifier: string, password: string): Promise<LoginResult> {
    const res = await apiClient.post('/api/auth/login', {
      identifier: identifier.trim(),
      password,
    });
    const user: User | undefined = res.data?.data?.user ?? res.data?.user;

    if (!user) {
      throw new Error('Invalid authentication response from server.');
    }

    if (String(user.role).toUpperCase() !== 'ADMIN') {
      throw new Error('Access denied. Administrator role is required.');
    }

    // Remove any stale legacy localStorage tokens from prior versions
    clearAuthSession();
    return { user };
  },

  async getMe(): Promise<User> {
    const res = await apiClient.get('/api/auth/me');
    const user: User | undefined = res.data?.data?.user ?? res.data?.user;
    if (!user) {
      throw new Error('Failed to load administrator profile.');
    }
    if (String(user.role).toUpperCase() !== 'ADMIN') {
      clearAuthSession();
      throw new Error('Access denied. Administrator role is required.');
    }
    return user;
  },

  async changePassword(
    currentPassword: string,
    newPassword: string,
    confirmPassword: string,
  ): Promise<void> {
    await apiClient.put('/api/auth/change-password', {
      currentPassword,
      newPassword,
      confirmPassword,
    });
  },

  async logout(): Promise<void> {
    try {
      await apiClient.post('/api/auth/logout');
    } catch {
      // Clear legacy browser storage regardless of network outcome.
    } finally {
      clearAuthSession();
    }
  },
};
