import { Response, NextFunction } from "express";
import { AuthenticatedRequest } from "../middleware/auth.middleware";
import { agentApplicationService } from "../services/agent-application.service";

export class AgentApplicationController {
  async submit(req: AuthenticatedRequest, res: Response, next: NextFunction) {
    try {
      const application = await agentApplicationService.submitApplication(
        req.user!.id,
        req.body,
      );
      res.status(201).json({
        success: true,
        message: "Agent application submitted for review.",
        data: { application },
      });
    } catch (err) {
      next(err);
    }
  }

  async getMine(req: AuthenticatedRequest, res: Response, next: NextFunction) {
    try {
      const application = await agentApplicationService.getMyApplication(
        req.user!.id,
      );
      res.status(200).json({
        success: true,
        data: { application },
      });
    } catch (err) {
      next(err);
    }
  }
}

export const agentApplicationController = new AgentApplicationController();
