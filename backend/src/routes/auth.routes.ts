import { Router, Response } from "express";
import { authController } from "../controllers/auth.controller";
import {
  authenticateUser,
  optionalAuth,
  requireAuth,
  AuthenticatedRequest,
} from "../middleware/auth.middleware";
import { authLimiter } from "../middleware/rate-limit.middleware";
import { authorizeRoles } from "../middleware/role.middleware";
import {
  validateChangePassword,
  validateLogin,
  validateRegister,
  validateResetPassword,
} from "../middleware/validate.middleware";

const router = Router();

// Public auth endpoints (rate-limited)
router.post("/send-registration-otp", authLimiter, (req, res, next) =>
  authController.sendRegistrationOtp(req, res, next),
);

router.post("/verify-registration-otp", authLimiter, (req, res, next) =>
  authController.verifyRegistrationOtp(req, res, next),
);

router.post("/send-otp", authLimiter, (req, res, next) =>
  authController.sendOtp(req, res, next),
);

router.post("/register", authLimiter, validateRegister, (req, res, next) =>
  authController.register(req, res, next),
);

router.post("/verify-otp", authLimiter, (req, res, next) =>
  authController.verifyOtp(req, res, next),
);

router.post("/resend-otp", authLimiter, (req, res, next) =>
  authController.resendOtp(req, res, next),
);

router.post(
  "/change-phone/send-otp",
  requireAuth,
  authLimiter,
  (req, res, next) => authController.sendPhoneChangeOtp(req, res, next),
);

router.post(
  "/change-phone/verify-otp",
  requireAuth,
  authLimiter,
  (req, res, next) => authController.verifyPhoneChangeOtp(req, res, next),
);

router.post("/login", authLimiter, validateLogin, (req, res, next) =>
  authController.login(req, res, next),
);

router.post("/refresh", authLimiter, (req, res, next) =>
  authController.refreshToken(req, res, next),
);

router.post("/forgot-password", authLimiter, (req, res, next) =>
  authController.forgotPassword(req, res, next),
);

router.post(
  "/reset-password",
  authLimiter,
  validateResetPassword,
  (req, res, next) => authController.resetPassword(req, res, next),
);

// Revoke refresh token session (optional access token so expired access tokens still revoke cleanly)
router.post("/logout", optionalAuth, (req, res, next) =>
  authController.logout(req, res, next),
);

router.get("/me", authenticateUser, (req, res, next) =>
  authController.getMe(req, res, next),
);

router.put("/profile", requireAuth, (req, res, next) =>
  authController.updateProfile(req, res, next),
);

router.put(
  "/change-password",
  requireAuth,
  authLimiter,
  validateChangePassword,
  (req, res, next) => authController.changePassword(req, res, next),
);

router.delete("/account", requireAuth, (req, res, next) =>
  authController.deleteAccount(req, res, next),
);

// Role-protected test / verification endpoints (Section 8 & 24)
router.get(
  "/admin-only",
  requireAuth,
  authorizeRoles("ADMIN"),
  (req: AuthenticatedRequest, res: Response) => {
    res.status(200).json({
      success: true,
      message: "Welcome Admin. You have access to administrative management.",
      data: { user: req.user },
    });
  },
);

router.get(
  "/landlord-only",
  requireAuth,
  authorizeRoles("LANDLORD"),
  (req: AuthenticatedRequest, res: Response) => {
    res.status(200).json({
      success: true,
      message: "Welcome Landlord. You have access to property management.",
      data: { user: req.user },
    });
  },
);

router.get(
  "/tenant-only",
  requireAuth,
  authorizeRoles("TENANT"),
  (req: AuthenticatedRequest, res: Response) => {
    res.status(200).json({
      success: true,
      message: "Welcome Tenant. You have access to tenant portal.",
      data: { user: req.user },
    });
  },
);

export default router;
