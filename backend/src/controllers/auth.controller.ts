import { Request, Response, NextFunction } from "express";
import { authService } from "../services/auth.service";
import { AuthenticatedRequest } from "../middleware/auth.middleware";

export class AuthController {
  async sendRegistrationOtp(
    req: Request,
    res: Response,
    next: NextFunction,
  ): Promise<void> {
    try {
      const phone = req.body.phone || req.body.phoneNumber || "";
      const result = await authService.sendRegistrationOtp(phone);

      res.status(200).json({
        success: true,
        message: result.message,
        data: {
          phone: result.phone,
          deliveredVia: result.deliveredVia,
          ...(result.devOtp ? { devOtp: result.devOtp } : {}),
        },
      });
    } catch (err) {
      next(err);
    }
  }

  async verifyRegistrationOtp(
    req: Request,
    res: Response,
    next: NextFunction,
  ): Promise<void> {
    try {
      const phone = req.body.phone || req.body.phoneNumber || "";
      const code = req.body.code || req.body.otp || "";
      const result = await authService.verifyRegistrationOtp(phone, code);

      res.status(200).json({
        success: true,
        message: result.message,
        data: {
          phone: result.phone,
          phoneVerificationToken: result.phoneVerificationToken,
        },
      });
    } catch (err) {
      next(err);
    }
  }

  async register(
    req: Request,
    res: Response,
    next: NextFunction,
  ): Promise<void> {
    try {
      const {
        fullName,
        email,
        password,
        role,
        phoneVerificationToken,
        city,
        street,
      } = req.body;
      const phone = req.body.phone || req.body.phoneNumber;

      const result = await authService.register({
        fullName,
        email,
        phone,
        password,
        role,
        phoneVerificationToken,
        city,
        street,
      });

      res.status(201).json({
        success: true,
        message: result.message || "Registration successful",
        data: {
          user: result.user,
          token: result.token,
          accessToken: result.accessToken,
          refreshToken: result.refreshToken,
          otpRequired: result.otpRequired ?? false,
        },
        user: result.user,
        token: result.token,
        refreshToken: result.refreshToken,
      });
    } catch (err) {
      next(err);
    }
  }

  async verifyOtp(
    req: Request,
    res: Response,
    next: NextFunction,
  ): Promise<void> {
    try {
      const phone = req.body.phone || req.body.phoneNumber;
      const code = req.body.code || req.body.otp;
      const result = await authService.verifyOtp(phone || "", code || "");

      res.status(200).json({
        success: true,
        message: result.message || "Phone verified successfully.",
        data: {
          user: result.user,
          token: result.token,
          accessToken: result.accessToken,
          refreshToken: result.refreshToken,
        },
        user: result.user,
        token: result.token,
        refreshToken: result.refreshToken,
      });
    } catch (err) {
      next(err);
    }
  }

  async sendOtp(
    req: Request,
    res: Response,
    next: NextFunction,
  ): Promise<void> {
    try {
      const phone = (req.body.phone || req.body.phoneNumber || "").toString();
      const purpose = (req.body.purpose || "REGISTER").toString().toUpperCase();
      if (purpose === "REGISTER") {
        const result = await authService.sendRegistrationOtp(phone);
        res.status(200).json({
          success: true,
          message: result.message,
          data: {
            phone: result.phone,
            deliveredVia: result.deliveredVia,
            ...(result.devOtp ? { devOtp: result.devOtp } : {}),
          },
        });
        return;
      }

      const result = await authService.resendOtp(phone, purpose as any);
      res.status(200).json({
        success: true,
        message: result.message,
        data: {
          ...(result.devOtp ? { devOtp: result.devOtp } : {}),
        },
      });
    } catch (err) {
      next(err);
    }
  }

  async resendOtp(
    req: Request,
    res: Response,
    next: NextFunction,
  ): Promise<void> {
    try {
      const phone = req.body.phone || req.body.phoneNumber;
      const purpose = req.body.purpose || "REGISTER";
      const result = await authService.resendOtp(phone || "", purpose);

      res.status(200).json({
        success: true,
        message: result.message,
        data: {
          ...(result.devOtp ? { devOtp: result.devOtp } : {}),
        },
      });
    } catch (err) {
      next(err);
    }
  }

  async sendPhoneChangeOtp(
    req: AuthenticatedRequest,
    res: Response,
    next: NextFunction,
  ): Promise<void> {
    try {
      const phone = req.body.phone || req.body.phoneNumber || "";
      const result = await authService.sendPhoneChangeOtp(req.user!.id, phone);
      res.status(200).json({
        success: true,
        message: result.message,
        data: {
          phone: result.phone,
          ...(result.devOtp ? { devOtp: result.devOtp } : {}),
        },
      });
    } catch (err) {
      next(err);
    }
  }

  async verifyPhoneChangeOtp(
    req: AuthenticatedRequest,
    res: Response,
    next: NextFunction,
  ): Promise<void> {
    try {
      const phone = req.body.phone || req.body.phoneNumber || "";
      const code = req.body.code || req.body.otp || "";
      const result = await authService.verifyPhoneChangeOtp(
        req.user!.id,
        phone,
        code,
      );
      res.status(200).json({
        success: true,
        message: result.message,
        data: {
          user: result.user,
          token: result.token,
          accessToken: result.accessToken,
          refreshToken: result.refreshToken,
        },
      });
    } catch (err) {
      next(err);
    }
  }

