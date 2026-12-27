import { Router } from "express";
import { propertyController } from "../controllers/property.controller";
import {
  authenticateUser,
  optionalAuth,
  requireOwnership,
} from "../middleware/auth.middleware";
import {
  validateCreateProperty,
  validateUpdateProperty,
  validateReportProperty,
} from "../validators/property.validator";
import { inquiryController } from "../controllers/inquiry.controller";
import { favoriteController } from "../controllers/favorite.controller";
import { listingCreationLimiter } from "../middleware/rate-limit.middleware";

const router = Router();

// ── Public Routes ─────────────────────────────────────────────────────────────

// GET /api/properties — browse listings (public, optionalAuth)
router.get("/", optionalAuth, (req, res, next) =>
  propertyController.getProperties(req, res, next),
);

// GET /api/properties/sections — featured, sponsored (deduplicated), and recent listings
router.get("/sections", (req, res, next) =>
  propertyController.getHomeSections(req, res, next),
);

// GET /api/properties/my-properties — owner's listings (must be before /:id)
router.get("/my-properties", authenticateUser, (req, res, next) =>
  propertyController.getMyProperties(req, res, next),
);

router.get("/:id/similar", (req, res, next) =>
  propertyController.getSimilarProperties(req, res, next),
);

router.post("/:id/contact", optionalAuth, (req, res, next) =>
  propertyController.recordContact(req, res, next),
);

// GET /api/properties/:id — property details (public, optionalAuth allows owner/admin draft preview)
router.get("/:id", optionalAuth, (req, res, next) =>
  propertyController.getPropertyById(req, res, next),
);

// ── Protected Routes ──────────────────────────────────────────────────────────

// POST /api/properties — create listing (any authenticated user)
router.post(
  "/",
  authenticateUser,
  listingCreationLimiter,
  validateCreateProperty,
  (req, res, next) => propertyController.createProperty(req, res, next),
);

// PUT /api/properties/:id — update (owner or ADMIN)
router.put(
  "/:id",
  authenticateUser,
  requireOwnership("PROPERTY", "id"),
  validateUpdateProperty,
  (req, res, next) => propertyController.updateProperty(req, res, next),
);

// DELETE /api/properties/:id — soft delete (owner or ADMIN)
router.delete(
  "/:id",
  authenticateUser,
  requireOwnership("PROPERTY", "id"),
  (req, res, next) => propertyController.deleteProperty(req, res, next),
);

// PATCH /api/properties/:id/availability — toggle availability (owner or ADMIN)
router.patch(
  "/:id/availability",
  authenticateUser,
  requireOwnership("PROPERTY", "id"),
  (req, res, next) => propertyController.updateAvailability(req, res, next),
);

router.patch(
  "/:id/status",
  authenticateUser,
  requireOwnership("PROPERTY", "id"),
  (req, res, next) => propertyController.updateStatus(req, res, next),
);

// POST /api/properties/:propertyId/report — report listing (authenticated)
router.post(
  "/:propertyId/report",
  authenticateUser,
  validateReportProperty,
  (req, res, next) => propertyController.reportProperty(req, res, next),
);

// POST /api/properties/:propertyId/inquiries — send inquiry (authenticated)
router.post("/:propertyId/inquiries", authenticateUser, (req, res, next) =>
  inquiryController.createInquiry(req, res, next),
);

// POST /api/properties/:propertyId/favorite — save favorite (authenticated)
router.post("/:propertyId/favorite", authenticateUser, (req, res, next) =>
  favoriteController.addFavorite(req, res, next),
);

// DELETE /api/properties/:propertyId/favorite — remove favorite (authenticated)
router.delete("/:propertyId/favorite", authenticateUser, (req, res, next) =>
  favoriteController.removeFavorite(req, res, next),
);

// GET /api/properties/:propertyId/favorite — check if favorited (authenticated)
router.get("/:propertyId/favorite", authenticateUser, (req, res, next) =>
  favoriteController.checkFavorite(req, res, next),
);

export default router;
