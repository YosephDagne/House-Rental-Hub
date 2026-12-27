import { Router } from "express";
import { agentController } from "../controllers/agent.controller";

const router = Router();

router.get("/", (req, res, next) => agentController.list(req, res, next));
router.get("/:id", (req, res, next) =>
  agentController.getById(req, res, next),
);

export default router;
