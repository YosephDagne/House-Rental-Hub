import { Request, Response, NextFunction } from "express";
import mongoose from "mongoose";
import { verifyAccessToken } from "../utils/jwt";
import { UserModel, sanitizeUser, UserSafeProfile } from "../models/user.model";
import { PropertyModel } from "../models/property.model";
import { authorizeRoles } from "./role.middleware";

export { authorizeRoles };
export const requireRole = authorizeRoles;

export interface AuthenticatedRequest extends Request {
  user?: UserSafeProfile;
}

async function resolveUserFromToken(token: string): Promise<{
  user?: UserSafeProfile;
  errorStatus?: number;
  errorMessage?: string;
}> {
  const decoded = verifyAccessToken(token);
  if (!decoded) {
    return {
      errorStatus: 401,
      errorMessage: "Invalid or expired authentication token.",
    };
  }

  const userId = decoded.userId || decoded.id;
  if (!userId || !mongoose.Types.ObjectId.isValid(userId)) {
    return { errorStatus: 401, errorMessage: "Invalid token payload." };
  }

  const user = await UserModel.findById(userId);
  if (!user) {
    return {
      errorStatus: 401,
      errorMessage: "User belonging to this token no longer exists.",
    };
  }

  if (user.isActive === false) {
    return {
      errorStatus: 403,
      errorMessage: "Account is inactive. Please contact support.",
    };
  }

  if (!user.isVerified) {
    return {
      errorStatus: 403,
      errorMessage: "Phone verification is required.",
    };
  }

  return { user: sanitizeUser(user) };
}

/**
 * Mandatory authentication middleware.
 */
export async function authenticateUser(
  req: AuthenticatedRequest,
  res: Response,
  next: NextFunction,
): Promise<void> {
  const authHeader = req.headers.authorization;

  if (!authHeader || !authHeader.startsWith("Bearer ")) {
    res.status(401).json({
      success: false,
      message: "Access denied. Authentication required.",
    });
    return;
  }

  const token = authHeader.split(" ")[1];
  const resolved = await resolveUserFromToken(token);

  if (!resolved.user) {
    res.status(resolved.errorStatus || 401).json({
      success: false,
      message:
        resolved.errorMessage || "Invalid or expired authentication token.",
    });
    return;
  }

  req.user = resolved.user;
  next();
}

export const requireAuth = authenticateUser;

/**
 * Optional authentication middleware for browse-first public endpoints.
 * Attaches req.user when a valid Bearer token is present, otherwise allows
 * the request to continue cleanly as an unauthenticated guest.
 */
export async function optionalAuth(
  req: AuthenticatedRequest,
  _res: Response,
  next: NextFunction,
): Promise<void> {
  try {
    const authHeader = req.headers.authorization;
    if (authHeader && authHeader.startsWith("Bearer ")) {
      const token = authHeader.split(" ")[1];
      const resolved = await resolveUserFromToken(token);
      if (resolved.user) {
        req.user = resolved.user;
      }
    }
  } catch {
    // Public requests continue smoothly as guest
  }
  next();
}

/**
 * Verifies resource ownership (or ADMIN privilege) before allowing edits/deletes.
 */
export function requireOwnership(
  resourceType: "PROPERTY" = "PROPERTY",
  paramKey = "id",
) {
  return async (
    req: AuthenticatedRequest,
    res: Response,
    next: NextFunction,
  ): Promise<void> => {
    try {
      if (!req.user) {
        res.status(401).json({
          success: false,
          message: "Unauthorized. Please log in to continue.",
        });
        return;
      }

      if ((req.user.role || "").toUpperCase() === "ADMIN") {
        next();
        return;
      }

      const resourceId = req.params[paramKey];
      if (!resourceId || !mongoose.Types.ObjectId.isValid(resourceId)) {
        res.status(400).json({
          success: false,
          message: "Invalid resource ID format.",
        });
        return;
      }

      if (resourceType === "PROPERTY") {
        const property =
          await PropertyModel.findById(resourceId).select("owner");
        if (!property) {
          res.status(404).json({
            success: false,
            message: "Property not found.",
          });
          return;
        }
        const ownerId = property.owner?.toString?.() || "";
        if (ownerId !== req.user.id) {
          res.status(403).json({
            success: false,
            message: "Forbidden. You can only modify properties that you own.",
          });
          return;
        }
      }

      next();
    } catch (err) {
      next(err);
    }
  };
}
