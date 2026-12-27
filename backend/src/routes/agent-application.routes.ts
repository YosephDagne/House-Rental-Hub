import { Router } from "express";
import { requireAuth } from "../middleware/auth.middleware";
import { agentApplicationController } from "../controllers/agent-application.controller";

const router = Router();

router.use(requireAuth);

router.post("/", (req, res, next) =>
  agentApplicationController.submit(req, res, next),
);

router.get("/me", (req, res, next) =>
  agentApplicationController.getMine(req, res, next),
);

export default router;