  async login(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      const { phone, phoneNumber, email, identifier, password } = req.body;
      const loginId = (
        phone ||
        phoneNumber ||
        identifier ||
        email ||
        ""
      ).toString();
      const result = await authService.login(loginId, password);

      res.status(200).json({
        success: true,
        message: result.message || "Login successful",
        data: {
          user: result.user,
          token: result.token,
          accessToken: result.accessToken,
          refreshToken: result.refreshToken,
        },
        user: result.user,
        token: result.token,
        refreshToken: result.refreshToken,
      });
    } catch (err) {
      next(err);
    }
  }

  async refreshToken(
    req: Request,
    res: Response,
    next: NextFunction,
  ): Promise<void> {
    try {
      const rawRefreshToken = (req.body.refreshToken || "").toString();
      const result = await authService.refreshSession(rawRefreshToken);

      res.status(200).json({
        success: true,
        message: result.message,
        data: {
          user: result.user,
          token: result.token,
          accessToken: result.accessToken,
          refreshToken: result.refreshToken,
        },
        user: result.user,
        token: result.token,
        refreshToken: result.refreshToken,
      });
    } catch (err) {
      next(err);
    }
  }

  async logout(
    req: AuthenticatedRequest,
    res: Response,
    next: NextFunction,
  ): Promise<void> {
    try {
      const rawRefreshToken = (req.body?.refreshToken || "").toString();
      await authService.revokeSession(req.user?.id, rawRefreshToken);
      res.status(200).json({
        success: true,
        message: "Logged out successfully.",
        data: {},
      });
    } catch (err) {
      next(err);
    }
  }

  async getMe(
    req: AuthenticatedRequest,
    res: Response,
    next: NextFunction,
  ): Promise<void> {
    try {
      const userId = req.user!.id;
      const user = await authService.getProfile(userId);

      res.status(200).json({
        success: true,
        message: "User profile retrieved successfully",
        data: { user },
        user,
      });
    } catch (err) {
      next(err);
    }
  }

  async updateProfile(
    req: AuthenticatedRequest,
    res: Response,
    next: NextFunction,
  ): Promise<void> {
    try {
      const userId = req.user!.id;
      const {
        fullName,
        phone,
        phoneNumber,
        profileImage,
        profileImagePublicId,
        avatarUrl,
        preferredLanguage,
        privacySettings,
        bio,
        agencyName,
        licenseNumber,
        website,
        socialLinks,
      } = req.body;

      const updatedUser = await authService.updateProfile(userId, {
        fullName,
        phone,
        phoneNumber,
        profileImage,
        profileImagePublicId,
        avatarUrl,
        preferredLanguage,
        privacySettings,
        bio,
        agencyName,
        licenseNumber,
        website,
        socialLinks,
      });

      res.status(200).json({
        success: true,
        message: "Profile updated successfully.",
        data: { user: updatedUser },
        user: updatedUser,
      });
    } catch (err) {
      next(err);
    }
  }

  async changePassword(
    req: AuthenticatedRequest,
    res: Response,
    next: NextFunction,
  ): Promise<void> {
    try {
      const userId = req.user!.id;
      const { currentPassword, newPassword } = req.body;

      if (!currentPassword || !newPassword) {
        res.status(400).json({
          success: false,
          message: "Both current password and new password are required.",
          errors: ["Missing current password or new password"],
        });
        return;
      }

      await authService.changePassword(userId, currentPassword, newPassword);

      res.status(200).json({
        success: true,
        message: "Password changed successfully.",
        data: {},
      });
    } catch (err) {
      next(err);
    }
  }

  async forgotPassword(
    req: Request,
    res: Response,
    next: NextFunction,
  ): Promise<void> {
    try {
      const identifier = (
        req.body.phone ||
        req.body.phoneNumber ||
        req.body.email ||
        ""
      ).toString();
      if (!identifier.trim()) {
        res.status(400).json({
          success: false,
          message: "Phone number or email is required.",
          errors: ["Missing phone number or email"],
        });
        return;
      }

      const result = await authService.forgotPassword(identifier);

      res.status(200).json({
        success: true,
        message: result.message,
        data: {
          ...(result.devOtp ? { devOtp: result.devOtp } : {}),
        },
      });
    } catch (err) {
      next(err);
    }
  }

  async resetPassword(
    req: Request,
    res: Response,
    next: NextFunction,
  ): Promise<void> {
    try {
      const phone = req.body.phone || req.body.phoneNumber || "";
      const code = req.body.code || req.body.otp || "";
      const { newPassword } = req.body;

      const message = await authService.resetPassword(phone, code, newPassword);

      res.status(200).json({
        success: true,
        message,
        data: {},
      });
    } catch (err) {
      next(err);
    }
  }

  async deleteAccount(
    req: AuthenticatedRequest,
    res: Response,
    next: NextFunction,
  ): Promise<void> {
    try {
      const currentPassword = req.body?.currentPassword;
      if (typeof currentPassword !== "string" || currentPassword.length === 0) {
        res
          .status(400)
          .json({ success: false, message: "Current password is required." });
        return;
      }

      await authService.deleteAccount(req.user!.id, currentPassword);
      res.status(200).json({
        success: true,
        message: "Account and associated personal data were deleted.",
        data: {},
      });
    } catch (err) {
      next(err);
    }
  }
}

export const authController = new AuthController();
