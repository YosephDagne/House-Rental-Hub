import { Router } from "express";
import { optionalAuth, requireAuth } from "../middleware/auth.middleware";
import { rentalRequestController } from "../controllers/rental-request.controller";

const router = Router();

// Public browse of active rental requests (optionalAuth allows ?mine=true)
router.get("/", optionalAuth, (req, res, next) =>
  rentalRequestController.list(req, res, next),
);

// Protected mutations
router.post("/", requireAuth, (req, res, next) =>
  rentalRequestController.create(req, res, next),
);

router.patch("/:id/status", requireAuth, (req, res, next) =>
  rentalRequestController.updateStatus(req, res, next),
);

router.delete("/:id", requireAuth, (req, res, next) =>
  rentalRequestController.remove(req, res, next),
);

export default router;
